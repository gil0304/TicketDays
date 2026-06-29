import Foundation

enum GoogleCalendarColorPalette {
    nonisolated static func eventColorKey(id: String) -> String {
        "event:\(id)"
    }

    nonisolated static func calendarColorKey(hex: String) -> String {
        "calendar:\(normalizedHex(hex))"
    }

    nonisolated static func normalizedHex(_ hex: String) -> String {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        guard cleaned.count == 6 else { return hex.lowercased() }
        return "#\(cleaned.lowercased())"
    }

    nonisolated static func eventColorHex(for id: String) -> String? {
        eventColors[id]
    }

    nonisolated private static let eventColors: [String: String] = [
        "1": "#a4bdfc",
        "2": "#7ae7bf",
        "3": "#dbadff",
        "4": "#ff887c",
        "5": "#fbd75b",
        "6": "#ffb878",
        "7": "#46d6db",
        "8": "#e1e1e1",
        "9": "#5484ed",
        "10": "#51b749",
        "11": "#dc2127"
    ]
}
