//
//  TagQuestionsView.swift
//  Askify
//
//  Shows all questions containing a selected tag.
//

import SwiftUI

struct TagQuestionsView: View {
    let tag: String

    @State private var questions: [Question] = []
    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        Group {
            if isLoading {
                LoadingView(message: "Loading #\(tag) posts…")
            } else if questions.isEmpty {
                EmptyStateView(
                    icon: "tag",
                    title: "No Posts",
                    message: "No questions found for #\(tag)."
                )
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(questions) { question in
                            NavigationLink {
                                QuestionDetailView(question: question)
                            } label: {
                                QuestionRowView(
                                    question: question,
                                    userVote: 0,
                                    onVote: { _ in }
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                }
            }
        }
        .navigationTitle("#\(tag)")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await loadQuestions()
        }
        .alert("Error", isPresented: .constant(errorMessage != nil)) {
            Button("OK") { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private func loadQuestions() async {
        isLoading = true
        errorMessage = nil

        do {
            questions = try await QuestionService.shared.fetchQuestions(withTag: tag)
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }
}
