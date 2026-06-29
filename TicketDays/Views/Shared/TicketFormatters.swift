import Foundation

enum TicketFormatters {
    static func date(_ date: Date) -> String {
        date.formatted(.dateTime.year().month(.twoDigits).day(.twoDigits).weekday(.abbreviated))
    }

    static func compactDate(_ date: Date) -> String {
        date.formatted(.dateTime.month(.twoDigits).day(.twoDigits).weekday(.abbreviated))
    }

    static func time(_ date: Date) -> String {
        date.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits))
    }

    static func timeRange(start: Date, end: Date, isAllDay: Bool) -> String {
        if isAllDay { return "ALL DAY" }
        return "\(time(start)) - \(time(end))"
    }

    static func monthTitle(_ date: Date) -> String {
        let year = date.formatted(.dateTime.year())
        let month = date.formatted(.dateTime.month(.wide))
        return "\(year) \(month)"
    }
}
