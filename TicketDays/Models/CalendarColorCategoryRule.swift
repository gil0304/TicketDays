import Foundation
import SwiftData

@Model
final class CalendarColorCategoryRule {
    @Attribute(.unique) var colorKey: String
    var colorHex: String?
    var label: String
    var categoryRawValue: String
    var updatedAt: Date

    init(
        colorKey: String,
        colorHex: String?,
        label: String,
        category: EventCategory,
        updatedAt: Date = .now
    ) {
        self.colorKey = colorKey
        self.colorHex = colorHex
        self.label = label
        self.categoryRawValue = category.rawValue
        self.updatedAt = updatedAt
    }

    var category: EventCategory {
        get { EventCategory.normalized(rawValue: categoryRawValue) }
        set { categoryRawValue = newValue.rawValue }
    }
}
