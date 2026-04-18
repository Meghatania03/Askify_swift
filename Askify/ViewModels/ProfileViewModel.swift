//
//  ProfileViewModel.swift
//  Askify
//
//  Loads the current user's questions and comments for the profile screen.
//

import Foundation

@MainActor
final class ProfileViewModel: ObservableObject {
    @Published var myQuestions: [Question] = []
    @Published var myComments: [Comment] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    func loadData(userId: String) async {
        guard !userId.isEmpty else {
            myQuestions = []
            myComments = []
            return
        }

        isLoading = true
        errorMessage = nil

        do {
            myQuestions = try await QuestionService.shared.fetchQuestions(byAuthor: userId)
        } catch {
            myQuestions = []
            errorMessage = "Failed to load your questions: \(error.localizedDescription)"
        }

        do {
            myComments = try await CommentService.shared.fetchComments(byAuthor: userId)
        } catch {
            myComments = []
            let msg = "Failed to load your comments: \(error.localizedDescription)"
            if let existing = errorMessage {
                errorMessage = existing + "\n" + msg
            } else {
                errorMessage = msg
            }
        }
        
        isLoading = false
    }
}
