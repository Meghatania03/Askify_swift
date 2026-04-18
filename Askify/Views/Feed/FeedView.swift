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
    case profile(String)
}

struct FeedView: View {
    @EnvironmentObject private var authVM: AuthViewModel
    @StateObject private var feedVM = FeedViewModel()
    @State private var navigationPath = NavigationPath()
    @State private var searchText = ""
    @State private var topNewsScrollResetToken = UUID()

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
                
                if feedVM.sortOption == .topNews {
                    Picker("News Category", selection: $feedVM.newsCategory) {
                        ForEach(NewsCategory.allCases) { category in
                            Text(category.rawValue).tag(category)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)

                    topNewsContent
                } else {
                    questionFeedContent
                }
            }
            .navigationTitle("Askify")
            .navigationDestination(for: FeedRoute.self) { route in
                switch route {
                case .question(let question):
                    QuestionDetailView(question: question)
                case .tag(let tag):
                    TagQuestionsView(tag: tag)
                case .profile(let userId):
                    ProfileView(userId: userId)
                }
            }
            .searchable(text: $searchText, prompt: "Search questions, tags, or users")
            .task {
                if feedVM.questions.isEmpty && feedVM.newsArticles.isEmpty {
                    await feedVM.refresh()
                }
            }
            .onAppear {
                Task { await feedVM.refreshIfStale(maxAge: 4) }
            }
            .onChange(of: feedVM.newsCategory) { _ in
                topNewsScrollResetToken = UUID()
            }
            .alert("Error", isPresented: .constant(feedVM.errorMessage != nil)) {
                Button("OK") { feedVM.errorMessage = nil }
            } message: {
                Text(feedVM.errorMessage ?? "")
            }
        }
    }

    private var questionFeedContent: some View {
        Group {
            if feedVM.isLoading && feedVM.questions.isEmpty {
                Spacer()
                LoadingView(message: "Loading questions…")
                Spacer()
            } else if filteredQuestions.isEmpty {
                Spacer()
                EmptyStateView(
                    icon: searchText.isEmpty ? "text.bubble" : "magnifyingglass",
                    title: searchText.isEmpty
                        ? (feedVM.sortOption == .following ? "No Followed Posts Yet" : "No Questions Yet")
                        : "No Search Results",
                    message: searchText.isEmpty
                        ? (feedVM.sortOption == .following
                            ? "Follow people to see their latest posts here."
                            : "Be the first to ask something!")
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
                                    navigationPath.append(FeedRoute.question(question))
                                },
                                onAuthorTap: { authorId in
                                    navigationPath.append(FeedRoute.profile(authorId))
                                },
                                onTagTap: { tag in
                                    navigationPath.append(FeedRoute.tag(tag))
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
    }

    private var topNewsContent: some View {
        Group {
            if feedVM.isLoading && feedVM.newsArticles.isEmpty {
                Spacer()
                LoadingView(message: "Loading top news…")
                Spacer()
            } else if feedVM.newsArticles.isEmpty {
                Spacer()
                EmptyStateView(
                    icon: "newspaper",
                    title: "No News Right Now",
                    message: "Pull to refresh and try again."
                )
                Spacer()
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(feedVM.newsArticles) { article in
                            NewsRowView(article: article)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 4)
                    .padding(.bottom, 20)
                }
                .id(topNewsScrollResetToken)
                .refreshable {
                    await feedVM.refresh()
                }
            }
        }
    }
}
