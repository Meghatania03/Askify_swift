//
//  LoginView.swift
//  Askify
//
//  Email + password login form with a polished card-based design.
//

import SwiftUI

struct LoginView: View {
    @EnvironmentObject private var authVM: AuthViewModel
    
    @State private var email = ""
    @State private var password = ""
    @State private var showForgotPassword = false
    
    var body: some View {
        VStack(spacing: 24) {
            // MARK: Header
            VStack(spacing: 8) {
                Image(systemName: "bubble.left.and.text.bubble.right.fill")
                    .font(.system(size: 52))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(Color.accentGradient)
                
                Text("Welcome Back")
                    .font(.title.bold())
                
                Text("Sign in to continue")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 20)
            
            // MARK: Form Fields
            VStack(spacing: 14) {
                HStack(spacing: 12) {
                    Image(systemName: "envelope.fill")
                        .foregroundStyle(.secondary)
                        .frame(width: 20)
                    TextField("Email", text: $email)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
                .padding(14)
                .background(Color(.tertiarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                
                HStack(spacing: 12) {
                    Image(systemName: "lock.fill")
                        .foregroundStyle(.secondary)
                        .frame(width: 20)
                    SecureField("Password", text: $password)
                }
                .padding(14)
                .background(Color(.tertiarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            
            // Forgot password link
            HStack {
                Spacer()
                Button("Forgot password?") {
                    showForgotPassword = true
                }
                .font(.footnote.weight(.medium))
                .foregroundStyle(Color.accentEnd)
            }
            
            // MARK: Error
            if let error = authVM.errorMessage {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .transition(.opacity)
            }
            
            // MARK: Submit Button
            Button {
                Task { await authVM.logIn(email: email, password: password) }
            } label: {
                HStack(spacing: 8) {
                    if authVM.isLoading {
                        ProgressView()
                            .tint(.white)
                    }
                    Text("Log In")
                }
            }
            .buttonStyle(GradientButtonStyle(isEnabled: isFormValid && !authVM.isLoading))
            .disabled(!isFormValid || authVM.isLoading)
            
            Spacer()
        }
        .padding(.horizontal, 24)
        .sheet(isPresented: $showForgotPassword) {
            ForgotPasswordView()
        }
    }
    
    private var isFormValid: Bool {
        email.isNotBlank && !password.isEmpty
    }
}
