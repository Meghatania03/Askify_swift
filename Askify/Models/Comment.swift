//
//  Comment.swift
//  Askify
//
//  Represents a comment (answer or reply) on a question.
//  Stored at /questions/{questionId}/comments/{commentId}.
//  parentCommentId == nil means it's a top-level answer.
//

import Foundation
import FirebaseFirestore

struct Comment: Codable, Identifiable {
    @DocumentID var id: String?
    var questionId: String
    var parentCommentId: String?
    var authorId: String
    var authorUsername: String
    var body: String
    var createdAt: Date
    var updatedAt: Date?
    var upvoteCount: Int
    var downvoteCount: Int
    /// 0 for top-level answers, +1 for each nesting level.
    var depth: Int
    
    var score: Int {
        upvoteCount - downvoteCount
    }
}

// MARK: - Comment Tree Node
/// Wraps a Comment with its nested children, used to render the comment tree.
struct CommentNode: Identifiable {
    let comment: Comment
    var children: [CommentNode]
    
    var id: String { comment.id ?? UUID().uuidString }
}

// MARK: - Build Tree from Flat List
/// Takes a flat array of comments and organizes them into a tree by parentCommentId.
/// Top-level comments (parentCommentId == nil) become roots.
func buildCommentTree(from comments: [Comment]) -> [CommentNode] {
    // Group comments by their parent ID so we can quickly find children.
    var childrenOf: [String: [Comment]] = [:]
    var topLevel: [Comment] = []
    
    for comment in comments {
        if let parentId = comment.parentCommentId {
            childrenOf[parentId, default: []].append(comment)
        } else {
            topLevel.append(comment)
        }
    }
    
    // Recursively build nodes. Each node's children are sorted by createdAt ascending.
    func makeNode(from comment: Comment) -> CommentNode {
        let kids = (childrenOf[comment.id ?? ""] ?? [])
            .sorted { $0.createdAt < $1.createdAt }
            .map { makeNode(from: $0) }
        return CommentNode(comment: comment, children: kids)
    }
    
    return topLevel
        .sorted { $0.createdAt < $1.createdAt }
        .map { makeNode(from: $0) }
}
