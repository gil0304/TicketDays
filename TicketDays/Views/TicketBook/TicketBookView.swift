import SwiftData
import SwiftUI

struct TicketBookView: View {
    @Query(sort: \Ticket.startDate, order: .reverse) private var tickets: [Ticket]
    @State private var categoryFilter = "all"

    private var archivedTickets: [Ticket] {
        tickets.filter { ticket in
            let matchesStatus = ticket.isUsed
            let matchesCategory = categoryFilter == "all" || ticket.category.rawValue == categoryFilter
            return matchesStatus && matchesCategory
        }
    }

    private var groupedTickets: [(Date, [Ticket])] {
        let calendar = Calendar.current
        let groups = Dictionary(grouping: archivedTickets) { ticket in
            let components = calendar.dateComponents([.year, .month], from: ticket.startDate)
            return calendar.date(from: components) ?? ticket.startDate
        }
        return groups.keys.sorted(by: >).map { ($0, groups[$0] ?? []) }
    }

    private let columns = [
        GridItem(.adaptive(minimum: 168), spacing: 14)
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Picker("カテゴリ", selection: $categoryFilter) {
                    Text("すべて").tag("all")
                    ForEach(EventCategory.allCases) { category in
                        Text(category.displayName).tag(category.rawValue)
                    }
                }
                .pickerStyle(.menu)

                if groupedTickets.isEmpty {
                    ContentUnavailableView("半券はまだありません", systemImage: "books.vertical", description: Text("チケットを切ると、ここに年月別で保存されます。"))
                        .padding(.top, 48)
                } else {
                    ForEach(groupedTickets, id: \.0) { month, monthTickets in
                        VStack(alignment: .leading, spacing: 12) {
                            Text(TicketFormatters.monthTitle(month).uppercased())
                                .font(.caption.weight(.black))
                                .tracking(1.2)
                                .foregroundStyle(.secondary)

                            LazyVGrid(columns: columns, spacing: 14) {
                                ForEach(monthTickets) { ticket in
                                    NavigationLink(value: AppRoute.ticket(ticket.id)) {
                                        UsedTicketBookCard(ticket: ticket)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
            }
            .padding(20)
        }
        .background(Color(red: 0.98, green: 0.97, blue: 0.94))
        .navigationTitle("MY TICKET BOOK")
    }
}

private struct UsedTicketBookCard: View {
    let ticket: Ticket

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: ticket.category.symbolName)
                Text(ticket.category.ticketLabel)
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                Spacer(minLength: 4)
                Text(ticket.gateCode)
                    .font(.caption.monospacedDigit().weight(.black))
            }
            .font(.caption2.weight(.black))
            .foregroundStyle(ticket.category.color)

            Text(ticket.title)
                .font(.subheadline.weight(.black))
                .foregroundStyle(.primary)
                .lineLimit(2)
                .minimumScaleFactor(0.62)
                .frame(maxWidth: .infinity, minHeight: 36, alignment: .topLeading)

            Spacer(minLength: 0)

            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(TicketFormatters.compactDate(ticket.startDate))
                    Text(TicketFormatters.timeRange(start: ticket.startDate, end: ticket.endDate, isAllDay: ticket.isAllDay))
                }
                .font(.caption2.monospacedDigit().weight(.semibold))
                .foregroundStyle(.secondary)

                Spacer(minLength: 8)

                Text("USED")
                    .font(.caption.weight(.black))
                    .foregroundStyle(.red.opacity(0.82))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .overlay {
                        RoundedRectangle(cornerRadius: 4)
                            .stroke(.red.opacity(0.82), lineWidth: 1.5)
                    }
                    .rotationEffect(.degrees(-8))
            }
        }
        .padding(.leading, 13)
        .padding(.trailing, 20)
        .padding(.vertical, 12)
        .frame(height: 124)
        .background(Color.white)
        .clipShape(TornRightTicketShape())
        .overlay {
            TornRightTicketShape()
                .stroke(ticket.category.color.opacity(0.42), lineWidth: 1)
        }
        .overlay(alignment: .trailing) {
            TornEdgeDots(color: ticket.category.color.opacity(0.55))
                .frame(width: 12)
                .padding(.vertical, 9)
                .padding(.trailing, 4)
        }
        .shadow(color: .black.opacity(0.08), radius: 8, y: 4)
    }
}

private struct TornRightTicketShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let radius: CGFloat = 8
        let notchRadius: CGFloat = 5
        let step: CGFloat = 15

        path.move(to: CGPoint(x: rect.minX + radius, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - notchRadius, y: rect.minY))

        var y = rect.minY + step / 2
        while y < rect.maxY - step / 2 {
            path.addQuadCurve(
                to: CGPoint(x: rect.maxX - notchRadius, y: y + step / 2),
                control: CGPoint(x: rect.maxX + notchRadius, y: y + step / 4)
            )
            y += step
        }

        path.addLine(to: CGPoint(x: rect.maxX - notchRadius, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX + radius, y: rect.maxY))
        path.addQuadCurve(to: CGPoint(x: rect.minX, y: rect.maxY - radius), control: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + radius))
        path.addQuadCurve(to: CGPoint(x: rect.minX + radius, y: rect.minY), control: CGPoint(x: rect.minX, y: rect.minY))
        path.closeSubpath()
        return path
    }
}

private struct TornEdgeDots: View {
    let color: Color

    var body: some View {
        GeometryReader { proxy in
            VStack(spacing: 5) {
                ForEach(0..<max(Int(proxy.size.height / 10), 1), id: \.self) { _ in
                    Circle()
                        .fill(color)
                        .frame(width: 3, height: 3)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}
