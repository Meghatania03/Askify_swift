//
//  SignUpView.swift
//  Askify
//
//  Registration form: email, password, confirm password, username.
//  Validates username uniqueness before creating the account.
//

import SwiftUI

struct SignUpView: View {
    @EnvironmentObject private var authVM: AuthViewModel
    
    @State private var email = ""
    @State private var username = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    
    var body: some View {
        VStack(spacing: 24) {
            // MARK: Header
            VStack(spacing: 8) {
                Image(systemName: "person.badge.plus.fill")
                    .font(.system(size: 52))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(Color.accentGradient)
                
                Text("Create Account")
                    .font(.title.bold())
                
                Text("Join the conversation")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 20)
            
            // MARK: Form Fields
            VStack(spacing: 14) {
                FormField(icon: "at", placeholder: "Username (3-20 chars)", text: $username)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                
                FormField(icon: "envelope.fill", placeholder: "Email", text: $email)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                
                SecureFormField(icon: "lock.fill", placeholder: "Password (min 6 chars)", text: $password)
                
                SecureFormField(icon: "lock.rotation", placeholder: "Confirm Password", text: $confirmPassword)
            }
            
            // MARK: Validation hints
            if !username.isEmpty && !username.isValidUsername {
                HintLabel(text: "Only letters, numbers, underscores. 3-20 characters.", color: .orange)
            }
            
            if !password.isEmpty && password.count < 6 {
                HintLabel(text: "Password must be at least 6 characters.", color: .orange)
            }
            
            if !confirmPassword.isEmpty && password != confirmPassword {
                HintLabel(text: "Passwords don't match.", color: .red)
            }
            
            // MARK: Error
            if let error = authVM.errorMessage {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .transition(.opacity)
            }
            
            // MARK: Submit
            Button {
                Task {
                    await authVM.signUp(
                        email: email,
                        password: password,
                        username: username
                    )
                }
            } label: {
                HStack(spacing: 8) {
                    if authVM.isLoading {
                        ProgressView().tint(.white)
                    }
                    Text("Sign Up")
                }
            }
            .buttonStyle(GradientButtonStyle(isEnabled: isFormValid && !authVM.isLoading))
            .disabled(!isFormValid || authVM.isLoading)
            
            Spacer()
        }
        .padding(.horizontal, 24)
    }
    
    private var isFormValid: Bool {
        email.isNotBlank
        && username.isValidUsername
        && password.count >= 6
        && password == confirmPassword
    }
}

// MARK: - Reusable Form Components

/// A text field wrapped in a styled row with an SF Symbol icon.
struct FormField: View {
    let icon: String
    let placeholder: String
    @Binding var text: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(.secondary)
                .frame(width: 20)
            TextField(placeholder, text: $text)
        }
        .padding(14)
        .background(Color(.tertiarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

/// A secure text field with the same styling as FormField.
struct SecureFormField: View {
    let icon: String
    let placeholder: String
    @Binding var text: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(.secondary)
                .frame(width: 20)
            SecureField(placeholder, text: $text)
        }
        .padding(14)
        .background(Color(.tertiarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

/// Small colored hint text below form fields.
struct HintLabel: View {
    let text: String
    var color: Color = .secondary
    
    var body: some View {
        HStack {
            Image(systemName: "exclamationmark.circle.fill")
                .font(.caption2)
            Text(text)
                .font(.caption)
        }
        .foregroundStyle(color)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
