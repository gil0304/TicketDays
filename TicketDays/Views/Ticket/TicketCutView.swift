import SwiftData
import SwiftUI

struct TicketCutView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Bindable var ticket: Ticket
    @State private var cutProgress: CGFloat = 0
    @State private var didCut = false

    var body: some View {
        VStack(spacing: 26) {
            Spacer(minLength: 34)

            TraceCutTicketView(ticket: ticket, cutProgress: cutProgress, didCut: didCut)
                .padding(.horizontal, 18)
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            guard !didCut else { return }
                            updateCutProgress(from: value.location.y)
                        }
                        .onEnded { _ in
                            guard !didCut else { return }
                            if cutProgress > 0.92 {
                                finishCut()
                            } else {
                                withAnimation(.spring(response: 0.32, dampingFraction: 0.78)) {
                                    cutProgress = 0
                                }
                            }
                        }
                )

            VStack(spacing: 9) {
                Text(didCut ? "チケット帳に保存しました" : "点線をなぞって入場")
                    .font(.headline)
                Text(didCut ? "USEDスタンプが押され、半券として残ります。" : "点線の上から下まで指でなぞると切れます。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            if didCut {
                Button {
                    dismiss()
                } label: {
                    Label("詳細へ戻る", systemImage: "checkmark")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(TicketDaysButtonStyle(variant: .primary, accent: ticket.category.color))
                .padding(.horizontal, 28)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            Spacer()
        }
        .background(Color(red: 0.98, green: 0.97, blue: 0.94))
        .navigationTitle("Ticket Cut")
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.success, trigger: didCut)
    }

    private func updateCutProgress(from yLocation: CGFloat) {
        let normalized = min(max((yLocation - 18) / 212, 0), 1)
        if normalized > cutProgress {
            withAnimation(.linear(duration: 0.05)) {
                cutProgress = normalized
            }
        }
    }

    private func finishCut() {
        withAnimation(.spring(response: 0.58, dampingFraction: 0.70)) {
            cutProgress = 1
            didCut = true
            ticket.markUsed()
        }

        try? modelContext.save()
    }
}

private struct TraceCutTicketView: View {
    let ticket: Ticket
    let cutProgress: CGFloat
    let didCut: Bool

