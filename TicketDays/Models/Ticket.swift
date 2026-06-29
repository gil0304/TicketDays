import Foundation
import SwiftData

@Model
final class Ticket {
    @Attribute(.unique) var id: String
    var eventId: String
    var googleEventId: String
    var calendarId: String
    var calendarName: String
    var title: String
    var eventDescription: String?
    var location: String?
    var startDate: Date
    var endDate: Date
    var isAllDay: Bool
    var categoryRawValue: String
    var secondaryCategoryRawValue: String?
    var designTypeRawValue: String
    var ticketNumber: String
    var seatCode: String
    var gateCode: String
    var statusRawValue: String
    var isUsed: Bool
    var usedAt: Date?
    var htmlLink: String?
    var googleColorKey: String?
    var googleColorHex: String?
    var classificationConfidence: Double
    var matchedKeywords: [String]
    var note: String?
    var isFavorite: Bool
    var createdAt: Date
    var updatedAt: Date

    init(
        id: String = UUID().uuidString,
        eventId: String,
        googleEventId: String,
        calendarId: String,
        calendarName: String,
        title: String,
        eventDescription: String? = nil,
        location: String? = nil,
        startDate: Date,
        endDate: Date,
        isAllDay: Bool,
        category: EventCategory,
        secondaryCategory: EventCategory? = nil,
        designType: TicketDesignType,
        ticketNumber: String,
        seatCode: String,
        gateCode: String,
        status: TicketStatus = .upcoming,
        isUsed: Bool = false,
        usedAt: Date? = nil,
        htmlLink: String? = nil,
        googleColorKey: String? = nil,
        googleColorHex: String? = nil,
        classificationConfidence: Double = 0,
        matchedKeywords: [String] = [],
        note: String? = nil,
        isFavorite: Bool = false,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.eventId = eventId
        self.googleEventId = googleEventId
        self.calendarId = calendarId
        self.calendarName = calendarName
        self.title = title
        self.eventDescription = eventDescription
        self.location = location
        self.startDate = startDate
        self.endDate = endDate
        self.isAllDay = isAllDay
        self.categoryRawValue = category.rawValue
        self.secondaryCategoryRawValue = secondaryCategory?.rawValue
        self.designTypeRawValue = designType.rawValue
        self.ticketNumber = ticketNumber
        self.seatCode = seatCode
        self.gateCode = gateCode
        self.statusRawValue = status.rawValue
        self.isUsed = isUsed
        self.usedAt = usedAt
        self.htmlLink = htmlLink
        self.googleColorKey = googleColorKey
        self.googleColorHex = googleColorHex
        self.classificationConfidence = classificationConfidence
        self.matchedKeywords = matchedKeywords
        self.note = note
        self.isFavorite = isFavorite
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var category: EventCategory {
        get { EventCategory.normalized(rawValue: categoryRawValue) }
        set { categoryRawValue = newValue.rawValue }
    }

    var secondaryCategory: EventCategory? {
        get {
            guard let secondaryCategoryRawValue else { return nil }
            return EventCategory.normalized(rawValue: secondaryCategoryRawValue)
        }
        set { secondaryCategoryRawValue = newValue?.rawValue }
    }

    var designType: TicketDesignType {
        get { TicketDesignType(rawValue: designTypeRawValue) ?? .default }
        set { designTypeRawValue = newValue.rawValue }
    }

    var status: TicketStatus {
        get { TicketStatus(rawValue: statusRawValue) ?? .upcoming }
        set { statusRawValue = newValue.rawValue }
    }

    var displayStatus: TicketStatus {
        if isUsed { return .used }

        let now = Date()
        if now > endDate { return .missed }
        if now >= startDate.addingTimeInterval(-30 * 60) && now <= endDate { return .ready }
        return .upcoming
    }

    func updateStatus(referenceDate: Date = .now) {
        guard !isUsed else {
            status = .used
            return
        }

        if referenceDate > endDate {
            status = .missed
        } else if referenceDate >= startDate.addingTimeInterval(-30 * 60) && referenceDate <= endDate {
            status = .ready
        } else {
            status = .upcoming
        }
        updatedAt = referenceDate
    }

    func markUsed(at date: Date = .now) {
        isUsed = true
        usedAt = date
        status = .used
        updatedAt = date
    }
}
