import SwiftData
import SwiftUI

struct HomeView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var authManager: GoogleAuthManager
    @EnvironmentObject private var syncManager: CalendarSyncManager
    @EnvironmentObject private var notificationManager: NotificationManager
    @EnvironmentObject private var router: AppRouter

    @Query(sort: \Ticket.startDate) private var tickets: [Ticket]

    private var upcomingTickets: [Ticket] {
        tickets.filter { !$0.isUsed && $0.endDate >= .now }
    }

    private var nextTicket: Ticket? {
        upcomingTickets.first
    }

    private var todayTickets: [Ticket] {
        let calendar = Calendar.current
        return tickets.filter { !$0.isUsed && $0.endDate >= .now && calendar.isDateInToday($0.startDate) }
    }

    private var weekTickets: [Ticket] {
        let calendar = Calendar.current
        let weekEnd = calendar.date(byAdding: .day, value: 7, to: .now) ?? .now
        return upcomingTickets.filter { $0.startDate <= weekEnd }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                homeHeader

                if let nextTicket {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionTitle("次のチケット")
                        NavigationLink(value: AppRoute.ticket(nextTicket.id)) {
                            TicketTemplateView(ticket: nextTicket)
                        }
                        .buttonStyle(.plain)
                    }
                } else {
                    EmptyTicketState {
                        Task {
                            await syncManager.sync(
                                context: modelContext,
                                authManager: authManager,
                                notificationManager: notificationManager
                            )
                        }
                    }
                }

                TicketRail(title: "今日", tickets: todayTickets)
                TicketRail(title: "今週", tickets: weekTickets)

                Button {
                    router.openBook()
                } label: {
                    Label("チケット帳を開く", systemImage: "books.vertical.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(TicketDaysButtonStyle(variant: .secondary, accent: TicketDaysTheme.blue))
            }
            .padding(20)
        }
        .background(TicketDaysTheme.paper)
        .navigationTitle("Ticket Days")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    Task {
                        await syncManager.sync(context: modelContext, authManager: authManager, notificationManager: notificationManager)
                    }
                } label: {
                    if syncManager.isSyncing {
                        ProgressView()
                    } else {
                        Image(systemName: "arrow.clockwise")
                    }
                }
                .accessibilityLabel("同期")
            }

            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    NavigationLink(value: AppRoute.calendarSettings) {
                        Label("カレンダー設定", systemImage: "calendar")
                    }
                    NavigationLink(value: AppRoute.designSettings) {
                        Label("デザイン設定", systemImage: "paintpalette")
                    }
                    Button(role: .destructive) {
                        authManager.signOut()
                    } label: {
                        Label("ログアウト", systemImage: "rectangle.portrait.and.arrow.right")
                    }
                } label: {
                    Image(systemName: "gearshape")
                }
            }
        }
        .refreshable {
            await syncManager.sync(context: modelContext, authManager: authManager, notificationManager: notificationManager)
        }
        .task {
            syncManager.refreshTicketStatuses(context: modelContext)
            if tickets.isEmpty {
                await syncManager.sync(context: modelContext, authManager: authManager, notificationManager: notificationManager)
            }
        }
    }

    private var homeHeader: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 5) {
                Text("Today")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                Text("\(todayTickets.count)枚")
                    .font(.system(size: 34, weight: .black, design: .rounded))
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 5) {
                Text(syncManager.lastSyncedAt.map { TicketFormatters.time($0) } ?? "--:--")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if syncManager.isSyncing {
                    ProgressView()
                }
            }
        }
    }
}

private struct SectionTitle: View {
    let title: String

    init(_ title: String) {
        self.title = title
    }

    var body: some View {
        Text(title)
            .font(.caption.weight(.black))
            .tracking(1.2)
            .foregroundStyle(.secondary)
    }
}

private struct TicketRail: View {
    let title: String
    let tickets: [Ticket]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(title)
            if tickets.isEmpty {
                Text("なし")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 8)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(tickets) { ticket in
                            NavigationLink(value: AppRoute.ticket(ticket.id)) {
                                TicketCardView(ticket: ticket)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }
}

private struct EmptyTicketState: View {
    let syncAction: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "ticket")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
            Text("まだチケットがありません")
                .font(.headline)
            Button {
                syncAction()
            } label: {
                Label("Googleカレンダーを同期", systemImage: "arrow.clockwise")
            }
            .buttonStyle(TicketDaysButtonStyle(variant: .primary, accent: TicketDaysTheme.blue))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 42)
        .ticketChoiceCard(accent: TicketDaysTheme.blue)
    }
}
