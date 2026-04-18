//
//  ProfileView.swift
//  Askify
//
//  The Profile tab showing user info, karma, a segment for
//  "My Questions" / "My Comments", and logout/delete buttons.
//

import SwiftUI

struct ProfileView: View {
    @EnvironmentObject private var authVM: AuthViewModel
    @EnvironmentObject private var themeManager: ThemeManager
    @StateObject private var profileVM = ProfileViewModel()
    
    @State private var selectedSegment: ProfileSegment = .questions
    @State private var showDeleteAccountAlert = false
    @State private var showLogoutAlert = false
    @State private var isSeeding = false
    @State private var showSeederResult = false
    @State private var seederResultMessage = ""
    @State private var questionToEdit: Question?
    @State private var questionToDelete: Question?
    @State private var commentToEdit: Comment?
    @State private var commentToDelete: Comment?

    @State private var editQuestionTitle = ""
    @State private var editQuestionBody = ""
    @State private var editQuestionTags = ""
    @State private var editCommentBody = ""
    @State private var isEditingProfile = false
    @State private var editUsername = ""
    @State private var editBio = ""
    
    enum ProfileSegment: String, CaseIterable, Identifiable {
        case questions = "Questions"
        case comments  = "Comments"
        var id: String { rawValue }
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    userInfoCard
                    appearancePicker
                    segmentPicker
                    segmentedContent
                    actionButtons
                }
            }
            .navigationTitle("Profile")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Edit") {
                        editUsername = authVM.appUser?.username ?? ""
                        editBio = authVM.appUser?.bio ?? ""
                        isEditingProfile = true
                    }
                }
            }
            .task(id: authVM.appUser?.id) {
                await profileVM.loadData(userId: authVM.appUser?.id ?? "")
            }
            .alert("Log Out?", isPresented: $showLogoutAlert) {
                Button("Cancel", role: .cancel) {}
                Button("Log Out", role: .destructive) {
                    authVM.logOut()
                }
            }
            .alert("Profile Error", isPresented: .constant(profileVM.errorMessage != nil)) {
                Button("OK") { profileVM.errorMessage = nil }
            } message: {
                Text(profileVM.errorMessage ?? "")
            }
            .alert("Seeder", isPresented: $showSeederResult) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(seederResultMessage)
            }
            .alert("Delete Account?", isPresented: $showDeleteAccountAlert) {
                Button("Cancel", role: .cancel) {}
                Button("Delete Forever", role: .destructive) {
                    Task { await authVM.deleteAccount() }
                }
            } message: {
                Text("This will permanently delete your account and all your data. This cannot be undone.")
            }
            .alert("Delete Question?", isPresented: questionDeleteBinding) {
                Button("Cancel", role: .cancel) {
                    questionToDelete = nil
                }
                Button("Delete", role: .destructive) {
                    Task { await deleteSelectedQuestion() }
                }
            } message: {
                Text("This will permanently delete your question and all its answers.")
            }
            .alert("Delete Comment?", isPresented: commentDeleteBinding) {
                Button("Cancel", role: .cancel) {
                    commentToDelete = nil
                }
                Button("Delete", role: .destructive) {
                    Task { await deleteSelectedComment() }
                }
            } message: {
                Text("This will permanently delete your comment.")
            }
            .sheet(item: $questionToEdit) { _ in
                questionEditorSheet
            }
            .sheet(item: $commentToEdit) { _ in
                commentEditorSheet
            }
            .sheet(isPresented: $isEditingProfile) {
                profileEditorSheet
            }
        }
    }

    private var segmentPicker: some View {
        Picker("", selection: $selectedSegment) {
            ForEach(ProfileSegment.allCases) { seg in
                Text(seg.rawValue).tag(seg)
            }
        }
        .pickerStyle(.segmented)
        .padding(.horizontal, 16)
    }

    @ViewBuilder
    private var segmentedContent: some View {
        switch selectedSegment {
        case .questions:
            questionsSection
        case .comments:
            commentsSection
        }
    }

    private var actionButtons: some View {
        VStack(spacing: 12) {
#if DEBUG
            Button {
                Task {
                    isSeeding = true
                    do {
                        try await DebugSeedService.shared.seedDemoData()
                        await profileVM.loadData(userId: authVM.appUser?.id ?? "")
                        seederResultMessage = "Seed data created successfully.\nUsers: alex_seed, riley_seed, sam_seed\nPassword: Askify123!"
                    } catch {
                        seederResultMessage = "Seeding failed: \(error.localizedDescription)"
                    }
                    isSeeding = false
                    showSeederResult = true
                }
            } label: {
                HStack {
                    if isSeeding {
                        ProgressView().tint(.white)
                    } else {
                        Image(systemName: "testtube.2")
                    }
                    Text(isSeeding ? "Seeding..." : "Seed Dummy Data")
                }
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.accentEnd)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .disabled(isSeeding)
#endif

            Button {
                showLogoutAlert = true
            } label: {
                HStack {
                    Image(systemName: "rectangle.portrait.and.arrow.right")
                    Text("Log Out")
                }
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.orange)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }

            Button {
                showDeleteAccountAlert = true
            } label: {
                HStack {
                    Image(systemName: "person.crop.circle.badge.xmark")
                    Text("Delete Account")
                }
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.red)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 40)
    }
    
    // MARK: - User Info Card
    
    private var userInfoCard: some View {
        VStack(spacing: 16) {
            // Avatar circle with initial
            ZStack {
                Circle()
                    .fill(Color.accentGradient)
                    .frame(width: 80, height: 80)
                
                Text(String(authVM.appUser?.username.prefix(1).uppercased() ?? "?"))
                    .font(.title.bold())
                    .foregroundStyle(.white)
            }
            
            VStack(spacing: 4) {
                Text("@\(authVM.appUser?.username ?? "—")")
                    .font(.title3.bold())
                
                Text(authVM.appUser?.email ?? "")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                if let bio = authVM.appUser?.bio, !bio.isEmpty {
                    Text(bio)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.top, 2)
                }
            }
            
            HStack(spacing: 32) {
                StatBadge(label: "Karma", value: "\(authVM.appUser?.karma ?? 0)")
                StatBadge(label: "Questions", value: "\(profileVM.myQuestions.count)")
                StatBadge(label: "Comments", value: "\(profileVM.myComments.count)")
            }
            
            if let joinDate = authVM.appUser?.createdAt {
                Text("Joined \(joinDate.relativeString)")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(Color.cardSurface)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private var profileEditorSheet: some View {
        NavigationStack {
            Form {
                Section("Username") {
                    TextField("username", text: $editUsername)
                        .autocapitalization(.none)
                        .autocorrectionDisabled(true)
                }
                Section("Bio") {
                    TextEditor(text: $editBio)
                        .frame(minHeight: 120)
                }
            }
            .navigationTitle("Edit Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { isEditingProfile = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task { await saveProfileEdits() }
                    }
                    .disabled(!editUsername.isNotBlank)
                }
            }
        }
    }
    
    // MARK: - Appearance Picker
    
    private var appearancePicker: some View {
        HStack {
            Label("Appearance", systemImage: "moon.circle.fill")
                .font(.subheadline.weight(.medium))
            
            Spacer()
            
            Picker("", selection: $themeManager.appearance) {
                ForEach(ThemeManager.Appearance.allCases) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .frame(width: 220)
        }
        .padding(16)
        .background(Color.cardSurface)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .padding(.horizontal, 16)
    }
    
    // MARK: - Questions Section
    
    private var questionsSection: some View {
        Group {
            if profileVM.myQuestions.isEmpty {
                EmptyStateView(icon: "questionmark.bubble", title: "No Questions", message: "You haven't asked anything yet.")
                    .padding(.top, 20)
            } else {
                LazyVStack(spacing: 10) {
                    ForEach(profileVM.myQuestions) { question in
                        HStack(alignment: .top, spacing: 10) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(question.title)
                                    .font(.subheadline.bold())
                                HStack {
                                    Label("\(question.score)", systemImage: "arrow.up.arrow.down")
                                    Label("\(question.commentCount)", systemImage: "bubble.right")
                                    Spacer()
                                    Text(question.createdAt.relativeString)
                                }
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 8)
                            Menu {
                                Button {
                                    startEditing(question: question)
                                } label: {
                                    Label("Edit", systemImage: "pencil")
                                }
                                Button(role: .destructive) {
                                    questionToDelete = question
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            } label: {
                                Image(systemName: "ellipsis.circle")
                                    .font(.title3)
                            }
                        }
                        .cardStyle()
                    }
                }
                .padding(.horizontal, 16)
            }
        }
    }
    
    // MARK: - Comments Section
    
    private var commentsSection: some View {
        Group {
            if profileVM.myComments.isEmpty {
                EmptyStateView(icon: "text.bubble", title: "No Comments", message: "You haven't commented yet.")
                    .padding(.top, 20)
            } else {
                LazyVStack(spacing: 10) {
                    ForEach(profileVM.myComments) { comment in
                        HStack(alignment: .top, spacing: 10) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(comment.body.truncated(to: 120))
                                    .font(.subheadline)
                                HStack {
                                    Label("\(comment.score)", systemImage: "arrow.up.arrow.down")
                                    Spacer()
                                    Text(comment.createdAt.relativeString)
                                }
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 8)
                            Menu {
                                Button {
                                    startEditing(comment: comment)
                                } label: {
                                    Label("Edit", systemImage: "pencil")
                                }
                                Button(role: .destructive) {
                                    commentToDelete = comment
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            } label: {
                                Image(systemName: "ellipsis.circle")
                                    .font(.title3)
                            }
                        }
                        .cardStyle()
                    }
                }
                .padding(.horizontal, 16)
            }
        }
    }

    private var questionDeleteBinding: Binding<Bool> {
        Binding(
            get: { questionToDelete != nil },
            set: { if !$0 { questionToDelete = nil } }
        )
    }

    private var commentDeleteBinding: Binding<Bool> {
        Binding(
            get: { commentToDelete != nil },
            set: { if !$0 { commentToDelete = nil } }
        )
    }

    private var questionEditorSheet: some View {
        NavigationStack {
            Form {
                Section("Title") {
                    TextField("Title", text: $editQuestionTitle)
                }
                Section("Body") {
                    TextEditor(text: $editQuestionBody)
                        .frame(minHeight: 120)
                }
                Section("Tags (comma-separated)") {
                    TextField("swift, ios, firebase", text: $editQuestionTags)
                }
            }
            .navigationTitle("Edit Question")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { questionToEdit = nil }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task { await saveEditedQuestion() }
                    }
                    .disabled(!editQuestionTitle.isNotBlank || !editQuestionBody.isNotBlank)
                }
            }
        }
    }

    private var commentEditorSheet: some View {
        NavigationStack {
            Form {
                Section("Comment") {
                    TextEditor(text: $editCommentBody)
                        .frame(minHeight: 150)
                }
            }
            .navigationTitle("Edit Comment")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { commentToEdit = nil }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task { await saveEditedComment() }
                    }
                    .disabled(!editCommentBody.isNotBlank)
                }
            }
        }
    }

    private func startEditing(question: Question) {
        editQuestionTitle = question.title
        editQuestionBody = question.body
        editQuestionTags = question.tags.joined(separator: ", ")
        questionToEdit = question
    }

    private func startEditing(comment: Comment) {
        editCommentBody = comment.body
        commentToEdit = comment
    }

    private func saveEditedQuestion() async {
        guard let question = questionToEdit,
              let questionId = question.id else {
            return
        }

        let tags = editQuestionTags
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces).lowercased() }
            .filter { !$0.isEmpty }

        do {
            try await QuestionService.shared.updateQuestion(
                id: questionId,
                title: editQuestionTitle.trimmed,
                body: editQuestionBody.trimmed,
                tags: tags
            )
            questionToEdit = nil
            await profileVM.loadData(userId: authVM.appUser?.id ?? "")
        } catch {
            profileVM.errorMessage = error.localizedDescription
        }
    }

    private func deleteSelectedQuestion() async {
        guard let question = questionToDelete,
              let questionId = question.id else {
            questionToDelete = nil
            return
        }

        do {
            try await QuestionService.shared.deleteQuestion(id: questionId)
            questionToDelete = nil
            await profileVM.loadData(userId: authVM.appUser?.id ?? "")
        } catch {
            profileVM.errorMessage = error.localizedDescription
        }
    }

    private func saveEditedComment() async {
        guard let comment = commentToEdit,
              let commentId = comment.id else {
            return
        }

        do {
            try await CommentService.shared.updateComment(
                questionId: comment.questionId,
                commentId: commentId,
                body: editCommentBody.trimmed
            )
            commentToEdit = nil
            await profileVM.loadData(userId: authVM.appUser?.id ?? "")
        } catch {
            profileVM.errorMessage = error.localizedDescription
        }
    }

    private func deleteSelectedComment() async {
        guard let comment = commentToDelete,
              let commentId = comment.id else {
            commentToDelete = nil
            return
        }

        do {
            try await CommentService.shared.deleteComment(
                questionId: comment.questionId,
                commentId: commentId
            )
            commentToDelete = nil
            await profileVM.loadData(userId: authVM.appUser?.id ?? "")
        } catch {
            profileVM.errorMessage = error.localizedDescription
        }
    }

    private func saveProfileEdits() async {
        let success = await authVM.updateProfile(username: editUsername, bio: editBio)
        if success {
            isEditingProfile = false
            await profileVM.loadData(userId: authVM.appUser?.id ?? "")
        }
    }
}

// MARK: - Stat Badge

struct StatBadge: View {
    let label: String
    let value: String
    
    var body: some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.headline)
                .foregroundStyle(Color.accentEnd)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }
}
