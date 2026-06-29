import SwiftData
import SwiftUI

struct LoginView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var authManager: GoogleAuthManager

    @State private var isSigningIn = false

    var body: some View {
        VStack(spacing: 28) {
            Spacer()

            VStack(spacing: 14) {
                Image(systemName: "ticket.fill")
                    .font(.system(size: 64, weight: .bold))
                    .foregroundStyle(Color(red: 0.08, green: 0.34, blue: 0.55))

                Text("Ticket Days")
                    .font(.largeTitle.weight(.black))

                Text("予定が始まる前のワクワクと、終わった後の余韻を一枚のチケットに。")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(.horizontal, 26)
            }

            VStack(alignment: .leading, spacing: 12) {
                Label("Googleカレンダーの予定を読み取り、チケット画像を作成します。", systemImage: "calendar")
                Label("予定の作成・編集・削除は行いません。", systemImage: "lock.shield")
                Label("使用する権限はCalendar APIの読み取り専用スコープです。", systemImage: "eye")
            }
            .font(.footnote)
            .foregroundStyle(.secondary)
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .ticketChoiceCard(accent: TicketDaysTheme.blue)
            .padding(.horizontal, 24)

            if !authManager.isConfigured {
                Text("Google OAuthクライアントIDが未設定です。Info.plistのGIDClientIDとURL Schemeを設定してください。")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
            }

            if let message = authManager.lastErrorMessage {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
            }

            Button {
                Task { await signIn() }
            } label: {
                HStack {
                    if isSigningIn {
                        ProgressView()
                    } else {
                        Image(systemName: "g.circle.fill")
                    }
                    Text("Googleでログイン")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(TicketDaysButtonStyle(variant: .primary, accent: TicketDaysTheme.blue))
            .disabled(isSigningIn || !authManager.isConfigured)
            .padding(.horizontal, 24)

            Spacer()
        }
        .background(TicketDaysTheme.paper)
    }

    private func signIn() async {
        isSigningIn = true
        await authManager.signIn()
        upsertCurrentUser()
        isSigningIn = false
    }

    private func upsertCurrentUser() {
        guard let profile = authManager.profile else { return }

        do {
            let googleUserId = profile.googleUserId
            let descriptor = FetchDescriptor<AppUser>(
                predicate: #Predicate { $0.googleUserId == googleUserId }
            )

            if let user = try modelContext.fetch(descriptor).first {
                user.email = profile.email
                user.displayName = profile.displayName
                user.profileImageURL = profile.profileImageURL
                user.lastLoginAt = .now
            } else {
                modelContext.insert(
                    AppUser(
                        googleUserId: profile.googleUserId,
                        email: profile.email,
                        displayName: profile.displayName,
                        profileImageURL: profile.profileImageURL
                    )
                )
            }
            try modelContext.save()
        } catch {
            authManager.lastErrorMessage = error.localizedDescription
        }
    }
}
