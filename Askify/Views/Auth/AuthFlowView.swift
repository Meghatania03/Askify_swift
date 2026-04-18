//
//  AuthFlowView.swift
//  Askify
//
//  Container that lets the user switch between Login and Sign Up tabs.
//

import SwiftUI

struct AuthFlowView: View {
    @State private var selectedTab: AuthTab = .login
    
    enum AuthTab: String, CaseIterable, Identifiable {
        case login = "Log In"
        case signUp = "Sign Up"
        var id: String { rawValue }
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Segmented picker to switch between Login and Sign Up
                Picker("", selection: $selectedTab) {
                    ForEach(AuthTab.allCases) { tab in
                        Text(tab.rawValue).tag(tab)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 24)
                .padding(.top, 12)
                
                // Show the selected form
                TabView(selection: $selectedTab) {
                    LoginView()
                        .tag(AuthTab.login)
                    
                    SignUpView()
                        .tag(AuthTab.signUp)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut(duration: 0.25), value: selectedTab)
            }
            .background(Color(.systemBackground))
        }
    }
}
