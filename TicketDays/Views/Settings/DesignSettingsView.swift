import SwiftUI

struct DesignSettingsView: View {
    private let selector = TicketDesignSelector()
    @State private var selectedCategory: EventCategory = .leisure

    private var sampleTicket: Ticket {
        Ticket(
            eventId: "sample-event",
            googleEventId: "sample-google-event",
            calendarId: "sample-calendar",
            calendarName: "Sample Calendar",
            title: sampleTitle(for: selectedCategory),
            location: sampleLocation(for: selectedCategory),
            startDate: .now.addingTimeInterval(2 * 60 * 60),
            endDate: .now.addingTimeInterval(4 * 60 * 60),
            isAllDay: false,
            category: selectedCategory,
            designType: selector.designType(for: selectedCategory),
            ticketNumber: "0628-1830-TDY",
            seatCode: "A-12",
            gateCode: "03"
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                TicketTemplateView(ticket: sampleTicket)

                Picker("カテゴリ", selection: $selectedCategory) {
                    ForEach(EventCategory.allCases) { category in
                        Text(category.displayName).tag(category)
                    }
                }
                .pickerStyle(.menu)
                .tint(selectedCategory.color)

                VStack(alignment: .leading, spacing: 12) {
                    ForEach(EventCategory.allCases) { category in
                        Button {
                            selectedCategory = category
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: category.symbolName)
                                    .foregroundStyle(category.color)
                                    .frame(width: 24)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(category.displayName)
                                        .foregroundStyle(.primary)
                                    Text(category.ticketLabel)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                if selectedCategory == category {
                                    Image(systemName: "checkmark.seal.fill")
                                        .foregroundStyle(category.color)
                                }
                            }
                            .ticketChoiceCard(accent: category.color, isSelected: selectedCategory == category)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(20)
        }
        .background(TicketDaysTheme.paper)
        .navigationTitle("Design")
    }

    private func sampleTitle(for category: EventCategory) -> String {
        switch category {
        case .leisure: "友達と遊ぶ"
        case .travel: "夏休み旅行"
        case .live: "週末ライブ"
        case .school: "ゼミ発表"
        case .work: "午後の打ち合わせ"
        case .other: "特別な予定"
        }
    }

    private func sampleLocation(for category: EventCategory) -> String {
        switch category {
        case .travel: "HND"
        case .live: "Zepp"
        case .school: "Campus"
        case .work: "Room A"
        default: "Tokyo"
        }
    }
}
