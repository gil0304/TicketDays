import Foundation
import SwiftData

@Model
final class CalendarEvent {
    @Attribute(.unique) var id: String
    var googleEventId: String
    var calendarId: String
    var calendarName: String
    var title: String
    var eventDescription: String?
    var location: String?
    var startDate: Date
    var endDate: Date
    var isAllDay: Bool
    var status: String
    var htmlLink: String?
    var colorId: String?
    var googleColorKey: String?
    var googleColorHex: String?
    var updatedAt: Date?

    init(
        id: String = UUID().uuidString,
        googleEventId: String,
        calendarId: String,
        calendarName: String,
        title: String,
        eventDescription: String? = nil,
        location: String? = nil,
        startDate: Date,
        endDate: Date,
        isAllDay: Bool,
        status: String,
        htmlLink: String? = nil,
        colorId: String? = nil,
        googleColorKey: String? = nil,
        googleColorHex: String? = nil,
        updatedAt: Date? = nil
    ) {
        self.id = id
        self.googleEventId = googleEventId
        self.calendarId = calendarId
        self.calendarName = calendarName
        self.title = title
        self.eventDescription = eventDescription
        self.location = location
        self.startDate = startDate
        self.endDate = endDate
        self.isAllDay = isAllDay
        self.status = status
        self.htmlLink = htmlLink
        self.colorId = colorId
        self.googleColorKey = googleColorKey
        self.googleColorHex = googleColorHex
        self.updatedAt = updatedAt
    }
}