    var body: some View {
        GeometryReader { proxy in
            let availableWidth = proxy.size.width
            let maxSeparatedGap = min(availableWidth * 0.105, 44)
            let gap = didCut ? maxSeparatedGap : 0
            let ticketWidth = min(availableWidth - gap, 620)
            let ticketHeight = ticketWidth / 1.72
            let mainWidth = ticketWidth * 0.74
            let stubWidth = ticketWidth - mainWidth
            let cutLineX = mainWidth - ticketWidth / 2

            ZStack {
                HStack(spacing: gap) {
                    TicketCutMainPane(ticket: ticket)
                        .frame(width: mainWidth, height: ticketHeight)
                        .clipShape(didCut ? AnyShape(LeftTicketPieceShape()) : AnyShape(ProgressiveLeftTicketPieceShape(progress: cutProgress)))
                        .overlay {
                            if didCut {
                                LeftTicketPieceShape()
                                    .stroke(ticket.category.color.opacity(0.5), lineWidth: 1.2)
                            } else if cutProgress > 0.02 {
                                ActiveCutEdgeStroke(side: .mainRight, progress: cutProgress)
                                    .stroke(ticket.category.color.opacity(0.48), style: StrokeStyle(lineWidth: 1.1, lineCap: .round, lineJoin: .round))
                            }
                        }

                    TicketCutStubPane(ticket: ticket)
                        .frame(width: stubWidth, height: ticketHeight)
                        .clipShape(didCut ? AnyShape(RightTicketPieceShape()) : AnyShape(ProgressiveRightStubPieceShape(progress: cutProgress)))
                        .overlay {
                            if didCut {
                                RightTicketPieceShape()
                                    .stroke(ticket.category.color.opacity(0.5), lineWidth: 1.2)
                            } else if cutProgress > 0.02 {
                                ActiveCutEdgeStroke(side: .stubLeft, progress: cutProgress)
                                    .stroke(ticket.category.color.opacity(0.34), style: StrokeStyle(lineWidth: 1.1, lineCap: .round, lineJoin: .round))
                            }
                        }
                        .offset(y: didCut ? 12 : 0)
                        .rotationEffect(.degrees(didCut ? 2.5 : 0))
                        .shadow(color: .black.opacity(didCut ? 0.14 : 0), radius: 12, y: 8)
                }
                .frame(width: ticketWidth + gap, height: ticketHeight)
                .clipShape(didCut ? AnyShape(Rectangle()) : AnyShape(RoundedRectangle(cornerRadius: 8, style: .continuous)))
                .overlay {
                    if !didCut {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .stroke(ticket.category.color.opacity(0.5), lineWidth: 1.2)
                    }
                }
                .shadow(color: .black.opacity(0.12), radius: 14, y: 8)

                if !didCut {
                    CutTraceOverlay(
                        color: ticket.category.color,
                        progress: cutProgress
                    )
                    .frame(width: 40, height: ticketHeight + 2)
                    .offset(x: cutLineX, y: -1)
                }

                if didCut {
                    UsedStampView()
                        .scaleEffect(0.82)
                        .offset(x: -ticketWidth * 0.15, y: 8)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .frame(height: 236)
    }
}

private struct TicketCutMainPane: View {
    let ticket: Ticket

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Text(ticket.category.ticketLabel)
                    .font(.caption.weight(.black))
                    .tracking(1.1)
                    .lineLimit(1)
                    .minimumScaleFactor(0.62)
                Spacer(minLength: 8)
                Text(ticket.category.displayName)
                    .font(.caption2.weight(.bold))
                    .lineLimit(1)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(ticket.category.color.opacity(0.12))
                    .clipShape(Capsule())
            }
            .foregroundStyle(ticket.category.color)

            Text(ticket.title)
                .font(.system(size: 28, weight: .black, design: .rounded))
                .lineLimit(2)
                .minimumScaleFactor(0.52)

            Spacer(minLength: 4)

            VStack(alignment: .leading, spacing: 7) {
                Label(TicketFormatters.date(ticket.startDate), systemImage: "calendar")
                Label(TicketFormatters.timeRange(start: ticket.startDate, end: ticket.endDate, isAllDay: ticket.isAllDay), systemImage: "clock")
                Label(ticket.location ?? "NO PLACE", systemImage: "mappin.and.ellipse")
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)

            Spacer(minLength: 4)

            HStack(spacing: 12) {
                Text(ticket.ticketNumber)
                    .font(.caption.monospacedDigit().weight(.black))
                    .lineLimit(1)
                    .minimumScaleFactor(0.52)
                Spacer(minLength: 8)
                Text("ADMIT ONE")
                    .font(.caption.weight(.black))
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
            }
        }
        .padding(.leading, 20)
        .padding(.trailing, 18)
        .padding(.vertical, 18)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(Color.white)
    }
}

private struct TicketCutStubPane: View {
    let ticket: Ticket

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: ticket.category.symbolName)
                .font(.title2.weight(.bold))
            Text(ticket.gateCode)
                .font(.system(size: 34, weight: .black, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.55)
            Text(ticket.seatCode)
                .font(.caption.monospacedDigit().weight(.black))
                .rotationEffect(.degrees(90))
                .fixedSize()
            Spacer(minLength: 0)
            Text("STUB")
                .font(.caption2.weight(.black))
                .tracking(1.4)
                .lineLimit(1)
                .minimumScaleFactor(0.65)
        }
        .foregroundStyle(ticket.category.color)
        .padding(.vertical, 18)
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.white)
    }
}

private struct CutTraceOverlay: View {
    let color: Color
    let progress: CGFloat

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .top) {
                VerticalPerforation(color: color.opacity(0.62), progress: progress)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .allowsHitTesting(false)
    }
}

private struct VerticalPerforation: View {
    let color: Color
    let progress: CGFloat

