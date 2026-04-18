//
//  CommentService.swift
//  Askify
//
//  Firestore operations for comments, stored as a subcollection:
//  /questions/{questionId}/comments/{commentId}
//

import Foundation
import FirebaseFirestore

final class CommentService {
    static let shared = CommentService()
    private let db = Firestore.firestore()
    
    private init() {}
    
    private func commentsRef(questionId: String) -> CollectionReference {
        db.collection("questions").document(questionId).collection("comments")
    }

    private func userCommentsRef(userId: String) -> CollectionReference {
        db.collection("users").document(userId).collection("comments")
    }
    
    // MARK: - Fetch All Comments for a Question
    
    /// Loads every comment for a question in one query, then builds the tree client-side.
    /// For questions with very many comments, you'd paginate — but this is fine for most cases.
    func fetchComments(questionId: String) async throws -> [Comment] {
        let snapshot = try await commentsRef(questionId: questionId)
            .order(by: "createdAt", descending: false)
            .getDocuments()
        
        return snapshot.documents.compactMap { doc in
            try? doc.data(as: Comment.self)
        }
    }
    
    // MARK: - Fetch Comments by Author
    
    func fetchComments(byAuthor authorId: String) async throws -> [Comment] {
        // Read from per-user mirror to avoid collectionGroup index requirements.
        let snapshot = try await userCommentsRef(userId: authorId).getDocuments()
        let comments = snapshot.documents.compactMap { try? $0.data(as: Comment.self) }
        return comments.sorted { $0.createdAt > $1.createdAt }
    }
    
    // MARK: - Create Comment
    
    /// Adds a comment and increments the question's commentCount atomically.
    func addComment(_ comment: Comment) async throws {
        let questionRef = db.collection("questions").document(comment.questionId)
        let commentRef = commentsRef(questionId: comment.questionId).document()
        let mirrorRef = userCommentsRef(userId: comment.authorId).document(commentRef.documentID)

        let questionSnapshot = try await questionRef.getDocument()
        let questionAuthorId = questionSnapshot.data()?["authorId"] as? String
        let questionTitle = questionSnapshot.data()?["title"] as? String ?? "your question"

        var parentAuthorId: String?
        if let parentCommentId = comment.parentCommentId {
            let parentSnapshot = try await commentsRef(questionId: comment.questionId)
                .document(parentCommentId)
                .getDocument()
            parentAuthorId = parentSnapshot.data()?["authorId"] as? String
        }
        
        // Batch: write question comment + user mirror + increment question commentCount.
        let batch = db.batch()
        var payload = try Firestore.Encoder().encode(comment)
        payload["id"] = commentRef.documentID

        batch.setData(payload, forDocument: commentRef)
        batch.setData(payload, forDocument: mirrorRef)
        batch.updateData(["commentCount": FieldValue.increment(Int64(1))], forDocument: questionRef)
        try await batch.commit()

        do {
            if let parentCommentId = comment.parentCommentId, let parentAuthorId {
                try await NotificationService.shared.createNotification(
                    recipientId: parentAuthorId,
                    actorId: comment.authorId,
                    actorUsername: comment.authorUsername,
                    questionId: comment.questionId,
                    questionTitle: questionTitle,
                    commentId: commentRef.documentID,
                    parentCommentId: parentCommentId,
                    type: .replyOnComment
                )
            } else if let questionAuthorId {
                try await NotificationService.shared.createNotification(
                    recipientId: questionAuthorId,
                    actorId: comment.authorId,
                    actorUsername: comment.authorUsername,
                    questionId: comment.questionId,
                    questionTitle: questionTitle,
                    commentId: commentRef.documentID,
                    parentCommentId: nil,
                    type: .commentOnQuestion
                )
            }
        } catch {
            AppLogger.shared.error("Notification creation failed: \(error.localizedDescription)")
        }
    }
    
    // MARK: - Update Comment
    
    func updateComment(questionId: String, commentId: String, body: String) async throws {
        let questionCommentRef = commentsRef(questionId: questionId).document(commentId)
        let snap = try await questionCommentRef.getDocument()
        let authorId = snap.data()? ["authorId"] as? String

        let update: [String: Any] = [
            "body": body,
            "updatedAt": Date()
        ]

        try await questionCommentRef.updateData(update)

        if let authorId {
            try await userCommentsRef(userId: authorId).document(commentId).updateData(update)
        }
    }
    
    // MARK: - Delete Comment
    
    /// Deletes a comment and decrements the question's commentCount.
    func deleteComment(questionId: String, commentId: String) async throws {
        let questionRef = db.collection("questions").document(questionId)
        let commentRef = commentsRef(questionId: questionId).document(commentId)

        let snap = try await commentRef.getDocument()
        let authorId = snap.data()? ["authorId"] as? String
        
        let batch = db.batch()
        batch.deleteDocument(commentRef)
        if let authorId {
            batch.deleteDocument(userCommentsRef(userId: authorId).document(commentId))
        }
        batch.updateData(["commentCount": FieldValue.increment(Int64(-1))], forDocument: questionRef)
        try await batch.commit()
    }
}
