import Foundation
import SwiftData

@Model
final class CalendarSource {
    @Attribute(.unique) var id: String
    var googleCalendarId: String
    var name: String
    var colorHex: String?
    var isPrimary: Bool
    var isSelected: Bool
    var syncToken: String?
    var lastSyncedAt: Date?

    init(
        id: String = UUID().uuidString,
        googleCalendarId: String,
        name: String,
        colorHex: String? = nil,
        isPrimary: Bool = false,
        isSelected: Bool = true,
        syncToken: String? = nil,
        lastSyncedAt: Date? = nil
    ) {
        self.id = id
        self.googleCalendarId = googleCalendarId
        self.name = name
        self.colorHex = colorHex
        self.isPrimary = isPrimary
        self.isSelected = isSelected
        self.syncToken = syncToken
        self.lastSyncedAt = lastSyncedAt
    }
}
