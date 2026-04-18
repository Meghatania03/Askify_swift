//
//  AppNotification.swift
//  Askify
//
//  In-app notification shown to users for comment and reply activity.
//  Stored under /users/{userId}/notifications/{notificationId}.
//

import Foundation
import FirebaseFirestore

enum AppNotificationType: String, Codable {
    case commentOnQuestion
    case replyOnComment
    case newFollower
}

struct AppNotification: Codable, Identifiable {
    @DocumentID var id: String?
    var recipientId: String
    var actorId: String
    var actorUsername: String
    var questionId: String?
    var questionTitle: String?
    var commentId: String?
    var parentCommentId: String?
    var type: AppNotificationType
    var isRead: Bool
    var createdAt: Date

    var title: String {
        switch type {
        case .commentOnQuestion:
            return "New answer on your question"
        case .replyOnComment:
            return "New reply to your comment"
        case .newFollower:
            return "New follower"
        }
    }

    var message: String {
        switch type {
        case .commentOnQuestion:
            return "@\(actorUsername) commented on \"\((questionTitle ?? "your post").truncated(to: 48))\""
        case .replyOnComment:
            return "@\(actorUsername) replied to your comment in \"\((questionTitle ?? "your post").truncated(to: 40))\""
        case .newFollower:
            return "@\(actorUsername) started following you"
        }
    }
}
