//
//  QuestionDetailView.swift
//  Askify
//
//  Full question view with vote controls, the comment tree,
//  and a composer for adding new answers.
//

import SwiftUI

struct QuestionDetailView: View {
    @EnvironmentObject private var authVM: AuthViewModel
    @StateObject private var vm: QuestionDetailViewModel
    
    @State private var answerText = ""
    @State private var showDeleteAlert = false
    @State private var isEditingQuestion = false
    @State private var editTitle = ""
    @State private var editBody = ""
    @State private var editTags = ""
    @State private var focusCommentId: String?
    
    init(question: Question, focusCommentId: String? = nil) {
        // userId will be set after the view loads; use a placeholder that
        // gets replaced in .task. We use "" here since init can't access
        // EnvironmentObject.
        _vm = StateObject(wrappedValue: QuestionDetailViewModel(
            question: question,
            userId: AuthService.shared.currentFirebaseUser?.uid ?? ""
        ))
        _focusCommentId = State(initialValue: focusCommentId)
    }
    
    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // MARK: Question Card
                    questionCard

                    Divider().padding(.horizontal)

                    // MARK: Add Answer Composer
                    answerComposer

                    Divider().padding(.horizontal)

                    // MARK: Comments Section
                    if vm.isLoading {
                        LoadingView(message: "Loading answers…")
                            .frame(maxWidth: .infinity)
                            .padding(.top, 20)
                    } else if vm.commentNodes.isEmpty {
                        EmptyStateView(
                            icon: "bubble.left.and.bubble.right",
                            title: "No Answers Yet",
                            message: "Be the first to share your thoughts."
                        )
                        .padding(.top, 20)
                    } else {
                        Text("Answers (\(vm.question.commentCount))")
                            .font(.headline)
                            .padding(.horizontal, 16)

                        ForEach(vm.commentNodes) { node in
                            CommentRowView(
                                node: node,
                                depth: 0,
                                viewModel: vm,
                                currentUserId: authVM.appUser?.id ?? "",
                                currentUsername: authVM.appUser?.username ?? ""
                            )
                        }
                    }
                }
                .padding(.bottom, 40)
            }
            .onChange(of: vm.commentNodes.count) { _ in
                scrollToFocusedComment(using: proxy)
            }
        }
        .navigationTitle("Question")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // Show edit/delete if the question belongs to the current user
            if vm.question.authorId == authVM.appUser?.id {
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button {
                            editTitle = vm.question.title
                            editBody = vm.question.body
                            editTags = vm.question.tags.joined(separator: ", ")
                            isEditingQuestion = true
                        } label: {
                            Label("Edit", systemImage: "pencil")
                        }
                        
                        Button(role: .destructive) {
                            showDeleteAlert = true
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
        }
        .task {
            await vm.loadComments()
            scrollToFocusedComment(using: nil)
        }
        .alert("Delete Question?", isPresented: $showDeleteAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                Task {
                    if let qId = vm.question.id {
                        try? await QuestionService.shared.deleteQuestion(id: qId)
                    }
                }
            }
        } message: {
            Text("This will permanently delete the question and all its answers.")
        }
        .sheet(isPresented: $isEditingQuestion) {
            editQuestionSheet
        }
        .alert("Error", isPresented: .constant(vm.errorMessage != nil)) {
            Button("OK") { vm.errorMessage = nil }
        } message: {
            Text(vm.errorMessage ?? "")
        }
    }

    private func scrollToFocusedComment(using proxy: ScrollViewProxy?) {
        guard let commentId = focusCommentId else { return }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 120_000_000)
            proxy?.scrollTo(commentId, anchor: .center)
        }
    }
    
    // MARK: - Question Card
    
    private var questionCard: some View {
        HStack(alignment: .top, spacing: 12) {
            VoteControlView(
                score: vm.question.score,
                userVote: vm.userVotes[vm.question.id ?? ""] ?? 0,
                onVote: { value in
                    Task { await vm.voteOnQuestion(value: value) }
                }
            )
            
            VStack(alignment: .leading, spacing: 10) {
                Text(vm.question.title)
                    .font(.title3.bold())
                
                Text(vm.question.body)
                    .font(.body)
                    .foregroundStyle(.primary.opacity(0.85))
                
                if !vm.question.tags.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(vm.question.tags, id: \.self) { tag in
                                NavigationLink {
                                    TagQuestionsView(tag: tag)
                                } label: {
                                    TagPill(text: tag)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                
                HStack(spacing: 12) {
                    NavigationLink {
                        ProfileView(userId: vm.question.authorId)
                    } label: {
                        Label(vm.question.authorUsername, systemImage: "person.fill")
                    }
                    .buttonStyle(.plain)
                    Label(vm.question.createdAt.relativeString, systemImage: "clock")
                    if let updated = vm.question.updatedAt {
                        Label("edited \(updated.relativeString)", systemImage: "pencil")
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
        .padding(16)
    }
    
    // MARK: - Answer Composer
    
    private var answerComposer: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Your Answer")
                .font(.subheadline.weight(.semibold))
            
            TextEditor(text: $answerText)
                .frame(minHeight: 80, maxHeight: 160)
                .padding(8)
                .background(Color(.tertiarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(Color.subtleDivider, lineWidth: 1)
                )
            
            Button {
                Task {
                    let success = await vm.addComment(
                        body: answerText,
                        parentCommentId: nil,
                        depth: 0,
                        authorUsername: authVM.appUser?.username ?? ""
                    )
                    if success { answerText = "" }
                }
            } label: {
                Text("Post Answer")
            }
            .buttonStyle(GradientButtonStyle(isEnabled: answerText.isNotBlank))
            .disabled(!answerText.isNotBlank)
        }
        .padding(.horizontal, 16)
    }
    
    // MARK: - Edit Question Sheet
    
    private var editQuestionSheet: some View {
        NavigationStack {
            Form {
                Section("Title") {
                    TextField("Title", text: $editTitle)
                }
                Section("Body") {
                    TextEditor(text: $editBody)
                        .frame(minHeight: 120)
                }
                Section("Tags (comma-separated)") {
                    TextField("swift, ios, firebase", text: $editTags)
                }
            }
            .navigationTitle("Edit Question")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { isEditingQuestion = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task {
                            guard let qId = vm.question.id else { return }
                            let tags = editTags.split(separator: ",")
                                .map { $0.trimmingCharacters(in: .whitespaces).lowercased() }
                                .filter { !$0.isEmpty }
                            try? await QuestionService.shared.updateQuestion(
                                id: qId, title: editTitle.trimmed, body: editBody.trimmed, tags: tags
                            )
                            vm.question.title = editTitle.trimmed
                            vm.question.body = editBody.trimmed
                            vm.question.tags = tags
                            vm.question.updatedAt = Date()
                            isEditingQuestion = false
                        }
                    }
                    .disabled(!editTitle.isNotBlank || !editBody.isNotBlank)
                }
            }
        }
    }
}

// MARK: - Make Question Hashable for NavigationLink

extension Question: Hashable {
    static func == (lhs: Question, rhs: Question) -> Bool {
        lhs.id == rhs.id
    }
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
