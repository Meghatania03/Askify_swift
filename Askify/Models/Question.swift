//
//  Question.swift
//  Askify
//
//  Represents a question posted by a user. Stored at /questions/{questionId}.
//  authorUsername is denormalized so the feed never needs a second fetch per row.
//

import Foundation
import FirebaseFirestore

struct Question: Codable, Identifiable {
    @DocumentID var id: String?
    var authorId: String
    var authorUsername: String
    var title: String
    var body: String
    var createdAt: Date
    var updatedAt: Date?
    var upvoteCount: Int
    var downvoteCount: Int
    var commentCount: Int
    var tags: [String]
    
    /// Net score = upvotes − downvotes.
    var score: Int {
        upvoteCount - downvoteCount
    }
    
    /// "Hot" ranking: score divided by hours-since-creation ^ 1.5.
    /// Higher means hotter. Computed client-side for simplicity.
    var hotScore: Double {
        let hoursSinceCreation = max(1.0, Date().timeIntervalSince(createdAt) / 3600.0)
        return Double(score) / pow(hoursSinceCreation, 1.5)
    }
}
