import Foundation

enum GoogleCalendarServiceError: LocalizedError {
    case invalidURL
    case unauthorized
    case syncTokenExpired
    case serverError(Int, String)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Google Calendar APIのURLを作成できませんでした。"
        case .unauthorized:
            return "Google Calendar APIの認証に失敗しました。Googleログインをやり直してください。"
        case .syncTokenExpired:
            return "Google Calendarの同期トークンが期限切れです。フル同期をやり直します。"
        case let .serverError(statusCode, message):
            return "Google Calendar APIエラー: \(statusCode) \(message)"
        }
    }
}

struct CalendarEventsPage {
    let events: [GoogleCalendarEvent]
    let nextSyncToken: String?
}

struct GoogleCalendarService {
    private let baseURL = URL(string: "https://www.googleapis.com/calendar/v3")!
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func fetchCalendarList(accessToken: String) async throws -> [GoogleCalendarListItem] {
        var components = URLComponents(url: baseURL.appendingPathComponent("users/me/calendarList"), resolvingAgainstBaseURL: false)
        components?.queryItems = [
            URLQueryItem(name: "minAccessRole", value: "reader"),
            URLQueryItem(name: "showHidden", value: "true")
        ]

        guard let url = components?.url else { throw GoogleCalendarServiceError.invalidURL }
        let response: GoogleCalendarListResponse = try await send(url: url, accessToken: accessToken)
        return response.items
    }

    func fetchEvents(
        calendarId: String,
        accessToken: String,
        timeMin: Date,
        timeMax: Date,
        syncToken: String?
    ) async throws -> CalendarEventsPage {
        var allEvents: [GoogleCalendarEvent] = []
        var pageToken: String?
        var nextSyncToken: String?

        repeat {
            var components = URLComponents(url: eventsURL(calendarId: calendarId), resolvingAgainstBaseURL: false)
            var queryItems = [
                URLQueryItem(name: "maxResults", value: "2500"),
                URLQueryItem(name: "showDeleted", value: "true")
            ]

            if let syncToken {
                queryItems.append(URLQueryItem(name: "syncToken", value: syncToken))
            } else {
                queryItems.append(contentsOf: [
                    URLQueryItem(name: "singleEvents", value: "true"),
                    URLQueryItem(name: "orderBy", value: "startTime"),
                    URLQueryItem(name: "timeMin", value: Self.apiDateFormatter.string(from: timeMin)),
                    URLQueryItem(name: "timeMax", value: Self.apiDateFormatter.string(from: timeMax))
                ])
            }

            if let pageToken {
                queryItems.append(URLQueryItem(name: "pageToken", value: pageToken))
            }

            components?.queryItems = queryItems
            guard let url = components?.url else { throw GoogleCalendarServiceError.invalidURL }

            let response: GoogleCalendarEventsResponse = try await send(url: url, accessToken: accessToken)
            allEvents.append(contentsOf: response.items)
            pageToken = response.nextPageToken
            nextSyncToken = response.nextSyncToken ?? nextSyncToken
        } while pageToken != nil

        return CalendarEventsPage(events: allEvents, nextSyncToken: nextSyncToken)
    }

    private func eventsURL(calendarId: String) -> URL {
        let allowed = CharacterSet.urlPathAllowed.subtracting(CharacterSet(charactersIn: "/?#"))
        let encodedId = calendarId.addingPercentEncoding(withAllowedCharacters: allowed) ?? calendarId
        return URL(string: "\(baseURL.absoluteString)/calendars/\(encodedId)/events")!
    }

