import Foundation

struct TicketDesignSelector {
    func designType(for category: EventCategory) -> TicketDesignType {
        switch category {
        case .leisure:
            return .default
        case .travel:
            return .travel
        case .live:
            return .live
        case .school:
            return .default
        case .work:
            return .presentationPass
        case .other:
            return .default
        }
    }
}
