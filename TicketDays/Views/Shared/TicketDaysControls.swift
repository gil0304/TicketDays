import SwiftUI

enum TicketDaysTheme {
    static let paper = Color(red: 0.98, green: 0.97, blue: 0.94)
    static let ink = Color(red: 0.08, green: 0.08, blue: 0.09)
    static let muted = Color.secondary
    static let line = Color.black.opacity(0.12)
    static let blue = Color(red: 0.06, green: 0.36, blue: 0.55)
}

enum TicketDaysButtonVariant {
    case primary
    case secondary
    case quiet
}

struct TicketDaysButtonStyle: ButtonStyle {
    var variant: TicketDaysButtonVariant = .secondary
    var accent: Color = TicketDaysTheme.blue

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.callout.weight(.black))
            .lineLimit(1)
            .minimumScaleFactor(0.72)
            .foregroundStyle(foreground)
            .padding(.horizontal, 16)
            .frame(minHeight: variant == .quiet ? 42 : 50)
            .background(background)
            .overlay(alignment: .trailing) {
                if variant != .quiet {
                    PerforationDots(color: foreground.opacity(0.28))
                        .frame(width: 16)
                        .padding(.vertical, 8)
                        .padding(.trailing, 6)
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(border, lineWidth: 1.2)
            }
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .shadow(color: .black.opacity(configuration.isPressed ? 0.04 : shadowOpacity), radius: 9, y: configuration.isPressed ? 2 : 5)
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(.snappy(duration: 0.14), value: configuration.isPressed)
    }

    private var background: Color {
        switch variant {
        case .primary:
            accent
        case .secondary:
            Color.white.opacity(0.86)
        case .quiet:
            accent.opacity(0.10)
        }
    }

    private var foreground: Color {
        switch variant {
        case .primary:
            .white
        case .secondary, .quiet:
            accent
        }
    }

    private var border: Color {
        switch variant {
        case .primary:
            accent.opacity(0.78)
        case .secondary, .quiet:
            accent.opacity(0.36)
        }
    }

    private var shadowOpacity: Double {
        variant == .primary ? 0.12 : 0.07
    }
}

struct TicketChoiceCardStyle: ViewModifier {
    let accent: Color
    let isSelected: Bool

    func body(content: Content) -> some View {
        content
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(isSelected ? accent.opacity(0.12) : Color.white.opacity(0.82))
            .overlay(alignment: .trailing) {
                PerforationDots(color: accent.opacity(isSelected ? 0.45 : 0.22))
                    .frame(width: 14)
                    .padding(.vertical, 8)
                    .padding(.trailing, 5)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(isSelected ? accent.opacity(0.68) : TicketDaysTheme.line, lineWidth: isSelected ? 1.4 : 1)
            }
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .shadow(color: .black.opacity(isSelected ? 0.08 : 0.04), radius: 8, y: 4)
    }
}

extension View {
    func ticketChoiceCard(accent: Color, isSelected: Bool = false) -> some View {
        modifier(TicketChoiceCardStyle(accent: accent, isSelected: isSelected))
    }
}

private struct PerforationDots: View {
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
