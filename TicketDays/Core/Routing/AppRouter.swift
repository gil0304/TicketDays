import Foundation
import Combine
import SwiftUI

enum AppRoute: Hashable {
    case ticket(String)
    case cut(String)
    case book
    case calendarSettings
    case designSettings
}

@MainActor
final class AppRouter: ObservableObject {
    @Published var path = NavigationPath()

    func openTicket(id: String) {
        path.append(AppRoute.ticket(id))
    }

    func openCut(id: String) {
        path.append(AppRoute.cut(id))
    }

    func openBook() {
        path.append(AppRoute.book)
    }
}
