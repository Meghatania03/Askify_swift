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
    private func followersRef(userId: String) -> CollectionReference {
        db.collection("users").document(userId).collection("followers")
    }
    private func followingRef(userId: String) -> CollectionReference {
        db.collection("users").document(userId).collection("following")
    }
    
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

    // MARK: - Follow

    func isFollowing(currentUserId: String, targetUserId: String) async throws -> Bool {
        guard !currentUserId.isEmpty, !targetUserId.isEmpty, currentUserId != targetUserId else {
            return false
        }

        let snapshot = try await followingRef(userId: currentUserId)
            .document(targetUserId)
            .getDocument()
        return snapshot.exists
    }

    func follow(currentUser: AppUser, targetUser: AppUser) async throws {
        guard let currentUserId = currentUser.id,
              let targetUserId = targetUser.id,
              currentUserId != targetUserId else {
            return
        }

        let currentFollowingDoc = followingRef(userId: currentUserId).document(targetUserId)
        let targetFollowerDoc = followersRef(userId: targetUserId).document(currentUserId)
        let currentUserDoc = usersRef.document(currentUserId)
        let targetUserDoc = usersRef.document(targetUserId)

        let followingPayload: [String: Any] = [
            "userId": targetUserId,
            "username": targetUser.username,
            "createdAt": Date()
        ]
        let followerPayload: [String: Any] = [
            "userId": currentUserId,
            "username": currentUser.username,
            "createdAt": Date()
        ]

        let existing = try await currentFollowingDoc.getDocument()
        guard !existing.exists else { return }

        let batch = db.batch()
        batch.setData(followingPayload, forDocument: currentFollowingDoc)
        batch.setData(followerPayload, forDocument: targetFollowerDoc)
        batch.updateData(["followingCount": FieldValue.increment(Int64(1))], forDocument: currentUserDoc)
        batch.updateData(["followerCount": FieldValue.increment(Int64(1))], forDocument: targetUserDoc)
        try await batch.commit()

        do {
            try await NotificationService.shared.createFollowNotification(
                recipientId: targetUserId,
                actorId: currentUserId,
                actorUsername: currentUser.username
            )
        } catch {
            AppLogger.shared.error("Follow notification creation failed: \(error.localizedDescription)")
        }
    }

    func unfollow(currentUserId: String, targetUserId: String) async throws {
        guard !currentUserId.isEmpty,
              !targetUserId.isEmpty,
              currentUserId != targetUserId else {
            return
        }

        let currentFollowingDoc = followingRef(userId: currentUserId).document(targetUserId)
        let targetFollowerDoc = followersRef(userId: targetUserId).document(currentUserId)
        let currentUserDoc = usersRef.document(currentUserId)
        let targetUserDoc = usersRef.document(targetUserId)

        let existing = try await currentFollowingDoc.getDocument()
        guard existing.exists else { return }

        let batch = db.batch()
        batch.deleteDocument(currentFollowingDoc)
        batch.deleteDocument(targetFollowerDoc)
        batch.updateData(["followingCount": FieldValue.increment(Int64(-1))], forDocument: currentUserDoc)
        batch.updateData(["followerCount": FieldValue.increment(Int64(-1))], forDocument: targetUserDoc)
        try await batch.commit()
    }

    func removeFollower(currentUserId: String, followerId: String) async throws {
        guard !currentUserId.isEmpty,
              !followerId.isEmpty,
              currentUserId != followerId else {
            return
        }

        let myFollowerDoc = followersRef(userId: currentUserId).document(followerId)
        let theirFollowingDoc = followingRef(userId: followerId).document(currentUserId)
        let currentUserDoc = usersRef.document(currentUserId)
        let followerUserDoc = usersRef.document(followerId)

        let existing = try await myFollowerDoc.getDocument()
        guard existing.exists else { return }

        let batch = db.batch()
        batch.deleteDocument(myFollowerDoc)
        batch.deleteDocument(theirFollowingDoc)
        batch.updateData(["followerCount": FieldValue.increment(Int64(-1))], forDocument: currentUserDoc)
        batch.updateData(["followingCount": FieldValue.increment(Int64(-1))], forDocument: followerUserDoc)
        try await batch.commit()
    }

    func fetchFollowers(userId: String) async throws -> [UserRelationship] {
        let snapshot = try await followersRef(userId: userId)
            .order(by: "createdAt", descending: true)
            .getDocuments()
        return snapshot.documents.compactMap { try? $0.data(as: UserRelationship.self) }
    }

    func fetchFollowing(userId: String) async throws -> [UserRelationship] {
        let snapshot = try await followingRef(userId: userId)
            .order(by: "createdAt", descending: true)
            .getDocuments()
        return snapshot.documents.compactMap { try? $0.data(as: UserRelationship.self) }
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

        let followersSnapshot = try await followersRef(userId: userId).getDocuments()
        for followerDocument in followersSnapshot.documents {
            let followerId = followerDocument.documentID
            try await followingRef(userId: followerId)
                .document(userId)
                .updateData(["username": username])
        }

        let followingSnapshot = try await followingRef(userId: userId).getDocuments()
        for followingDocument in followingSnapshot.documents {
            let followingUserId = followingDocument.documentID
            try await followersRef(userId: followingUserId)
                .document(userId)
                .updateData(["username": username])
        }
    }
}