    var body: some View {
        GeometryReader { proxy in
            let height = proxy.size.height
            let cutY = height * min(max(progress, 0), 1)
            let dotCount = max(Int(height / 13), 1)

            ZStack {
                ForEach(0..<dotCount, id: \.self) { index in
                    let y = CGFloat(index) * 13 + 4

                    if y > cutY + 5 {
                        Capsule()
                            .fill(color)
                            .frame(width: 2, height: 7)
                            .position(x: proxy.size.width / 2, y: y)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

private enum ActiveCutSide {
    case mainRight
    case stubLeft
}

private struct ProgressiveLeftTicketPieceShape: Shape {
    let progress: CGFloat

    func path(in rect: CGRect) -> Path {
        let progress = min(max(progress, 0), 1)
        guard progress > 0.001 else { return Path(rect) }

        var path = Path()
        let cutY = rect.minY + rect.height * progress
        let joinY = min(cutY + 10, rect.maxY)

        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: activeCutPoint(in: rect, y: rect.minY, index: 0, side: .mainRight))
        addActiveCutEdge(to: &path, in: rect, fromY: rect.minY, toY: cutY, side: .mainRight)

        if progress < 0.995 {
            path.addLine(to: CGPoint(x: rect.maxX, y: joinY))
        }

        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

private struct ProgressiveRightStubPieceShape: Shape {
    let progress: CGFloat

    func path(in rect: CGRect) -> Path {
        let progress = min(max(progress, 0), 1)
        guard progress > 0.001 else { return Path(rect) }

        var path = Path()
        let cutY = rect.minY + rect.height * progress
        let joinY = min(cutY + 10, rect.maxY)

        path.move(to: activeCutPoint(in: rect, y: rect.minY, index: 0, side: .stubLeft))
        addActiveCutEdge(to: &path, in: rect, fromY: rect.minY, toY: cutY, side: .stubLeft)

        if progress < 0.995 {
            path.addLine(to: CGPoint(x: rect.minX, y: joinY))
        }

        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.closeSubpath()
        return path
    }
}

private struct ActiveCutEdgeStroke: Shape {
    let side: ActiveCutSide
    let progress: CGFloat

    func path(in rect: CGRect) -> Path {
        let progress = min(max(progress, 0), 1)
        guard progress > 0.001 else { return Path() }

        var path = Path()
        let cutY = rect.minY + rect.height * progress

        path.move(to: activeCutPoint(in: rect, y: rect.minY, index: 0, side: side))
        addActiveCutEdge(to: &path, in: rect, fromY: rect.minY, toY: cutY, side: side)
        return path
    }
}

private func addActiveCutEdge(to path: inout Path, in rect: CGRect, fromY: CGFloat, toY: CGFloat, side: ActiveCutSide) {
    let step: CGFloat = 9
    var y = fromY
    var index = 1

    while y < toY {
        let nextY = min(y + step, toY)
        let midY = (y + nextY) / 2

        path.addLine(to: activeCutPoint(in: rect, y: midY, index: index, side: side))
        path.addLine(to: activeCutPoint(in: rect, y: nextY, index: index + 1, side: side))

        y = nextY
        index += 2
    }
}

private func activeCutPoint(in rect: CGRect, y: CGFloat, index: Int, side: ActiveCutSide) -> CGPoint {
    let baseInset: CGFloat = 8.5
    let offsets: [CGFloat] = [0.6, 2.9, 1.1, 3.8, 1.7, 3.1, 0.9, 2.2]
    let inset = baseInset + offsets[index % offsets.count]

    switch side {
    case .mainRight:
        return CGPoint(x: rect.maxX - inset, y: y)
    case .stubLeft:
        return CGPoint(x: rect.minX + inset, y: y)
    }
}

private struct LeftTicketPieceShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let radius: CGFloat = 8

        path.move(to: CGPoint(x: rect.minX + radius, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        addTornEdge(to: &path, fromY: rect.minY, toY: rect.maxY, x: rect.maxX, outward: 1)
        path.addLine(to: CGPoint(x: rect.minX + radius, y: rect.maxY))
        path.addQuadCurve(to: CGPoint(x: rect.minX, y: rect.maxY - radius), control: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + radius))
        path.addQuadCurve(to: CGPoint(x: rect.minX + radius, y: rect.minY), control: CGPoint(x: rect.minX, y: rect.minY))
        path.closeSubpath()
        return path
    }
}

private struct RightTicketPieceShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let radius: CGFloat = 8

        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        addTornEdge(to: &path, fromY: rect.minY, toY: rect.maxY, x: rect.minX, outward: -1)
        path.addLine(to: CGPoint(x: rect.maxX - radius, y: rect.maxY))
        path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.maxY - radius), control: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + radius))
        path.addQuadCurve(to: CGPoint(x: rect.maxX - radius, y: rect.minY), control: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        path.closeSubpath()
        return path
    }
}

private func addTornEdge(to path: inout Path, fromY: CGFloat, toY: CGFloat, x: CGFloat, outward: CGFloat) {
    let step: CGFloat = 10
    let offsets: [CGFloat] = [0.9, 2.2, 0.65, 1.75, 1.1, 2.0]
    var y = fromY
    var index = 0

    while y < toY {
        let nextY = min(y + step, toY)
        let midY = (y + nextY) / 2
        path.addLine(to: CGPoint(x: x + outward * offsets[index % offsets.count], y: midY))
        path.addLine(to: CGPoint(x: x, y: nextY))
        y = nextY
        index += 1
    }
}

private struct AnyShape: Shape, @unchecked Sendable {
    private let makePath: (CGRect) -> Path

    init<S: Shape>(_ shape: S) {
        makePath = { rect in
            shape.path(in: rect)
        }
    }

    func path(in rect: CGRect) -> Path {
        makePath(rect)
    }
}
