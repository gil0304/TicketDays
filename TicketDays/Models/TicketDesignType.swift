import Foundation

enum TicketDesignType: String, CaseIterable, Codable, Identifiable {
    case `default`
    case restaurant
    case cafeReceipt
    case travel
    case live
    case exhibition
    case movie
    case presentationPass

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .default: "イベントチケット"
        case .restaurant: "レストラン予約券"
        case .cafeReceipt: "カフェレシート"
        case .travel: "搭乗券・切符"
        case .live: "ライブチケット"
        case .exhibition: "美術館チケット"
        case .movie: "映画チケット"
        case .presentationPass: "登壇パス"
        }
    }
}