    private func send<Response: Decodable>(url: URL, accessToken: String) async throws -> Response {
        var request = URLRequest(url: url)
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let (data, urlResponse) = try await session.data(for: request)
        guard let httpResponse = urlResponse as? HTTPURLResponse else {
            throw GoogleCalendarServiceError.serverError(-1, "No HTTP response")
        }

        switch httpResponse.statusCode {
        case 200..<300:
            return try JSONDecoder.googleCalendar.decode(Response.self, from: data)
        case 401, 403:
            throw GoogleCalendarServiceError.unauthorized
        case 410:
            throw GoogleCalendarServiceError.syncTokenExpired
        default:
            let message = String(data: data, encoding: .utf8) ?? HTTPURLResponse.localizedString(forStatusCode: httpResponse.statusCode)
            throw GoogleCalendarServiceError.serverError(httpResponse.statusCode, message)
        }
    }

    private static let apiDateFormatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter
    }()
}

struct GoogleCalendarListResponse: Decodable {
    let items: [GoogleCalendarListItem]
}

struct GoogleCalendarListItem: Decodable, Identifiable {
    let id: String
    let summary: String
    let backgroundColor: String?
    let foregroundColor: String?
    let primary: Bool?
    let selected: Bool?
    let hidden: Bool?
    let accessRole: String?
}

struct GoogleCalendarEventsResponse: Decodable {
    let items: [GoogleCalendarEvent]
    let nextPageToken: String?
    let nextSyncToken: String?
}

struct GoogleCalendarEvent: Decodable, Identifiable {
    let id: String
    let summary: String?
    let description: String?
    let location: String?
    let start: GoogleEventMoment?
    let end: GoogleEventMoment?
    let status: String?
    let htmlLink: String?
    let colorId: String?
    let updated: Date?
}

struct GoogleEventMoment: Decodable {
    let date: String?
    let dateTime: Date?
    let timeZone: String?

    var isAllDay: Bool {
        date != nil && dateTime == nil
    }

    var resolvedDate: Date? {
        if let dateTime { return dateTime }
        guard let date else { return nil }
        return Self.dateOnlyFormatter.date(from: date)
    }

    private static let dateOnlyFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()
}

extension GoogleCalendarEvent {
    func makeCalendarEvent(calendarId: String, calendarName: String, calendarColorHex: String?) -> CalendarEvent? {
        guard let startMoment = start,
              let startDate = startMoment.resolvedDate else {
            return nil
        }

        let isAllDay = startMoment.isAllDay
        let endDate = end?.resolvedDate ?? startDate.addingTimeInterval(60 * 60)
        let normalizedEndDate = endDate > startDate ? endDate : startDate.addingTimeInterval(isAllDay ? 24 * 60 * 60 : 60 * 60)
        let normalizedCalendarHex = calendarColorHex.map(GoogleCalendarColorPalette.normalizedHex)
        let resolvedColorKey = colorId.map(GoogleCalendarColorPalette.eventColorKey)
            ?? normalizedCalendarHex.map(GoogleCalendarColorPalette.calendarColorKey)
        let resolvedColorHex = colorId.flatMap(GoogleCalendarColorPalette.eventColorHex)
            ?? normalizedCalendarHex

        return CalendarEvent(
            googleEventId: id,
            calendarId: calendarId,
            calendarName: calendarName,
            title: summary?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty ?? "Untitled Event",
            eventDescription: description?.nilIfEmpty,
            location: location?.nilIfEmpty,
            startDate: startDate,
            endDate: normalizedEndDate,
            isAllDay: isAllDay,
            status: status ?? "confirmed",
            htmlLink: htmlLink,
            colorId: colorId,
            googleColorKey: resolvedColorKey,
            googleColorHex: resolvedColorHex,
            updatedAt: updated
        )
    }
}

private extension JSONDecoder {
    static var googleCalendar: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let string = try container.decode(String.self)
            if let date = DateParsers.iso8601WithFractional.date(from: string) {
                return date
            }
            if let date = DateParsers.iso8601.date(from: string) {
                return date
            }
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Invalid date: \(string)")
        }
        return decoder
    }
}

private enum DateParsers {
    static let iso8601WithFractional: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    static let iso8601: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter
    }()
}

private extension String {
    var nilIfEmpty: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
