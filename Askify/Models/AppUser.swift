//
//  AppUser.swift
//  Askify
//
//  Represents a registered user. Stored at /users/{userId} in Firestore.
//  The document ID matches the Firebase Auth UID.
//

import Foundation
import FirebaseFirestore

struct AppUser: Codable, Identifiable {
    /// Firestore document ID (same as Firebase Auth UID).
    @DocumentID var id: String?
    var email: String
    var username: String
    var bio: String?
    var createdAt: Date
    var karma: Int
    
    /// Convenience: creates a new user with default values.
    static func new(id: String, email: String, username: String) -> AppUser {
        AppUser(
            id: id,
            email: email,
            username: username,
            bio: nil,
            createdAt: Date(),
            karma: 0
        )
    }
}
