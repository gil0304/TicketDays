import Foundation
import SwiftData

@Model
final class AppUser {
    @Attribute(.unique) var id: String
    var googleUserId: String
    var email: String
    var displayName: String
    var profileImageURL: String?
    var createdAt: Date
    var lastLoginAt: Date

    init(
        id: String = UUID().uuidString,
        googleUserId: String,
        email: String,
        displayName: String,
        profileImageURL: String? = nil,
        createdAt: Date = .now,
        lastLoginAt: Date = .now
    ) {
        self.id = id
        self.googleUserId = googleUserId
        self.email = email
        self.displayName = displayName
        self.profileImageURL = profileImageURL
        self.createdAt = createdAt
        self.lastLoginAt = lastLoginAt
    }
}
