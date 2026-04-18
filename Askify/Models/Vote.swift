//
//  Vote.swift
//  Askify
//
//  Represents a user's vote on a question or comment.
//  Stored at /votes/{userId}_{targetId} — the ID enforces one vote per user per target.
//

import Foundation
import FirebaseFirestore

struct Vote: Codable, Identifiable {
    @DocumentID var id: String?
    var userId: String
    var targetId: String
    /// "question" or "comment"
    var targetType: String
    /// 1 = upvote, -1 = downvote
    var value: Int
    var createdAt: Date
}

// MARK: - Vote Target
/// Identifies what we're voting on and where to find it in Firestore.
enum VoteTarget {
    case question(id: String)
    case comment(id: String, questionId: String)
    
    var targetId: String {
        switch self {
        case .question(let id):           return id
        case .comment(let id, _):         return id
        }
    }
    
    var targetTypeString: String {
        switch self {
        case .question: return "question"
        case .comment:  return "comment"
        }
    }
}
