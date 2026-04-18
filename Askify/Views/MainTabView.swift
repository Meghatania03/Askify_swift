//
//  MainTabView.swift
//  Askify
//
//  Four-tab navigation: Home (feed), Post (compose), Notifications, Profile.
//

import SwiftUI
import FirebaseFirestore

struct MainTabView: View {
    @EnvironmentObject private var authVM: AuthViewModel
    @State private var selectedTab = 0
    @State private var unreadNotificationCount = 0
    @State private var unreadListener: ListenerRegistration?
    
    var body: some View {
        TabView(selection: $selectedTab) {
            // Tab 1: Home Feed
            FeedView()
                .tabItem {
                    Label("Home", systemImage: "house.fill")
                }
                .tag(0)
            
            // Tab 2: Compose
            ComposeQuestionView(selectedTab: $selectedTab)
                .tabItem {
                    Label("Post", systemImage: "plus.circle.fill")
                }
                .tag(1)

            // Tab 3: Notifications
            NotificationsView(onUnreadCountChange: { unreadNotificationCount = $0 })
                .tabItem {
                    Label("Notifications", systemImage: "bell.fill")
                }
                .badge(unreadNotificationCount > 0 ? " " : nil)
                .tag(2)
            
            // Tab 4: Profile
            NavigationStack {
                ProfileView()
            }
                .tabItem {
                    Label("Profile", systemImage: "person.fill")
                }
                .tag(3)
        }
        .tint(Color.accentEnd)
        .task(id: authVM.appUser?.id) {
            await refreshUnreadBadge()
            restartUnreadListener()
        }
        .onChange(of: selectedTab) { tab in
            if tab == 2 {
                Task { await refreshUnreadBadge() }
            }
        }
        .onDisappear {
            unreadListener?.remove()
            unreadListener = nil
        }
    }

    private func refreshUnreadBadge() async {
        guard let userId = authVM.appUser?.id else {
            unreadNotificationCount = 0
            return
        }

        do {
            unreadNotificationCount = try await NotificationService.shared.fetchUnreadCount(for: userId)
        } catch {
            unreadNotificationCount = 0
        }
    }

    private func restartUnreadListener() {
        unreadListener?.remove()
        unreadListener = nil

        guard let userId = authVM.appUser?.id else {
            unreadNotificationCount = 0
            return
        }

        unreadListener = NotificationService.shared.listenForUnreadCount(userId: userId) { count in
            Task { @MainActor in
                unreadNotificationCount = count
            }
        }
    }
}
