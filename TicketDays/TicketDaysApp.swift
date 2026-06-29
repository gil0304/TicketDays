//
//  TicketDaysApp.swift
//  TicketDays
//
//  Created by 落合遼梧 on 2026/06/22.
//

import SwiftUI
import SwiftData

@main
struct TicketDaysApp: App {
    @StateObject private var authManager = GoogleAuthManager()
    @StateObject private var syncManager = CalendarSyncManager()
    @StateObject private var notificationManager = NotificationManager()
    @StateObject private var router = AppRouter()

    private let modelContainer: ModelContainer = {
        let schema = Schema([
            AppUser.self,
            CalendarSource.self,
            CalendarEvent.self,
            CalendarColorCategoryRule.self,
            Ticket.self
        ])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Could not create SwiftData container: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .modelContainer(modelContainer)
                .environmentObject(authManager)
                .environmentObject(syncManager)
                .environmentObject(notificationManager)
                .environmentObject(router)
                .onOpenURL { url in
                    _ = authManager.handleOpenURL(url)
                }
                .task {
                    await authManager.restorePreviousSignIn()
                }
        }
    }
}
