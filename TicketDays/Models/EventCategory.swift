import SwiftUI

enum EventCategory: String, CaseIterable, Codable, Identifiable {
    case leisure
    case travel
    case live
    case school
    case work
    case other

    var id: String { rawValue }

    static func normalized(rawValue: String) -> EventCategory {
        if let category = EventCategory(rawValue: rawValue) {
            return category
        }

        switch rawValue {
        case "meal", "cafe", "exhibition", "movie", "birthday", "date", "shopping", "sports", "festival", "creative":
            return .leisure
        case "study", "school":
            return .school
        case "meeting", "presentation", "work":
            return .work
        case "travel":
            return .travel
        case "live":
            return .live
        default:
            return .other
        }
    }

    var displayName: String {
        switch self {
        case .leisure: "遊び"
        case .travel: "旅行"
        case .live: "ライブ"
        case .school: "学校"
        case .work: "仕事"
        case .other: "その他"
        }
    }

    var ticketLabel: String {
        switch self {
        case .leisure: "PLAY TICKET"
        case .travel: "TRAVEL PASS"
        case .live: "LIVE TICKET"
        case .school: "CAMPUS PASS"
        case .work: "WORK PASS"
        case .other: "DAY TICKET"
        }
    }

    var color: Color {
        switch self {
        case .leisure: Color(red: 0.88, green: 0.28, blue: 0.34)
        case .travel: Color(red: 0.04, green: 0.38, blue: 0.58)
        case .live: Color(red: 0.18, green: 0.16, blue: 0.22)
        case .school: Color(red: 0.22, green: 0.38, blue: 0.66)
        case .work: Color(red: 0.25, green: 0.28, blue: 0.33)
        case .other: Color(red: 0.40, green: 0.38, blue: 0.34)
        }
    }

    var accentColor: Color {
        switch self {
        case .leisure: Color(red: 1.0, green: 0.86, blue: 0.30)
        case .travel: Color(red: 0.56, green: 0.86, blue: 0.95)
        case .live: Color(red: 0.94, green: 0.22, blue: 0.48)
        case .school: Color(red: 0.78, green: 0.86, blue: 1.0)
        case .work: Color(red: 0.70, green: 0.76, blue: 0.82)
        case .other: Color(red: 0.86, green: 0.82, blue: 0.72)
        }
    }

    var symbolName: String {
        switch self {
        case .leisure: "sparkles"
        case .travel: "airplane"
        case .live: "music.mic"
        case .school: "graduationcap.fill"
        case .work: "briefcase.fill"
        case .other: "ticket.fill"
        }
    }
}
