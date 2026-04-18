//
//  AskifyApp.swift
//  Askify
//
//  App entry point. Configures Firebase and injects shared objects
//  (AuthViewModel, ThemeManager) into the SwiftUI environment.
//

import SwiftUI
import FirebaseCore

@main
struct AskifyApp: App {
    @StateObject private var authVM = AuthViewModel()
    @StateObject private var themeManager = ThemeManager()
    
    init() {
        if FirebaseApp.app() == nil {
            FirebaseApp.configure()
        }
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(authVM)
                .environmentObject(themeManager)
                .preferredColorScheme(themeManager.preferredColorScheme)
        }
    }
}
