import Foundation
import Combine
import SwiftData

@MainActor
final class CalendarSyncManager: ObservableObject {
    @Published private(set) var isSyncing = false
    @Published private(set) var lastSyncedAt: Date?
    @Published var lastErrorMessage: String?

    private let service: GoogleCalendarService
    private let ticketGenerator = TicketGenerator()

    init(service: GoogleCalendarService? = nil) {
        self.service = service ?? GoogleCalendarService()
    }

    func sync(
        context: ModelContext,
        authManager: GoogleAuthManager,
        notificationManager: NotificationManager
    ) async {
        guard !isSyncing else { return }
        isSyncing = true
        defer { isSyncing = false }

        do {
            await authManager.requestMissingCalendarScopesIfNeeded()
            let token = try await authManager.accessToken()
            let calendarItems = try await service.fetchCalendarList(accessToken: token)
            try upsertCalendars(calendarItems, context: context)

            let colorCategoryRules = try colorCategoryRules(context: context)
            let selectedSources = try selectedCalendarSources(context: context)
            for source in selectedSources {
                try await syncEvents(for: source, token: token, colorCategoryRules: colorCategoryRules, context: context)
            }

            try updateTicketStatuses(context: context)
            try context.save()
            await scheduleNotifications(context: context, notificationManager: notificationManager)
            lastSyncedAt = .now
            lastErrorMessage = nil
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    func refreshTicketStatuses(context: ModelContext) {
        do {
            try updateTicketStatuses(context: context)
            try context.save()
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    private func upsertCalendars(_ items: [GoogleCalendarListItem], context: ModelContext) throws {
        for item in items {
            let itemId = item.id
            let descriptor = FetchDescriptor<CalendarSource>(
                predicate: #Predicate { $0.googleCalendarId == itemId }
            )

            if let source = try context.fetch(descriptor).first {
                source.name = item.summary
                source.colorHex = item.backgroundColor
                source.isPrimary = item.primary == true
            } else {
                let source = CalendarSource(
                    googleCalendarId: item.id,
                    name: item.summary,
                    colorHex: item.backgroundColor,
                    isPrimary: item.primary == true,
                    isSelected: shouldSelectCalendarInitially(item)
                )
                context.insert(source)
            }
        }
        try context.save()
    }

    private func shouldSelectCalendarInitially(_ item: GoogleCalendarListItem) -> Bool {
        if item.primary == true { return true }

        let summary = item.summary.lowercased()
        if summary.contains("holiday") || summary.contains("祝日") || summary.contains("birthday") || summary.contains("誕生日") {
            return false
        }

        return item.selected ?? true
    }

    private func selectedCalendarSources(context: ModelContext) throws -> [CalendarSource] {
        var descriptor = FetchDescriptor<CalendarSource>(
            predicate: #Predicate { $0.isSelected == true }
        )
        descriptor.sortBy = [SortDescriptor(\.name)]
        return try context.fetch(descriptor).sorted { lhs, rhs in
            if lhs.isPrimary != rhs.isPrimary {
                return lhs.isPrimary && !rhs.isPrimary
            }
            return lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
        }
    }

    private func syncEvents(
        for source: CalendarSource,
        token: String,
        colorCategoryRules: [String: EventCategory],
        context: ModelContext
    ) async throws {
        let calendar = Calendar.current
        let timeMin = calendar.date(byAdding: .day, value: -30, to: .now) ?? .now
        let timeMax = calendar.date(byAdding: .day, value: 180, to: .now) ?? .now.addingTimeInterval(180 * 24 * 60 * 60)

        let page: CalendarEventsPage
        do {
            page = try await service.fetchEvents(
                calendarId: source.googleCalendarId,
                accessToken: token,
                timeMin: timeMin,
                timeMax: timeMax,
                syncToken: source.syncToken
            )
        } catch GoogleCalendarServiceError.syncTokenExpired {
            source.syncToken = nil
            page = try await service.fetchEvents(
                calendarId: source.googleCalendarId,
                accessToken: token,
                timeMin: timeMin,
                timeMax: timeMax,
                syncToken: nil
            )
        }

        for googleEvent in page.events {
            if googleEvent.status == "cancelled" {
                try deleteLocalEventAndTicket(googleEventId: googleEvent.id, calendarId: source.googleCalendarId, context: context)
                continue
            }

            guard let importedEvent = googleEvent.makeCalendarEvent(
                calendarId: source.googleCalendarId,
                calendarName: source.name,
                calendarColorHex: source.colorHex
            ) else {
                continue
            }

            let event = try upsertEvent(importedEvent, context: context)
            try upsertTicket(for: event, colorCategoryRules: colorCategoryRules, context: context)
        }

        source.syncToken = page.nextSyncToken ?? source.syncToken
        source.lastSyncedAt = .now
        try context.save()
    }

    @discardableResult
    private func upsertEvent(_ importedEvent: CalendarEvent, context: ModelContext) throws -> CalendarEvent {
        let googleEventId = importedEvent.googleEventId
        let calendarId = importedEvent.calendarId
        let descriptor = FetchDescriptor<CalendarEvent>(
            predicate: #Predicate { $0.googleEventId == googleEventId && $0.calendarId == calendarId }
        )

        if let event = try context.fetch(descriptor).first {
            event.calendarName = importedEvent.calendarName
            event.title = importedEvent.title
            event.eventDescription = importedEvent.eventDescription
            event.location = importedEvent.location
            event.startDate = importedEvent.startDate
            event.endDate = importedEvent.endDate
            event.isAllDay = importedEvent.isAllDay
            event.status = importedEvent.status
            event.htmlLink = importedEvent.htmlLink
            event.colorId = importedEvent.colorId
            event.googleColorKey = importedEvent.googleColorKey
            event.googleColorHex = importedEvent.googleColorHex
            event.updatedAt = importedEvent.updatedAt
            return event
        }

        context.insert(importedEvent)
        return importedEvent
    }

    private func upsertTicket(
        for event: CalendarEvent,
        colorCategoryRules: [String: EventCategory],
        context: ModelContext
    ) throws {
        let googleEventId = event.googleEventId
        let calendarId = event.calendarId
        let categoryOverride = event.googleColorKey.flatMap { colorCategoryRules[$0] }
        let descriptor = FetchDescriptor<Ticket>(
            predicate: #Predicate { $0.googleEventId == googleEventId && $0.calendarId == calendarId }
        )

        if let ticket = try context.fetch(descriptor).first {
            if ticket.isUsed {
                ticket.htmlLink = event.htmlLink
                ticket.updatedAt = .now
            } else {
                ticketGenerator.update(ticket, from: event, categoryOverride: categoryOverride)
            }
            return
        }

        context.insert(ticketGenerator.makeTicket(from: event, categoryOverride: categoryOverride))
    }

    private func colorCategoryRules(context: ModelContext) throws -> [String: EventCategory] {
        let rules = try context.fetch(FetchDescriptor<CalendarColorCategoryRule>())
        return Dictionary(uniqueKeysWithValues: rules.map { ($0.colorKey, $0.category) })
    }

    private func deleteLocalEventAndTicket(googleEventId: String, calendarId: String, context: ModelContext) throws {
        let eventDescriptor = FetchDescriptor<CalendarEvent>(
            predicate: #Predicate { $0.googleEventId == googleEventId && $0.calendarId == calendarId }
        )
        for event in try context.fetch(eventDescriptor) {
            context.delete(event)
        }

        let ticketDescriptor = FetchDescriptor<Ticket>(
            predicate: #Predicate { $0.googleEventId == googleEventId && $0.calendarId == calendarId }
        )
        for ticket in try context.fetch(ticketDescriptor) {
            context.delete(ticket)
        }
    }

    private func updateTicketStatuses(context: ModelContext) throws {
        let tickets = try context.fetch(FetchDescriptor<Ticket>())
        tickets.forEach { $0.updateStatus() }
    }

    private func scheduleNotifications(context: ModelContext, notificationManager: NotificationManager) async {
        await notificationManager.requestAuthorization()

        var descriptor = FetchDescriptor<Ticket>(
            predicate: #Predicate { $0.isUsed == false }
        )
        descriptor.sortBy = [SortDescriptor(\.startDate)]

        do {
            let tickets = try context.fetch(descriptor)
            for ticket in tickets where ticket.startDate > .now {
                await notificationManager.scheduleNotifications(for: ticket)
            }
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }
}
