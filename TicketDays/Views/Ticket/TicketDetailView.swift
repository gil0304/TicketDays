import SwiftData
import SwiftUI

struct TicketDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var router: AppRouter

    @Bindable var ticket: Ticket

    @State private var shareItems: [Any] = []
    @State private var isShowingShareSheet = false

    private let selector = TicketDesignSelector()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                TicketTemplateView(ticket: ticket)
                    .padding(.top, 12)

                statusPanel
                actionPanel
                detailsPanel
            }
            .padding(20)
        }
        .background(Color(red: 0.98, green: 0.97, blue: 0.94))
        .navigationTitle(ticket.title)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $isShowingShareSheet) {
            ShareSheet(items: shareItems)
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    shareTicket()
                } label: {
                    Image(systemName: "square.and.arrow.up")
                }
                .accessibilityLabel("共有")
            }
        }
        .onAppear {
            ticket.updateStatus()
        }
    }

    private var statusPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(ticket.displayStatus.displayName, systemImage: statusIcon)
                    .font(.headline)
                    .foregroundStyle(ticket.category.color)
                Spacer()
                Text(ticket.category.ticketLabel)
                    .font(.caption.weight(.black))
                    .tracking(1.1)
                .foregroundStyle(.secondary)
            }

            Text(statusMessage)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .ticketChoiceCard(accent: ticket.category.color)
    }

    private var actionPanel: some View {
        VStack(spacing: 12) {
            switch ticket.displayStatus {
            case .ready:
                Button {
                    router.openCut(id: ticket.id)
                } label: {
                    Label("チケットを切る", systemImage: "hand.draw.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(TicketDaysButtonStyle(variant: .primary, accent: ticket.category.color))
            case .used, .archived:
                Button {
                    router.openBook()
                } label: {
                    Label("半券帳で見る", systemImage: "books.vertical.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(TicketDaysButtonStyle(variant: .primary, accent: ticket.category.color))
            case .missed:
                Button {
                    markUsed()
                } label: {
                    Label("半券として保存", systemImage: "checkmark.seal.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(TicketDaysButtonStyle(variant: .primary, accent: ticket.category.color))
            case .upcoming:
                EmptyView()
            }

            Menu {
                ForEach(EventCategory.allCases) { category in
                    Button {
                        ticket.category = category
                        ticket.designType = selector.designType(for: category)
                        save()
                    } label: {
                        Label(category.displayName, systemImage: category.symbolName)
                    }
                }
            } label: {
                Label("カテゴリ変更", systemImage: "tag")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(TicketDaysButtonStyle(variant: .quiet, accent: ticket.category.color))

            Button {
                shareTicket()
            } label: {
                Label("画像を共有", systemImage: "square.and.arrow.up")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(TicketDaysButtonStyle(variant: .secondary, accent: ticket.category.color))
        }
    }

    private var detailsPanel: some View {
        VStack(alignment: .leading, spacing: 14) {
            DetailRow(label: "日付", value: TicketFormatters.date(ticket.startDate), systemImage: "calendar")
            DetailRow(label: "時間", value: TicketFormatters.timeRange(start: ticket.startDate, end: ticket.endDate, isAllDay: ticket.isAllDay), systemImage: "clock")
            DetailRow(label: "場所", value: ticket.location ?? "未設定", systemImage: "mappin.and.ellipse")
            DetailRow(label: "カレンダー", value: ticket.calendarName, systemImage: "calendar.badge.checkmark")
            if let usedAt = ticket.usedAt {
                DetailRow(label: "使用日時", value: TicketFormatters.date(usedAt) + " " + TicketFormatters.time(usedAt), systemImage: "checkmark.seal")
            }
            if let htmlLink = ticket.htmlLink, let url = URL(string: htmlLink) {
                Link(destination: url) {
                    Label("Google Calendarで開く", systemImage: "arrow.up.forward.app")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .padding(16)
        .ticketChoiceCard(accent: ticket.category.color)
    }

    private var statusIcon: String {
        switch ticket.displayStatus {
        case .upcoming: "ticket"
        case .ready: "hand.tap.fill"
        case .used: "checkmark.seal.fill"
        case .missed: "clock.badge.exclamationmark"
        case .archived: "archivebox.fill"
        }
    }

    private var statusMessage: String {
        switch ticket.displayStatus {
        case .upcoming:
            "開演前"
        case .ready:
            "入場できます"
        case .used:
            "半券帳に保存済み"
        case .missed:
            "未入場"
        case .archived:
            "保存済み"
        }
    }

    private func markUsed() {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.72)) {
            ticket.markUsed()
        }
        save()
    }

    private func save() {
        ticket.updatedAt = .now
        try? modelContext.save()
    }

    private func shareTicket() {
        guard let shareItem = TicketImageRenderer.shareItem(for: ticket) else { return }
        shareItems = [shareItem]
        isShowingShareSheet = true
    }
}

private struct DetailRow: View {
    let label: String
    let value: String
    var systemImage: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: systemImage)
                .foregroundStyle(.secondary)
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 3) {
                Text(label)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.subheadline.weight(.medium))
                    .lineLimit(3)
                    .minimumScaleFactor(0.75)
            }
            Spacer(minLength: 0)
        }
    }
}
