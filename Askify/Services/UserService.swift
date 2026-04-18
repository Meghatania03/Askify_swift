//
//  UserService.swift
//  Askify
//
//  Firestore operations for the /users collection.
//  Handles creating, fetching, and deleting AppUser documents.
//

import Foundation
import FirebaseFirestore

final class UserService {
    static let shared = UserService()
    private let db = Firestore.firestore()
    private var usersRef: CollectionReference { db.collection("users") }
    
    private init() {}
    
    /// Create a new user document. The document ID is the Firebase Auth UID.
    func createUser(_ user: AppUser) async throws {
        guard let uid = user.id else { return }
        try usersRef.document(uid).setData(from: user)
    }
    
    /// Fetch a single user by their UID.
    func fetchUser(id: String) async throws -> AppUser? {
        let snapshot = try await usersRef.document(id).getDocument()
        return try? snapshot.data(as: AppUser.self)
    }
    
    /// Check whether a username is already taken.
    /// Returns true if the username is available, false if taken.
    func isUsernameAvailable(_ username: String) async throws -> Bool {
        let snapshot = try await usersRef
            .whereField("username", isEqualTo: username.lowercased())
            .limit(to: 1)
            .getDocuments()
        return snapshot.documents.isEmpty
    }
    
    /// Delete the user document and their related data.
    /// NOTE: At scale, a Cloud Function should handle cascading deletes.
    func deleteUser(id: String) async throws {
        try await usersRef.document(id).delete()
    }
    
    /// Update user's karma by a delta amount (used after vote changes).
    func updateKarma(userId: String, delta: Int) async throws {
        try await usersRef.document(userId).updateData([
            "karma": FieldValue.increment(Int64(delta))
        ])
    }

    /// Updates profile fields and keeps denormalized usernames in sync.
    func updateProfile(userId: String, username: String, bio: String?) async throws {
        let normalizedUsername = username.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let normalizedBio = bio?.trimmingCharacters(in: .whitespacesAndNewlines)

        let updates: [String: Any] = [
            "username": normalizedUsername,
            "bio": (normalizedBio?.isEmpty == false) ? normalizedBio! : NSNull()
        ]

        try await usersRef.document(userId).updateData(updates)
        try await propagateUsernameChange(userId: userId, username: normalizedUsername)
    }

    private func propagateUsernameChange(userId: String, username: String) async throws {
        let questionsSnapshot = try await db.collection("questions")
            .whereField("authorId", isEqualTo: userId)
            .getDocuments()

        for questionDocument in questionsSnapshot.documents {
            try await questionDocument.reference.updateData(["authorUsername": username])
        }

        let userCommentsSnapshot = try await db.collection("users")
            .document(userId)
            .collection("comments")
            .getDocuments()

        for commentDocument in userCommentsSnapshot.documents {
            let data = commentDocument.data()
            guard let questionId = data["questionId"] as? String else { continue }

            try await commentDocument.reference.updateData(["authorUsername": username])
            try await db.collection("questions")
                .document(questionId)
                .collection("comments")
                .document(commentDocument.documentID)
                .updateData(["authorUsername": username])
        }
    }
}
