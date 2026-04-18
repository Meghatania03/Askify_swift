//
//  FeedViewModel.swift
//  Askify
//
//  Manages the paginated home feed with sorting (New, Top, Hot, Top News).
//  Also batch-fetches the current user's votes for visible questions.
//

import Foundation
import SwiftUI
import FirebaseFirestore

enum FeedSortOption: String, CaseIterable, Identifiable {
    case new = "New"
    case top = "Top"
    case following = "Following"
    case topNews = "Top News"
    var id: String { rawValue }
}

@MainActor
final class FeedViewModel: ObservableObject {
    // MARK: - Published State
    
    @Published var questions: [Question] = []
    @Published var sortOption: FeedSortOption = .new {
        didSet {
            if oldValue != sortOption {
                Task { await refresh() }
            }
        }
    }
    @Published var isLoading = false
    @Published var isLoadingMore = false
    @Published var errorMessage: String?
    @Published var newsArticles: [NewsArticle] = []
    @Published var newsCategory: NewsCategory = .tech {
        didSet {
            if oldValue != newsCategory && sortOption == .topNews {
                Task { await refresh() }
            }
        }
    }
    
    /// Maps questionId → the current user's vote value (1 or -1). Missing = no vote.
    @Published var userVotes: [String: Int] = [:]
    
    // MARK: - Pagination
    
    private var lastDocument: DocumentSnapshot?
    private var hasMore = true
    private let pageSize = 20
    private var lastRefreshAt: Date?
    
    // MARK: - Load Questions
    
    /// Initial load or pull-to-refresh.
    func refresh() async {
        lastDocument = nil
        hasMore = true
        isLoading = true
        errorMessage = nil
        userVotes = [:]
        
        do {
            if sortOption == .topNews {
                newsArticles = try await NewsService.shared.fetchTopNews(category: newsCategory, limit: pageSize)
                questions = []
                hasMore = false
                lastDocument = nil
            } else if sortOption == .following {
                guard let userId = AuthService.shared.currentFirebaseUser?.uid else {
                    questions = []
                    newsArticles = []
                    hasMore = false
                    lastDocument = nil
                    isLoading = false
                    return
                }

                let fetched = try await QuestionService.shared.fetchQuestionsFromFollowing(userId: userId, limit: 100)
                questions = fetched
                newsArticles = []
                hasMore = false
                lastDocument = nil

                await fetchVotesForVisibleQuestions()
            } else {
                let (fetched, lastDoc) = try await fetchPage()
                questions = sortLocally(fetched)
                newsArticles = []
                lastDocument = lastDoc
                hasMore = fetched.count >= pageSize

                await fetchVotesForVisibleQuestions()
            }

            lastRefreshAt = Date()
        } catch {
            errorMessage = error.localizedDescription
        }
        
        isLoading = false
    }

    func refreshIfStale(maxAge: TimeInterval = 4) async {
        guard let lastRefreshAt else {
            await refresh()
            return
        }

        if Date().timeIntervalSince(lastRefreshAt) > maxAge {
            await refresh()
        }
    }
    
    /// Load next page when the user scrolls near the bottom.
    func loadMoreIfNeeded(currentQuestion: Question) async {
        guard sortOption == .new || sortOption == .top else { return }

        // Trigger when we're at the last 3 items
        guard let index = questions.firstIndex(where: { $0.id == currentQuestion.id }),
              index >= questions.count - 3,
              hasMore,
              !isLoadingMore else { return }
        
        isLoadingMore = true
        
        do {
            let (fetched, lastDoc) = try await fetchPage()
            questions.append(contentsOf: sortLocally(fetched))
            lastDocument = lastDoc
            hasMore = fetched.count >= pageSize
            
            await fetchVotesForVisibleQuestions()
        } catch {
            errorMessage = error.localizedDescription
        }
        
        isLoadingMore = false
    }
    
    // MARK: - Voting
    
    func vote(on questionId: String, value: Int, userId: String) async {
        let currentVote = userVotes[questionId] ?? 0
        // If tapping the same arrow, remove the vote (toggle behavior).
        let newValue = (currentVote == value) ? 0 : value
        
        // Optimistic UI update
        let oldVote = userVotes[questionId]
        userVotes[questionId] = newValue == 0 ? nil : newValue
        updateLocalCounts(questionId: questionId, oldValue: currentVote, newValue: newValue)
        
        do {
            try await VoteService.shared.vote(
                userId: userId,
                target: .question(id: questionId),
                value: newValue
            )
        } catch {
            // Revert on failure
            userVotes[questionId] = oldVote
            updateLocalCounts(questionId: questionId, oldValue: newValue, newValue: currentVote)
            errorMessage = error.localizedDescription
        }
    }
    
    // MARK: - Private Helpers
    
    private func fetchPage() async throws -> ([Question], DocumentSnapshot?) {
        switch sortOption {
        case .new:
            return try await QuestionService.shared.fetchQuestions(limit: pageSize, after: lastDocument)
        case .top:
            return try await QuestionService.shared.fetchTopQuestions(limit: pageSize, after: lastDocument)
        case .following:
            return ([], nil)
        case .topNews:
            return ([], nil)
        }
    }
    
    private func sortLocally(_ items: [Question]) -> [Question] {
        switch sortOption {
        case .new: return items // already sorted by createdAt desc
        case .top: return items // already sorted by upvoteCount desc
        case .following: return items
        case .topNews: return []
        }
    }
    
    private func fetchVotesForVisibleQuestions() async {
        // We need the current user's ID to fetch their votes.
        guard let userId = AuthService.shared.currentFirebaseUser?.uid else { return }
        let ids = questions.compactMap(\.id)
        
        do {
            let votes = try await VoteService.shared.fetchVotes(userId: userId, targetIds: ids)
            // Merge new votes into existing dictionary
            for (key, value) in votes {
                userVotes[key] = value
            }
        } catch {
            AppLogger.shared.error("Failed to fetch votes: \(error.localizedDescription)")
        }
    }
    
    /// Adjusts local question counts for optimistic UI updates.
    private func updateLocalCounts(questionId: String, oldValue: Int, newValue: Int) {
        guard let idx = questions.firstIndex(where: { $0.id == questionId }) else { return }
        if oldValue == 1  { questions[idx].upvoteCount -= 1 }
        if oldValue == -1 { questions[idx].downvoteCount -= 1 }
        if newValue == 1  { questions[idx].upvoteCount += 1 }
        if newValue == -1 { questions[idx].downvoteCount += 1 }
    }
}
