//
//  AuthService.swift
//  Askify
//
//  Wraps Firebase Auth with async/await. No completion handlers.
//  Handles sign up, log in, log out, password reset, and account deletion.
//

import Foundation
import FirebaseAuth

final class AuthService {
    static let shared = AuthService()
    private let auth = Auth.auth()
    
    private init() {}
    
    /// The currently signed-in Firebase Auth user, or nil.
    var currentFirebaseUser: FirebaseAuth.User? {
        auth.currentUser
    }
    
    /// Observe auth state changes. Returns the listener handle so callers can remove it later.
    @discardableResult
    func onAuthStateChanged(_ callback: @escaping (FirebaseAuth.User?) -> Void) -> AuthStateDidChangeListenerHandle {
        auth.addStateDidChangeListener { _, user in
            callback(user)
        }
    }
    
    func removeListener(_ handle: AuthStateDidChangeListenerHandle) {
        auth.removeStateDidChangeListener(handle)
    }
    
    /// Create a new account with email + password. Returns the Firebase User.
    func signUp(email: String, password: String) async throws -> FirebaseAuth.User {
        let result = try await auth.createUser(withEmail: email, password: password)
        return result.user
    }
    
    /// Sign in with email + password.
    func logIn(email: String, password: String) async throws -> FirebaseAuth.User {
        let result = try await auth.signIn(withEmail: email, password: password)
        return result.user
    }
    
    /// Sign out the current user.
    func logOut() throws {
        try auth.signOut()
    }
    
    /// Send a password-reset email.
    func sendPasswordReset(to email: String) async throws {
        try await auth.sendPasswordReset(withEmail: email)
    }
    
    /// Delete the currently signed-in user's Auth account.
    /// The caller should delete Firestore data first.
    func deleteAccount() async throws {
        guard let user = auth.currentUser else {
            throw AuthServiceError.notSignedIn
        }
        try await user.delete()
    }
}

enum AuthServiceError: LocalizedError {
    case notSignedIn
    
    var errorDescription: String? {
        switch self {
        case .notSignedIn:
            return "No user is currently signed in."
        }
    }
}
