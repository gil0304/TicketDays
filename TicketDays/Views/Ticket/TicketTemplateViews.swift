import SwiftUI

struct TicketTemplateView: View {
    let ticket: Ticket
    var compact = false
    var showUsedStamp = true
    var showsShadow = true

    var body: some View {
        PolishedTicketView(ticket: ticket, compact: compact, showsShadow: showsShadow)
            .frame(height: compact ? 136 : 214)
            .frame(maxWidth: .infinity)
            .overlay {
                if showUsedStamp && ticket.isUsed {
                    UsedStampView()
                        .scaleEffect(compact ? 0.58 : 0.9)
                        .rotationEffect(.degrees(-10))
                        .transition(.scale.combined(with: .opacity))
                }
            }
    }
}

private struct PolishedTicketView: View {
    let ticket: Ticket
    let compact: Bool
    let showsShadow: Bool

    private var style: TicketVisualStyle {
        TicketVisualStyle(category: ticket.category)
    }

    var body: some View {
        GeometryReader { proxy in
            let stubWidth = proxy.size.width * 0.24

            HStack(spacing: 0) {
                mainContent
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                    .padding(.leading, compact ? 14 : 20)
                    .padding(.trailing, compact ? 10 : 14)
                    .padding(.vertical, compact ? 12 : 18)

                PerforationLine(color: style.accent.opacity(0.74))
                    .frame(width: 1)
                    .padding(.vertical, compact ? 10 : 16)

                stubContent
                    .frame(width: stubWidth, height: proxy.size.height)
            }
            .background(style.background)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(style.accent.opacity(0.72), lineWidth: 1.2)
            }
            .shadow(color: .black.opacity(showsShadow ? 0.12 : 0), radius: showsShadow ? 12 : 0, y: showsShadow ? 7 : 0)
            .overlay(alignment: .topLeading) {
                style.decor
                    .frame(width: proxy.size.width * 0.34, height: proxy.size.height)
                    .opacity(compact ? 0.12 : 0.16)
                    .allowsHitTesting(false)
            }
        }
    }

    private var mainContent: some View {
        VStack(alignment: .leading, spacing: compact ? 8 : 11) {
            HStack(spacing: 8) {
                Image(systemName: ticket.category.symbolName)
                    .font((compact ? Font.caption : Font.callout).weight(.black))
                Text(ticket.category.ticketLabel)
                    .font((compact ? Font.caption2 : Font.caption).weight(.black))
                    .tracking(1.6)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                Spacer(minLength: 8)
                Text(ticket.category.displayName)
                    .font(.caption2.weight(.bold))
                    .lineLimit(1)
                    .padding(.horizontal, compact ? 7 : 9)
                    .padding(.vertical, compact ? 3 : 5)
                    .background(style.accent.opacity(style.isDark ? 0.22 : 0.14))
                    .clipShape(Capsule())
            }
            .foregroundStyle(style.foreground)

            Text(ticket.title)
                .font(.system(size: compact ? 19 : 29, weight: .black, design: .rounded))
                .foregroundStyle(style.title)
                .lineLimit(1)
                .minimumScaleFactor(0.42)
                .frame(maxWidth: .infinity, alignment: .leading)

            Spacer(minLength: 0)

            HStack(spacing: compact ? 10 : 18) {
                compactInfo(TicketFormatters.compactDate(ticket.startDate), icon: "calendar")
                compactInfo(TicketFormatters.timeRange(start: ticket.startDate, end: ticket.endDate, isAllDay: ticket.isAllDay), icon: "clock")
            }

            if !compact {
                compactInfo(ticket.location ?? "NO PLACE", icon: "mappin.and.ellipse")
            }

            Spacer(minLength: 0)

            HStack(alignment: .lastTextBaseline) {
                Text(ticket.ticketNumber)
                    .font((compact ? Font.caption2 : Font.caption).monospacedDigit().weight(.black))
                    .foregroundStyle(style.title)
                    .lineLimit(1)
                    .minimumScaleFactor(0.45)
                Spacer(minLength: 10)
                Text(style.footer)
                    .font((compact ? Font.caption2 : Font.caption).weight(.black))
                    .tracking(1.1)
                    .foregroundStyle(style.foreground.opacity(0.9))
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
            }
        }
    }

    private var stubContent: some View {
        VStack(spacing: compact ? 7 : 12) {
            Image(systemName: ticket.category.symbolName)
                .font(.system(size: compact ? 19 : 28, weight: .black))
            Text(ticket.gateCode)
                .font(.system(size: compact ? 28 : 44, weight: .black, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            Text(ticket.seatCode)
                .font((compact ? Font.caption2 : Font.caption).monospacedDigit().weight(.black))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            Spacer(minLength: 0)
            Text("STUB")
                .font(.caption2.weight(.black))
                .tracking(1.6)
                .lineLimit(1)
        }
        .foregroundStyle(style.foreground)
        .padding(.horizontal, compact ? 5 : 8)
        .padding(.vertical, compact ? 12 : 18)
        .background(style.stubBackground)
    }

    private func compactInfo(_ value: String, icon: String) -> some View {
        Label(value, systemImage: icon)
            .font((compact ? Font.caption2 : Font.caption).weight(.semibold))
            .foregroundStyle(style.muted)
            .lineLimit(1)
            .minimumScaleFactor(0.58)
    }
}

private struct TicketVisualStyle {
    let category: EventCategory

    var isDark: Bool {
        category == .live
    }

    var background: Color {
        switch category {
        case .leisure:
            Color(red: 1.00, green: 0.96, blue: 0.86)
        case .travel:
            Color(red: 0.90, green: 0.97, blue: 1.00)
        case .live:
            Color(red: 0.07, green: 0.07, blue: 0.10)
        case .school:
            Color(red: 0.94, green: 0.97, blue: 1.00)
        case .work:
            Color(red: 0.95, green: 0.96, blue: 0.97)
        case .other:
            Color(red: 0.98, green: 0.96, blue: 0.91)
        }
    }

    var stubBackground: Color {
        isDark ? Color.white.opacity(0.08) : accent.opacity(0.08)
    }

    var accent: Color {
        category.color
    }

    var foreground: Color {
        isDark ? Color.white : accent
    }

    var title: Color {
        isDark ? Color.white : Color(red: 0.07, green: 0.08, blue: 0.10)
    }

    var muted: Color {
        isDark ? Color.white.opacity(0.70) : Color.secondary
    }

    var footer: String {
        switch category {
        case .leisure: "HAVE FUN"
        case .travel: "BOARDING"
        case .live: "ADMIT ONE"
        case .school: "CHECK IN"
        case .work: "ACCESS"
        case .other: "ADMIT ONE"
        }
    }

    @ViewBuilder
    var decor: some View {
        switch category {
        case .leisure:
            Circle().fill(category.accentColor)
        case .travel:
            Image(systemName: "airplane")
                .font(.system(size: 92, weight: .bold))
                .foregroundStyle(accent)
                .rotationEffect(.degrees(18))
        case .live:
            Image(systemName: "waveform")
                .font(.system(size: 96, weight: .bold))
                .foregroundStyle(category.accentColor)
        case .school:
            Image(systemName: "book.closed.fill")
                .font(.system(size: 88, weight: .bold))
                .foregroundStyle(accent)
        case .work:
            RoundedRectangle(cornerRadius: 8).fill(accent)
        case .other:
            Image(systemName: "ticket.fill")
                .font(.system(size: 92, weight: .bold))
                .foregroundStyle(accent)
        }
    }
}

struct TicketSnapshotView: View {
    let ticket: Ticket

    var body: some View {
        TicketTemplateView(ticket: ticket, compact: false, showsShadow: false)
    }
}

private struct PerforationLine: View {
    let color: Color

    var body: some View {
        GeometryReader { proxy in
            VStack(spacing: 6) {
                ForEach(0..<max(Int(proxy.size.height / 13), 1), id: \.self) { _ in
                    Capsule()
                        .fill(color)
                        .frame(width: 2, height: 7)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

struct UsedStampView: View {
    var body: some View {
        Text("USED")
            .font(.system(size: 42, weight: .black, design: .rounded))
            .tracking(2)
            .foregroundStyle(Color.red.opacity(0.82))
            .padding(.horizontal, 22)
            .padding(.vertical, 8)
            .overlay {
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.red.opacity(0.82), lineWidth: 4)
            }
            .shadow(color: .white.opacity(0.65), radius: 0, x: 1, y: 1)
    }
}
