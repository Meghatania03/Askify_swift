//
//  AuthViewModel.swift
//  Askify
//
//  Owns all authentication state: currentUser, isAuthenticated, login/signup/logout.
//  Injected as @EnvironmentObject at the app root so every view can access auth state.
//

import Foundation
import SwiftUI
import FirebaseAuth

@MainActor
final class AuthViewModel: ObservableObject {
    // MARK: - Published State
    
    @Published var appUser: AppUser?
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    /// True when we're still checking if the user is already signed in on launch.
    @Published var isCheckingAuth = true
    
    var isAuthenticated: Bool { appUser != nil }
    
    // MARK: - Private
    
    private var authStateHandle: AuthStateDidChangeListenerHandle?
    
    // MARK: - Init
    
    init() {
        listenToAuthState()
    }
    
    deinit {
        if let handle = authStateHandle {
            AuthService.shared.removeListener(handle)
        }
    }
    
    // MARK: - Auth State Listener
    
    /// Watches Firebase Auth state. When a user signs in or out, we fetch/clear the AppUser.
    private func listenToAuthState() {
        authStateHandle = AuthService.shared.onAuthStateChanged { [weak self] firebaseUser in
            Task { @MainActor [weak self] in
                guard let self else { return }
                if let firebaseUser {
                    // User is signed in — fetch their Firestore profile.
                    do {
                        self.appUser = try await UserService.shared.fetchUser(id: firebaseUser.uid)
                    } catch {
                        AppLogger.shared.error("Failed to fetch user profile: \(error.localizedDescription)")
                        self.appUser = nil
                    }
                } else {
                    self.appUser = nil
                }
                self.isCheckingAuth = false
            }
        }
    }
    
    // MARK: - Sign Up
    
    /// Creates a Firebase Auth account, then writes an AppUser doc to Firestore.
    func signUp(email: String, password: String, username: String) async {
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }
        
        let cleanEmail = email.trimmed.lowercased()
        let cleanUsername = username.trimmed.lowercased()
        
        // Validate username format
        guard cleanUsername.isValidUsername else {
            errorMessage = "Username must be 3-20 characters: letters, numbers, underscores only."
            return
        }
        
        do {
            // Check username uniqueness before creating the auth account
            let available = try await UserService.shared.isUsernameAvailable(cleanUsername)
            guard available else {
                errorMessage = "That username is already taken."
                return
            }
            
            // Create Firebase Auth user
            let firebaseUser = try await AuthService.shared.signUp(email: cleanEmail, password: password)
            
            // Create Firestore user document
            let newUser = AppUser.new(id: firebaseUser.uid, email: cleanEmail, username: cleanUsername)
            try await UserService.shared.createUser(newUser)
            
            // The auth state listener will pick up the change and set appUser.
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    // MARK: - Log In
    
    func logIn(email: String, password: String) async {
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }
        
        do {
            let _ = try await AuthService.shared.logIn(email: email.trimmed, password: password)
            // Auth state listener handles the rest.
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    // MARK: - Log Out
    
    func logOut() {
        do {
            try AuthService.shared.logOut()
            // Auth state listener clears appUser.
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    // MARK: - Password Reset
    
    func sendPasswordReset(email: String) async -> Bool {
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }
        
        do {
            try await AuthService.shared.sendPasswordReset(to: email.trimmed)
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
    
    // MARK: - Delete Account
    
    func deleteAccount() async {
        guard let userId = appUser?.id else { return }
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }
        
        do {
            // Delete Firestore data first, then Auth account
            try await UserService.shared.deleteUser(id: userId)
            try await AuthService.shared.deleteAccount()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Profile

    func refreshCurrentUser() async {
        guard let userId = appUser?.id else { return }
        do {
            appUser = try await UserService.shared.fetchUser(id: userId)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func updateProfile(username: String, bio: String?) async -> Bool {
        guard let userId = appUser?.id else { return false }

        let cleanUsername = username.trimmed.lowercased()
        guard cleanUsername.isValidUsername else {
            errorMessage = "Username must be 3-20 characters: letters, numbers, underscores only."
            return false
        }

        if cleanUsername != appUser?.username {
            do {
                let available = try await UserService.shared.isUsernameAvailable(cleanUsername)
                if !available {
                    errorMessage = "That username is already taken."
                    return false
                }
            } catch {
                errorMessage = error.localizedDescription
                return false
            }
        }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            try await UserService.shared.updateProfile(userId: userId, username: cleanUsername, bio: bio)
            await refreshCurrentUser()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}
