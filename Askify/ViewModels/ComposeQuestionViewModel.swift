//
//  ComposeQuestionViewModel.swift
//  Askify
//
//  Validates and submits a new question to Firestore.
//

import Foundation
import SwiftUI

@MainActor
final class ComposeQuestionViewModel: ObservableObject {
    // MARK: - Form Fields
    
    @Published var title = ""
    @Published var body = ""
    @Published var tagsText = ""  // comma-separated
    @Published var isSubmitting = false
    @Published var errorMessage: String?
    
    // MARK: - Validation
    
    var titleCount: Int { title.count }
    var bodyCount: Int { body.count }
    let maxTitleLength = 200
    let maxBodyLength = 5000
    let maxTags = 5
    
    var isFormValid: Bool {
        title.isNotBlank
        && body.isNotBlank
        && titleCount <= maxTitleLength
        && bodyCount <= maxBodyLength
    }
    
    var parsedTags: [String] {
        tagsText
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces).lowercased() }
            .filter { !$0.isEmpty }
            .prefix(maxTags)
            .map { String($0) }
    }
    
    // MARK: - Submit
    
    /// Posts the question to Firestore. Returns true on success.
    func submit(authorId: String, authorUsername: String) async -> Bool {
        guard isFormValid else { return false }
        errorMessage = nil
        isSubmitting = true
        defer { isSubmitting = false }
        
        let question = Question(
            authorId: authorId,
            authorUsername: authorUsername,
            title: title.trimmed,
            body: body.trimmed,
            createdAt: Date(),
            updatedAt: nil,
            upvoteCount: 0,
            downvoteCount: 0,
            commentCount: 0,
            tags: parsedTags
        )
        
        do {
            let _ = try await QuestionService.shared.createQuestion(question)
            // Clear form on success
            title = ""
            body = ""
            tagsText = ""
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}
