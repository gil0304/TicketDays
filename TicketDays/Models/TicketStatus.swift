import Foundation

enum TicketStatus: String, CaseIterable, Codable, Identifiable {
    case upcoming
    case ready
    case used
    case missed
    case archived

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .upcoming: "未使用"
        case .ready: "入場可能"
        case .used: "使用済み"
        case .missed: "未入場"
        case .archived: "保存済み"
        }
    }
}
