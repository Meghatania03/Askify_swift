//
//  ProfileViewModel.swift
//  Askify
//
//  Loads the current user's questions and comments for the profile screen.
//

import Foundation

@MainActor
final class ProfileViewModel: ObservableObject {
    @Published var viewedUser: AppUser?
    @Published var myQuestions: [Question] = []
    @Published var myComments: [Comment] = []
    @Published var followers: [UserRelationship] = []
    @Published var following: [UserRelationship] = []
    @Published var isFollowingUser = false
    @Published var isLoading = false
    @Published var isUpdatingFollow = false
    @Published var errorMessage: String?
    
    func loadData(viewedUserId: String, currentUserId: String) async {
        guard !viewedUserId.isEmpty else {
            viewedUser = nil
            myQuestions = []
            myComments = []
            followers = []
            following = []
            isFollowingUser = false
            return
        }

        isLoading = true
        errorMessage = nil

        do {
            viewedUser = try await UserService.shared.fetchUser(id: viewedUserId)
        } catch {
            viewedUser = nil
            errorMessage = "Failed to load profile: \(error.localizedDescription)"
        }

        do {
            myQuestions = try await QuestionService.shared.fetchQuestions(byAuthor: viewedUserId)
        } catch {
            myQuestions = []
            errorMessage = "Failed to load questions: \(error.localizedDescription)"
        }

        do {
            myComments = try await CommentService.shared.fetchComments(byAuthor: viewedUserId)
        } catch {
            myComments = []
            let msg = "Failed to load comments: \(error.localizedDescription)"
            if let existing = errorMessage {
                errorMessage = existing + "\n" + msg
            } else {
                errorMessage = msg
            }
        }

        do {
            followers = try await UserService.shared.fetchFollowers(userId: viewedUserId)
        } catch {
            followers = []
            let msg = "Failed to load followers: \(error.localizedDescription)"
            if let existing = errorMessage {
                errorMessage = existing + "\n" + msg
            } else {
                errorMessage = msg
            }
        }

        do {
            following = try await UserService.shared.fetchFollowing(userId: viewedUserId)
        } catch {
            following = []
            let msg = "Failed to load following: \(error.localizedDescription)"
            if let existing = errorMessage {
                errorMessage = existing + "\n" + msg
            } else {
                errorMessage = msg
            }
        }

        if !currentUserId.isEmpty && currentUserId != viewedUserId {
            do {
                isFollowingUser = try await UserService.shared.isFollowing(
                    currentUserId: currentUserId,
                    targetUserId: viewedUserId
                )
            } catch {
                isFollowingUser = false
            }
        } else {
            isFollowingUser = false
        }

        isLoading = false
    }

    func toggleFollow(currentUser: AppUser, targetUser: AppUser) async {
        guard currentUser.id != targetUser.id else { return }

        isUpdatingFollow = true
        defer { isUpdatingFollow = false }

        do {
            if isFollowingUser {
                try await UserService.shared.unfollow(
                    currentUserId: currentUser.id ?? "",
                    targetUserId: targetUser.id ?? ""
                )
                isFollowingUser = false
            } else {
                try await UserService.shared.follow(currentUser: currentUser, targetUser: targetUser)
                isFollowingUser = true
            }
        } catch {
            errorMessage = "Failed to update follow state: \(error.localizedDescription)"
        }
    }

    func removeFollower(currentUserId: String, followerId: String) async {
        guard !currentUserId.isEmpty, !followerId.isEmpty else { return }

        do {
            try await UserService.shared.removeFollower(currentUserId: currentUserId, followerId: followerId)
            followers.removeAll { $0.userId == followerId }
            if let viewedUserId = viewedUser?.id, viewedUserId == currentUserId {
                viewedUser?.followerCount = max(0, (viewedUser?.followerCount ?? 1) - 1)
            }
        } catch {
            errorMessage = "Failed to remove follower: \(error.localizedDescription)"
        }
    }

    func unfollowFromFollowing(currentUserId: String, followingUserId: String) async {
        guard !currentUserId.isEmpty, !followingUserId.isEmpty else { return }

        do {
            try await UserService.shared.unfollow(currentUserId: currentUserId, targetUserId: followingUserId)
            following.removeAll { $0.userId == followingUserId }
            if let viewedUserId = viewedUser?.id, viewedUserId == currentUserId {
                viewedUser?.followingCount = max(0, (viewedUser?.followingCount ?? 1) - 1)
            }
        } catch {
            errorMessage = "Failed to unfollow user: \(error.localizedDescription)"
        }
    }
}
