//
//  NotificationService.swift
//  Askify
//
//  Firestore operations for user notifications.
//

import Foundation
import FirebaseFirestore

final class NotificationService {
    static let shared = NotificationService()
    private let db = Firestore.firestore()

    private init() {}

    private func notificationsRef(userId: String) -> CollectionReference {
        db.collection("users").document(userId).collection("notifications")
    }

    func fetchNotifications(for userId: String, limit: Int = 100) async throws -> [AppNotification] {
        let snapshot = try await notificationsRef(userId: userId)
            .order(by: "createdAt", descending: true)
            .limit(to: limit)
            .getDocuments()

        return snapshot.documents.compactMap { try? $0.data(as: AppNotification.self) }
    }

    func createNotification(
        recipientId: String,
        actorId: String,
        actorUsername: String,
        questionId: String,
        questionTitle: String,
        commentId: String,
        parentCommentId: String?,
        type: AppNotificationType
    ) async throws {
        guard recipientId != actorId else { return }

        let notification = AppNotification(
            recipientId: recipientId,
            actorId: actorId,
            actorUsername: actorUsername,
            questionId: questionId,
            questionTitle: questionTitle,
            commentId: commentId,
            parentCommentId: parentCommentId,
            type: type,
            isRead: false,
            createdAt: Date()
        )

        _ = try notificationsRef(userId: recipientId).addDocument(from: notification)
    }

    func createFollowNotification(
        recipientId: String,
        actorId: String,
        actorUsername: String
    ) async throws {
        guard recipientId != actorId else { return }

        let notification = AppNotification(
            recipientId: recipientId,
            actorId: actorId,
            actorUsername: actorUsername,
            questionId: nil,
            questionTitle: nil,
            commentId: nil,
            parentCommentId: nil,
            type: .newFollower,
            isRead: false,
            createdAt: Date()
        )

        _ = try notificationsRef(userId: recipientId).addDocument(from: notification)
    }

    func markAsRead(userId: String, notificationId: String) async throws {
        try await notificationsRef(userId: userId).document(notificationId).updateData([
            "isRead": true
        ])
    }

    func markAllAsRead(userId: String) async throws {
        let snapshot = try await notificationsRef(userId: userId)
            .whereField("isRead", isEqualTo: false)
            .getDocuments()

        guard !snapshot.documents.isEmpty else { return }

        let batch = db.batch()
        for document in snapshot.documents {
            batch.updateData(["isRead": true], forDocument: document.reference)
        }
        try await batch.commit()
    }

    func fetchUnreadCount(for userId: String) async throws -> Int {
        let snapshot = try await notificationsRef(userId: userId)
            .whereField("isRead", isEqualTo: false)
            .getDocuments()
        return snapshot.documents.count
    }

    func listenForUnreadCount(
        userId: String,
        onChange: @escaping (Int) -> Void
    ) -> ListenerRegistration {
        notificationsRef(userId: userId)
            .whereField("isRead", isEqualTo: false)
            .addSnapshotListener { snapshot, _ in
                onChange(snapshot?.documents.count ?? 0)
            }
    }
}
