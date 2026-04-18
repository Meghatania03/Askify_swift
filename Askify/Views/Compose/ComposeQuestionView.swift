//
//  ComposeQuestionView.swift
//  Askify
//
//  The "Post" tab where users write and submit a new question.
//  Shows character counters for title/body and a tag input.
//

import SwiftUI

struct ComposeQuestionView: View {
    @EnvironmentObject private var authVM: AuthViewModel
    @StateObject private var composeVM = ComposeQuestionViewModel()
    
    /// Used to switch to the Home tab on successful submission.
    @Binding var selectedTab: Int
    
    @State private var showSuccess = false
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // MARK: Header
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Ask a Question")
                            .font(.title2.bold())
                        Text("Get answers from the community")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 8)
                    
                    // MARK: Title
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Title")
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            Text("\(composeVM.titleCount)/\(composeVM.maxTitleLength)")
                                .font(.caption)
                                .foregroundStyle(
                                    composeVM.titleCount > composeVM.maxTitleLength ? .red : .secondary
                                )
                        }
                        
                        TextField("What's your question?", text: $composeVM.title)
                            .padding(12)
                            .background(Color(.tertiarySystemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    
                    // MARK: Body
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Details")
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            Text("\(composeVM.bodyCount)/\(composeVM.maxBodyLength)")
                                .font(.caption)
                                .foregroundStyle(
                                    composeVM.bodyCount > composeVM.maxBodyLength ? .red : .secondary
                                )
                        }
                        
                        TextEditor(text: $composeVM.body)
                            .frame(minHeight: 160)
                            .padding(8)
                            .background(Color(.tertiarySystemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(Color.subtleDivider, lineWidth: 1)
                            )
                    }
                    
                    // MARK: Tags
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Tags (optional, comma-separated, max \(composeVM.maxTags))")
                            .font(.subheadline.weight(.semibold))
                        
                        TextField("swift, firebase, ios", text: $composeVM.tagsText)
                            .padding(12)
                            .background(Color(.tertiarySystemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        
                        if !composeVM.parsedTags.isEmpty {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ForEach(composeVM.parsedTags, id: \.self) { TagPill(text: $0) }
                                }
                            }
                        }
                    }
                    
                    // MARK: Error
                    if let error = composeVM.errorMessage {
                        Text(error)
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }
                    
                    // MARK: Submit
                    Button {
                        guard let user = authVM.appUser, let userId = user.id else { return }
                        Task {
                            let success = await composeVM.submit(
                                authorId: userId,
                                authorUsername: user.username
                            )
                            if success {
                                showSuccess = true
                                // Switch to Home tab after a brief delay
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                                    selectedTab = 0
                                }
                            }
                        }
                    } label: {
                        HStack(spacing: 8) {
                            if composeVM.isSubmitting { ProgressView().tint(.white) }
                            Text("Post Question")
                        }
                    }
                    .buttonStyle(GradientButtonStyle(isEnabled: composeVM.isFormValid && !composeVM.isSubmitting))
                    .disabled(!composeVM.isFormValid || composeVM.isSubmitting)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 40)
            }
            .navigationTitle("New Question")
            .navigationBarTitleDisplayMode(.inline)
            .overlay {
                if showSuccess {
                    successOverlay
                }
            }
        }
    }
    
    // MARK: - Success Overlay
    
    private var successOverlay: some View {
        VStack(spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 56))
                .foregroundStyle(.green)
            Text("Question Posted!")
                .font(.headline)
        }
        .padding(32)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .transition(.scale.combined(with: .opacity))
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                withAnimation { showSuccess = false }
            }
        }
    }
}
