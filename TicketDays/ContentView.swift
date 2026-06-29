//
//  ContentView.swift
//  TicketDays
//
//  Created by 落合遼梧 on 2026/06/22.
//

import SwiftUI
import SwiftData
import Combine

struct ContentView: View {
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding = false
    @EnvironmentObject private var authManager: GoogleAuthManager
    @EnvironmentObject private var notificationManager: NotificationManager
    @EnvironmentObject private var router: AppRouter

    var body: some View {
        NavigationStack(path: $router.path) {
            Group {
                if !hasSeenOnboarding {
                    OnboardingView(hasSeenOnboarding: $hasSeenOnboarding)
                } else if authManager.isSignedIn {
                    HomeView()
                } else {
                    LoginView()
                }
            }
            .navigationDestination(for: AppRoute.self) { route in
                switch route {
                case let .ticket(ticketId):
                    TicketRouteDestination(ticketId: ticketId)
                case let .cut(ticketId):
                    TicketCutRouteDestination(ticketId: ticketId)
                case .book:
                    TicketBookView()
                case .calendarSettings:
                    CalendarSettingsView()
                case .designSettings:
                    DesignSettingsView()
                }
            }
        }
        .onReceive(notificationManager.$openedTicketId.compactMap { $0 }) { ticketId in
            router.openTicket(id: ticketId)
            notificationManager.openedTicketId = nil
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [AppUser.self, CalendarSource.self, CalendarEvent.self, CalendarColorCategoryRule.self, Ticket.self], inMemory: true)
        .environmentObject(GoogleAuthManager())
        .environmentObject(CalendarSyncManager())
        .environmentObject(NotificationManager())
        .environmentObject(AppRouter())
}

private struct TicketRouteDestination: View {
    @Query private var tickets: [Ticket]

    init(ticketId: String) {
        _tickets = Query(filter: #Predicate<Ticket> { $0.id == ticketId })
    }

    var body: some View {
        if let ticket = tickets.first {
            TicketDetailView(ticket: ticket)
        } else {
            ContentUnavailableView("チケットが見つかりません", systemImage: "ticket", description: Text("同期後にもう一度開いてください。"))
        }
    }
}

private struct TicketCutRouteDestination: View {
    @Query private var tickets: [Ticket]

    init(ticketId: String) {
        _tickets = Query(filter: #Predicate<Ticket> { $0.id == ticketId })
    }

    var body: some View {
        if let ticket = tickets.first {
            TicketCutView(ticket: ticket)
        } else {
            ContentUnavailableView("チケットが見つかりません", systemImage: "ticket", description: Text("同期後にもう一度開いてください。"))
        }
    }
}
