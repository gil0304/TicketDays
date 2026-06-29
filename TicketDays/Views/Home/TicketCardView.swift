import SwiftUI

struct TicketCardView: View {
    let ticket: Ticket

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: ticket.category.symbolName)
                Spacer()
                Circle()
                    .fill(ticket.category.color)
                    .frame(width: 8, height: 8)
            }
            .font(.body.weight(.bold))
            .foregroundStyle(ticket.category.color)

            Text(ticket.title)
                .font(.headline.weight(.black))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.55)
                .frame(height: 24, alignment: .topLeading)

            Text(TicketFormatters.compactDate(ticket.startDate))
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            Text(TicketFormatters.timeRange(start: ticket.startDate, end: ticket.endDate, isAllDay: ticket.isAllDay))
                .font(.caption.monospacedDigit().weight(.bold))
                .foregroundStyle(ticket.category.color)

            Spacer(minLength: 0)

            HStack {
                Text(ticket.category.displayName)
                    .font(.caption2.weight(.bold))
                Spacer()
                Text(ticket.seatCode)
                    .font(.caption.monospacedDigit().weight(.black))
            }
        }
        .padding(14)
        .frame(width: 166, height: 142)
        .ticketChoiceCard(accent: ticket.category.color)
    }
}
