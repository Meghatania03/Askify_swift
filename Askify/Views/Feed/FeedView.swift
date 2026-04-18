//
//  FeedView.swift
//  Askify
//
//  The Home tab: a paginated list of questions with sort options
//  and pull-to-refresh.
//

import SwiftUI

private enum FeedRoute: Hashable {
    case question(Question)
    case tag(String)
}

struct FeedView: View {
    @EnvironmentObject private var authVM: AuthViewModel
    @StateObject private var feedVM = FeedViewModel()
    @State private var searchText = ""
    @State private var navigationPath: [FeedRoute] = []

    private var filteredQuestions: [Question] {
        let query = searchText.trimmed.lowercased()
        guard !query.isEmpty else { return feedVM.questions }

        return feedVM.questions.filter { question in
            question.title.lowercased().contains(query)
            || question.body.lowercased().contains(query)
            || question.authorUsername.lowercased().contains(query)
            || question.tags.contains(where: { $0.lowercased().contains(query) })
        }
    }
    
    var body: some View {
        NavigationStack(path: $navigationPath) {
            VStack(spacing: 0) {
                // MARK: Sort Picker
                Picker("Sort", selection: $feedVM.sortOption) {
                    ForEach(FeedSortOption.allCases) { option in
                        Text(option.rawValue).tag(option)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                
                // MARK: Question List
                if feedVM.isLoading && feedVM.questions.isEmpty {
                    Spacer()
                    LoadingView(message: "Loading questions…")
                    Spacer()
                } else if filteredQuestions.isEmpty {
                    Spacer()
                    EmptyStateView(
                        icon: searchText.isEmpty ? "text.bubble" : "magnifyingglass",
                        title: searchText.isEmpty ? "No Questions Yet" : "No Search Results",
                        message: searchText.isEmpty
                            ? "Be the first to ask something!"
                            : "Try a different keyword, username, or tag."
                    )
                    Spacer()
                } else {
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            ForEach(filteredQuestions) { question in
                                QuestionRowView(
                                    question: question,
                                    userVote: feedVM.userVotes[question.id ?? ""] ?? 0,
                                    onVote: { value in
                                        guard let userId = authVM.appUser?.id,
                                              let qId = question.id else { return }
                                        Task {
                                            await feedVM.vote(on: qId, value: value, userId: userId)
                                        }
                                    },
                                    onQuestionTap: {
                                        navigationPath.append(.question(question))
                                    },
                                    onTagTap: { tag in
                                        navigationPath.append(.tag(tag))
                                    }
                                )
                                .onAppear {
                                    Task { await feedVM.loadMoreIfNeeded(currentQuestion: question) }
                                }
                            }
                            
                            if feedVM.isLoadingMore {
                                ProgressView()
                                    .padding()
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 4)
                        .padding(.bottom, 20)
                    }
                    .refreshable {
                        await feedVM.refresh()
                    }
                }
            }
            .navigationTitle("Askify")
            .navigationDestination(for: FeedRoute.self) { route in
                switch route {
                case .question(let question):
                    QuestionDetailView(question: question)
                case .tag(let tag):
                    TagQuestionsView(tag: tag)
                }
            }
            .searchable(text: $searchText, prompt: "Search questions, tags, or users")
            .onAppear {
                Task { await feedVM.refreshIfStale(maxAge: 4) }
            }
            .task {
                if feedVM.questions.isEmpty {
                    await feedVM.refresh()
                }
            }
            .alert("Error", isPresented: .constant(feedVM.errorMessage != nil)) {
                Button("OK") { feedVM.errorMessage = nil }
            } message: {
                Text(feedVM.errorMessage ?? "")
            }
        }
    }
}
