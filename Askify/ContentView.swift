//
//  ContentView.swift
//  Askify
//
//  Root view that switches between the auth flow and the main app
//  based on whether the user is signed in.
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var authVM: AuthViewModel
    
    var body: some View {
        Group {
            if authVM.isCheckingAuth {
                // Show a splash / loading indicator while Firebase checks auth state.
                VStack(spacing: 16) {
                    Image(systemName: "bubble.left.and.text.bubble.right.fill")
                        .font(.system(size: 64))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(Color.accentGradient)
                    
                    ProgressView()
                }
            } else if authVM.isAuthenticated {
                MainTabView()
            } else {
                AuthFlowView()
            }
        }
        .animation(.easeInOut(duration: 0.3), value: authVM.isAuthenticated)
        .animation(.easeInOut(duration: 0.3), value: authVM.isCheckingAuth)
    }
}
