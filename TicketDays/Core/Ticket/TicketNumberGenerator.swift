import Foundation

struct TicketNumberGenerator {
    private let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "MMdd-HHmm"
        return formatter
    }()

    func ticketNumber(title: String, startDate: Date, location: String?) -> String {
        let datePart = dateFormatter.string(from: startDate)
        let placePart = locationCode(from: location ?? title)
        return "\(datePart)-\(placePart)"
    }

    func seatCode(seed: String) -> String {
        let letters = Array("ABCDEFGHJKLMNPQRSTUVWXYZ")
        let hash = abs(seed.stableHash)
        let row = letters[hash % letters.count]
        let number = (hash / 7) % 48 + 1
        return "\(row)-\(String(format: "%02d", number))"
    }

    func gateCode(seed: String) -> String {
        let gate = abs(seed.stableHash) % 12 + 1
        return String(format: "%02d", gate)
    }

    private func locationCode(from source: String) -> String {
        let scalars = source.unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) }
        let text = String(String.UnicodeScalarView(scalars)).uppercased()
        if text.isEmpty { return "TKT" }
        return String(text.prefix(3)).padding(toLength: 3, withPad: "X", startingAt: 0)
    }
}

private extension String {
    var stableHash: Int {
        unicodeScalars.reduce(5381) { partialResult, scalar in
            ((partialResult << 5) &+ partialResult) &+ Int(scalar.value)
        }
    }
}
