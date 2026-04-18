//
//  ForgotPasswordView.swift
//  Askify
//
//  Sends a Firebase password-reset email to the provided address.
//

import SwiftUI

struct ForgotPasswordView: View {
    @EnvironmentObject private var authVM: AuthViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var email = ""
    @State private var emailSent = false
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Image(systemName: "key.fill")
                    .font(.system(size: 48))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(Color.accentGradient)
                    .padding(.top, 40)
                
                Text("Reset Password")
                    .font(.title2.bold())
                
                Text("Enter your email and we'll send you a link to reset your password.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                
                FormField(icon: "envelope.fill", placeholder: "Email", text: $email)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .padding(.horizontal, 24)
                
                if let error = authVM.errorMessage {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .padding(.horizontal)
                }
                
                if emailSent {
                    HStack(spacing: 6) {
                        Image(systemName: "checkmark.circle.fill")
                        Text("Reset link sent! Check your inbox.")
                    }
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.green)
                    .transition(.opacity)
                }
                
                Button {
                    Task {
                        let success = await authVM.sendPasswordReset(email: email)
                        if success { emailSent = true }
                    }
                } label: {
                    HStack(spacing: 8) {
                        if authVM.isLoading { ProgressView().tint(.white) }
                        Text("Send Reset Link")
                    }
                }
                .buttonStyle(GradientButtonStyle(isEnabled: email.isNotBlank && !authVM.isLoading))
                .disabled(!email.isNotBlank || authVM.isLoading)
                .padding(.horizontal, 24)
                
                Spacer()
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}
