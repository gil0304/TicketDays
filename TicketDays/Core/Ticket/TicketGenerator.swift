import Foundation

struct TicketGenerator {
    private let classifier = EventCategoryClassifier()
    private let selector = TicketDesignSelector()
    private let numberGenerator = TicketNumberGenerator()

    func makeTicket(from event: CalendarEvent, categoryOverride: EventCategory? = nil) -> Ticket {
        let classification = classifier.classify(
            title: event.title,
            description: event.eventDescription,
            location: event.location,
            calendarName: event.calendarName,
            startDate: event.startDate,
            endDate: event.endDate
        )
        let category = categoryOverride ?? classification.primaryCategory
        let designType = selector.designType(for: category)
        let seed = "\(event.googleEventId)-\(event.calendarId)"

        let ticket = Ticket(
            eventId: event.id,
            googleEventId: event.googleEventId,
            calendarId: event.calendarId,
            calendarName: event.calendarName,
            title: event.title,
            eventDescription: event.eventDescription,
            location: event.location,
            startDate: event.startDate,
            endDate: event.endDate,
            isAllDay: event.isAllDay,
            category: category,
            secondaryCategory: categoryOverride == nil ? classification.secondaryCategory : nil,
            designType: designType,
            ticketNumber: numberGenerator.ticketNumber(title: event.title, startDate: event.startDate, location: event.location),
            seatCode: numberGenerator.seatCode(seed: seed),
            gateCode: numberGenerator.gateCode(seed: seed),
            htmlLink: event.htmlLink,
            googleColorKey: event.googleColorKey,
            googleColorHex: event.googleColorHex,
            classificationConfidence: categoryOverride == nil ? classification.confidence : 1,
            matchedKeywords: categoryOverride == nil ? classification.matchedKeywords : ["Google Calendar color"]
        )
        ticket.updateStatus()
        return ticket
    }

    func update(_ ticket: Ticket, from event: CalendarEvent, categoryOverride: EventCategory? = nil, preservingManualCategory: Bool = false) {
        ticket.eventId = event.id
        ticket.title = event.title
        ticket.eventDescription = event.eventDescription
        ticket.location = event.location
        ticket.startDate = event.startDate
        ticket.endDate = event.endDate
        ticket.isAllDay = event.isAllDay
        ticket.calendarName = event.calendarName
        ticket.htmlLink = event.htmlLink
        ticket.googleColorKey = event.googleColorKey
        ticket.googleColorHex = event.googleColorHex

        if !preservingManualCategory {
            let classification = classifier.classify(
                title: event.title,
                description: event.eventDescription,
                location: event.location,
                calendarName: event.calendarName,
                startDate: event.startDate,
                endDate: event.endDate
            )
            let category = categoryOverride ?? classification.primaryCategory
            ticket.category = category
            ticket.secondaryCategory = categoryOverride == nil ? classification.secondaryCategory : nil
            ticket.designType = selector.designType(for: category)
            ticket.classificationConfidence = categoryOverride == nil ? classification.confidence : 1
            ticket.matchedKeywords = categoryOverride == nil ? classification.matchedKeywords : ["Google Calendar color"]
        }

        ticket.ticketNumber = numberGenerator.ticketNumber(title: event.title, startDate: event.startDate, location: event.location)
        ticket.updateStatus()
    }
}
