import Foundation
import Combine
import GoogleSignIn
import SwiftUI
import UIKit

struct GoogleCalendarScope {
    static let eventsReadonly = "https://www.googleapis.com/auth/calendar.events.readonly"
    static let calendarListReadonly = "https://www.googleapis.com/auth/calendar.calendarlist.readonly"
    static let all = [eventsReadonly, calendarListReadonly]
}

struct GoogleAccountProfile: Equatable {
    let googleUserId: String
    let email: String
    let displayName: String
    let profileImageURL: String?
    let grantedScopes: [String]
}

enum GoogleAuthError: LocalizedError {
    case missingClientID
    case missingPresenter
    case missingUser

    var errorDescription: String? {
        switch self {
        case .missingClientID:
            return "Google OAuthクライアントIDが未設定です。Info.plistのGIDClientIDとURL Schemeを設定してください。"
        case .missingPresenter:
            return "ログイン画面を表示するためのウインドウが見つかりませんでした。"
        case .missingUser:
            return "Googleユーザー情報を取得できませんでした。"
        }
    }
}

@MainActor
final class GoogleAuthManager: ObservableObject {
    @Published private(set) var isSignedIn = false
    @Published private(set) var profile: GoogleAccountProfile?
    @Published var lastErrorMessage: String?
    @Published private(set) var isConfigured = false

    init() {
        configure()
    }

    func configure() {
        guard let clientID = Bundle.main.object(forInfoDictionaryKey: "GIDClientID") as? String,
              !clientID.isEmpty,
              !clientID.contains("YOUR_IOS_CLIENT_ID") else {
            isConfigured = false
            return
        }

        GIDSignIn.sharedInstance.configuration = GIDConfiguration(clientID: clientID)
        isConfigured = true
    }

    func restorePreviousSignIn() async {
        guard isConfigured, GIDSignIn.sharedInstance.hasPreviousSignIn() else { return }

        do {
            let user = try await GIDSignIn.sharedInstance.restorePreviousSignIn()
            updateState(with: user)
        } catch {
            lastErrorMessage = error.localizedDescription
            isSignedIn = false
        }
    }

    func signIn() async {
        do {
            guard isConfigured else { throw GoogleAuthError.missingClientID }
            guard let presenter = UIApplication.shared.ticketDaysTopViewController else {
                throw GoogleAuthError.missingPresenter
            }

            let result = try await GIDSignIn.sharedInstance.signIn(
                withPresenting: presenter,
                hint: nil,
                additionalScopes: GoogleCalendarScope.all
            )
            updateState(with: result.user)
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    func signOut() {
        GIDSignIn.sharedInstance.signOut()
        profile = nil
        isSignedIn = false
    }

    func handleOpenURL(_ url: URL) -> Bool {
        GIDSignIn.sharedInstance.handle(url)
    }

    func accessToken() async throws -> String {
        guard let user = GIDSignIn.sharedInstance.currentUser else {
            throw GoogleAuthError.missingUser
        }
        let refreshedUser = try await user.refreshTokensIfNeeded()
        updateState(with: refreshedUser)
        return refreshedUser.accessToken.tokenString
    }

    func hasCalendarScopes() -> Bool {
        guard let scopes = profile?.grantedScopes else { return false }
        return GoogleCalendarScope.all.allSatisfy { scopes.contains($0) }
    }

    func requestMissingCalendarScopesIfNeeded() async {
        guard !hasCalendarScopes(),
              let user = GIDSignIn.sharedInstance.currentUser,
              let presenter = UIApplication.shared.ticketDaysTopViewController else {
            return
        }

        do {
            let result = try await user.addScopes(GoogleCalendarScope.all, presenting: presenter)
            updateState(with: result.user)
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    private func updateState(with user: GIDGoogleUser) {
        let profileData = user.profile
        profile = GoogleAccountProfile(
            googleUserId: user.userID ?? profileData?.email ?? UUID().uuidString,
            email: profileData?.email ?? "",
            displayName: profileData?.name ?? profileData?.email ?? "Google User",
            profileImageURL: profileData?.imageURL(withDimension: 160)?.absoluteString,
            grantedScopes: user.grantedScopes ?? []
        )
        isSignedIn = true
        lastErrorMessage = nil
    }
}

private extension UIApplication {
    var ticketDaysTopViewController: UIViewController? {
        let scene = connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }

        let root = scene?.windows.first { $0.isKeyWindow }?.rootViewController
        return root?.topPresentedViewController
    }
}

private extension UIViewController {
    var topPresentedViewController: UIViewController {
        if let presentedViewController {
            return presentedViewController.topPresentedViewController
        }

        if let navigationController = self as? UINavigationController,
           let visibleViewController = navigationController.visibleViewController {
            return visibleViewController.topPresentedViewController
        }

        if let tabBarController = self as? UITabBarController,
           let selectedViewController = tabBarController.selectedViewController {
            return selectedViewController.topPresentedViewController
        }

        return self
    }
}
