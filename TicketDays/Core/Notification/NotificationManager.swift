import Foundation
import Combine
import UserNotifications

enum NotificationOffset: Int, CaseIterable, Identifiable {
    case atStart = 0
    case fiveMinutes = -300
    case fifteenMinutes = -900
    case thirtyMinutes = -1800
    case oneHour = -3600
    case threeHours = -10800
    case oneDay = -86400

    var id: Int { rawValue }

    var displayName: String {
        switch self {
        case .atStart: "予定開始時"
        case .fiveMinutes: "5分前"
        case .fifteenMinutes: "15分前"
        case .thirtyMinutes: "30分前"
        case .oneHour: "1時間前"
        case .threeHours: "3時間前"
        case .oneDay: "1日前"
        }
    }
}

final class NotificationManager: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    @Published var openedTicketId: String?
    @Published private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined

    private let center = UNUserNotificationCenter.current()
    private let defaultOffsets: [NotificationOffset] = [.thirtyMinutes, .atStart]

    override init() {
        super.init()
        center.delegate = self
        Task { await refreshAuthorizationStatus() }
    }

    @discardableResult
    func requestAuthorization() async -> UNAuthorizationStatus {
        do {
            _ = try await center.requestAuthorization(options: [.alert, .badge, .sound])
            await refreshAuthorizationStatus()
        } catch {
            await refreshAuthorizationStatus()
        }
        return authorizationStatus
    }

    func refreshAuthorizationStatus() async {
        let settings = await center.notificationSettings()
        await MainActor.run {
            authorizationStatus = settings.authorizationStatus
        }
    }

    @discardableResult
    func scheduleNotifications(for ticket: Ticket) async -> Int {
        let status = await requestAuthorization()
        guard status == .authorized || status == .provisional || status == .ephemeral else {
            return 0
        }

        removePendingNotifications(for: ticket)

        var scheduledCount = 0
        for offset in defaultOffsets {
            let fireDate = ticket.startDate.addingTimeInterval(TimeInterval(offset.rawValue))
            guard fireDate > .now else { continue }

            let content = UNMutableNotificationContent()
            content.title = "チケットの時間です"
            content.body = "「\(ticket.title)」のチケットを開きますか？"
            content.sound = .default
            content.userInfo = [
                "ticketId": ticket.id,
                "eventId": ticket.googleEventId,
                "openMode": "ticket"
            ]

            let dateComponents = Calendar.current.dateComponents(
                [.year, .month, .day, .hour, .minute],
                from: fireDate
            )
            let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: false)
            let request = UNNotificationRequest(
                identifier: notificationIdentifier(ticket: ticket, offset: offset),
                content: content,
                trigger: trigger
            )

            do {
                try await center.add(request)
                scheduledCount += 1
            } catch {
                continue
            }
        }

        return scheduledCount
    }

    func removePendingNotifications(for ticket: Ticket) {
        let identifiers = defaultOffsets.map { notificationIdentifier(ticket: ticket, offset: $0) }
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let ticketId = response.notification.request.content.userInfo["ticketId"] as? String
        DispatchQueue.main.async {
            self.openedTicketId = ticketId
        }
        completionHandler()
    }

    private func notificationIdentifier(ticket: Ticket, offset: NotificationOffset) -> String {
        "ticketdays.\(ticket.id).\(offset.rawValue)"
    }
}
