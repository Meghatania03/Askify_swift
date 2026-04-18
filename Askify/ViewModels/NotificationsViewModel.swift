//
//  NotificationsViewModel.swift
//  Askify
//
//  Loads and manages a user's in-app notifications.
//

import Foundation

@MainActor
final class NotificationsViewModel: ObservableObject {
    @Published var notifications: [AppNotification] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    var unreadCount: Int {
        notifications.filter { !$0.isRead }.count
    }

    func load(userId: String) async {
        guard !userId.isEmpty else {
            notifications = []
            return
        }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            notifications = try await NotificationService.shared.fetchNotifications(for: userId)
        } catch {
            errorMessage = "Failed to load notifications: \(error.localizedDescription)"
        }
    }

    func markAsRead(userId: String, notificationId: String) async {
        do {
            try await NotificationService.shared.markAsRead(userId: userId, notificationId: notificationId)
            if let index = notifications.firstIndex(where: { $0.id == notificationId }) {
                notifications[index].isRead = true
            }
        } catch {
            errorMessage = "Failed to update notification: \(error.localizedDescription)"
        }
    }

    func markAllAsRead(userId: String) async {
        do {
            try await NotificationService.shared.markAllAsRead(userId: userId)
            for index in notifications.indices {
                notifications[index].isRead = true
            }
        } catch {
            errorMessage = "Failed to update notifications: \(error.localizedDescription)"
        }
    }
}
