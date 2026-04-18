//
//  NotificationsView.swift
//  Askify
//
//  Dedicated screen where users can review all notifications.
//

import SwiftUI

private struct NotificationRoute: Hashable {
    let questionId: String
    let commentId: String
    let notificationId: String
}

struct NotificationsView: View {
    @EnvironmentObject private var authVM: AuthViewModel
    @StateObject private var vm = NotificationsViewModel()
    @State private var navigationPath = NavigationPath()
    var onUnreadCountChange: ((Int) -> Void)? = nil

    var body: some View {
        NavigationStack(path: $navigationPath) {
            Group {
                if vm.isLoading && vm.notifications.isEmpty {
                    LoadingView(message: "Loading notifications…")
                } else if vm.notifications.isEmpty {
                    EmptyStateView(
                        icon: "bell",
                        title: "No Notifications",
                        message: "New activity on your questions and replies will show up here."
                    )
                } else {
                    List(vm.notifications) { notification in
                        Button {
                            Task {
                                await open(notification: notification)
                            }
                        } label: {
                            NotificationRow(notification: notification)
                        }
                        .buttonStyle(.plain)
                            .contentShape(Rectangle())
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Notifications")
            .navigationDestination(for: NotificationRoute.self) { route in
                NotificationTargetView(route: route)
            }
            .toolbar {
                if let userId = authVM.appUser?.id, !vm.notifications.isEmpty {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Mark All Read") {
                            Task {
                                await vm.markAllAsRead(userId: userId)
                                onUnreadCountChange?(vm.unreadCount)
                            }
                        }
                    }
                }
            }
            .task(id: authVM.appUser?.id) {
                await vm.load(userId: authVM.appUser?.id ?? "")
                onUnreadCountChange?(vm.unreadCount)
            }
            .refreshable {
                await vm.load(userId: authVM.appUser?.id ?? "")
                onUnreadCountChange?(vm.unreadCount)
            }
            .alert("Notifications Error", isPresented: .constant(vm.errorMessage != nil)) {
                Button("OK") { vm.errorMessage = nil }
            } message: {
                Text(vm.errorMessage ?? "")
            }
        }
    }

    private func open(notification: AppNotification) async {
        guard let userId = authVM.appUser?.id,
              let notificationId = notification.id else { return }

        if !notification.isRead {
            await vm.markAsRead(userId: userId, notificationId: notificationId)
            onUnreadCountChange?(vm.unreadCount)
        }

        guard let questionId = notification.questionId,
              let commentId = notification.commentId else {
            return
        }

        let route = NotificationRoute(
            questionId: questionId,
            commentId: commentId,
            notificationId: notificationId
        )
        navigationPath.append(route)
    }
}

private struct NotificationTargetView: View {
    let route: NotificationRoute
    @State private var question: Question?
    @State private var isLoading = true
    @State private var errorMessage: String?

    var body: some View {
        Group {
            if isLoading {
                LoadingView(message: "Opening discussion…")
            } else if let question {
                QuestionDetailView(question: question, focusCommentId: route.commentId)
            } else {
                EmptyStateView(
                    icon: "exclamationmark.bubble",
                    title: "Post Not Found",
                    message: errorMessage ?? "This post may have been deleted."
                )
            }
        }
        .task {
            await loadQuestion()
        }
    }

    private func loadQuestion() async {
        isLoading = true
        do {
            question = try await QuestionService.shared.fetchQuestion(id: route.questionId)
        } catch {
            errorMessage = error.localizedDescription
            question = nil
        }
        isLoading = false
    }
}

private struct NotificationRow: View {
    let notification: AppNotification

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: iconName)
                .foregroundStyle(notification.isRead ? Color.secondary : Color.accentEnd)
                .font(.system(size: 18, weight: .semibold))
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(notification.title)
                        .font(.subheadline.weight(.semibold))
                    if !notification.isRead {
                        Circle()
                            .fill(Color.accentEnd)
                            .frame(width: 8, height: 8)
                    }
                }
                Text(notification.message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)

                Text(notification.createdAt.relativeString)
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 6)
    }

    private var iconName: String {
        switch notification.type {
        case .replyOnComment:
            return "arrowshape.turn.up.left.fill"
        case .commentOnQuestion:
            return "bubble.left.and.bubble.right.fill"
        case .newFollower:
            return "person.badge.plus.fill"
        }
    }
}
