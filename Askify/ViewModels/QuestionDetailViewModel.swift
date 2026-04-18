//
//  QuestionDetailViewModel.swift
//  Askify
//
//  Manages the detail view for a single question: its comments tree,
//  vote states, and comment CRUD operations.
//

import Foundation
import SwiftUI

@MainActor
final class QuestionDetailViewModel: ObservableObject {
    // MARK: - Published State
    
    @Published var question: Question
    @Published var commentNodes: [CommentNode] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    /// Maps targetId → vote value for the current user.
    @Published var userVotes: [String: Int] = [:]
    
    private let userId: String
    
    init(question: Question, userId: String) {
        self.question = question
        self.userId = userId
    }
    
    // MARK: - Load Comments
    
    func loadComments() async {
        guard let questionId = question.id else { return }
        isLoading = true
        errorMessage = nil
        
        do {
            let comments = try await CommentService.shared.fetchComments(questionId: questionId)
            commentNodes = buildCommentTree(from: comments)
            
            // Fetch votes for the question + all comments
            var allIds = comments.compactMap(\.id)
            allIds.append(questionId)
            let votes = try await VoteService.shared.fetchVotes(userId: userId, targetIds: allIds)
            userVotes = votes
        } catch {
            errorMessage = error.localizedDescription
        }
        
        isLoading = false
    }
    
    // MARK: - Add Comment
    
    /// Adds a new comment (top-level answer or nested reply).
    func addComment(body: String, parentCommentId: String?, depth: Int, authorUsername: String) async -> Bool {
        guard let questionId = question.id else { return false }
        errorMessage = nil
        
        let comment = Comment(
            questionId: questionId,
            parentCommentId: parentCommentId,
            authorId: userId,
            authorUsername: authorUsername,
            body: body.trimmed,
            createdAt: Date(),
            upvoteCount: 0,
            downvoteCount: 0,
            depth: depth
        )
        
        do {
            try await CommentService.shared.addComment(comment)
            // Increment local count so UI updates immediately
            question.commentCount += 1
            await loadComments() // Reload to get the new comment with its server-assigned ID
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
    
    // MARK: - Edit Comment
    
    func editComment(commentId: String, newBody: String) async {
        guard let questionId = question.id else { return }
        errorMessage = nil
        
        do {
            try await CommentService.shared.updateComment(
                questionId: questionId,
                commentId: commentId,
                body: newBody.trimmed
            )
            await loadComments()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    // MARK: - Delete Comment
    
    func deleteComment(commentId: String) async {
        guard let questionId = question.id else { return }
        errorMessage = nil
        
        do {
            try await CommentService.shared.deleteComment(questionId: questionId, commentId: commentId)
            question.commentCount -= 1
            await loadComments()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    // MARK: - Vote on Question
    
    func voteOnQuestion(value: Int) async {
        guard let questionId = question.id else { return }
        let currentVote = userVotes[questionId] ?? 0
        let newValue = (currentVote == value) ? 0 : value
        
        // Optimistic update
        let oldVote = userVotes[questionId]
        userVotes[questionId] = newValue == 0 ? nil : newValue
        applyVoteDelta(oldValue: currentVote, newValue: newValue, isQuestion: true)
        
        do {
            try await VoteService.shared.vote(userId: userId, target: .question(id: questionId), value: newValue)
        } catch {
            userVotes[questionId] = oldVote
            applyVoteDelta(oldValue: newValue, newValue: currentVote, isQuestion: true)
            errorMessage = error.localizedDescription
        }
    }
    
    // MARK: - Vote on Comment
    
    func voteOnComment(commentId: String, value: Int) async {
        guard let questionId = question.id else { return }
        let currentVote = userVotes[commentId] ?? 0
        let newValue = (currentVote == value) ? 0 : value
        
        let oldVote = userVotes[commentId]
        userVotes[commentId] = newValue == 0 ? nil : newValue
        
        do {
            try await VoteService.shared.vote(
                userId: userId,
                target: .comment(id: commentId, questionId: questionId),
                value: newValue
            )
        } catch {
            userVotes[commentId] = oldVote
            errorMessage = error.localizedDescription
        }
    }
    
    // MARK: - Helpers
    
    private func applyVoteDelta(oldValue: Int, newValue: Int, isQuestion: Bool) {
        if isQuestion {
            if oldValue == 1  { question.upvoteCount -= 1 }
            if oldValue == -1 { question.downvoteCount -= 1 }
            if newValue == 1  { question.upvoteCount += 1 }
            if newValue == -1 { question.downvoteCount += 1 }
        }
    }
}
