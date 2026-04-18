//
//  CommentRowView.swift
//  Askify
//
//  Recursively renders a comment and its children with indentation.
//  Indentation is capped at depth 5 to keep the UI readable.
//

import SwiftUI

struct CommentRowView: View {
    let node: CommentNode
    let depth: Int
    @ObservedObject var viewModel: QuestionDetailViewModel
    let currentUserId: String
    let currentUsername: String
    
    @State private var showReplyComposer = false
    @State private var isEditing = false
    @State private var editText = ""
    @State private var showDeleteAlert = false
    
    /// Cap indentation at 5 levels — deeper threads still render but don't indent further.
    private var indentLevel: CGFloat {
        CGFloat(min(depth, 5)) * 20
    }
    
    private var isOwnComment: Bool {
        node.comment.authorId == currentUserId
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // MARK: This Comment
            HStack(alignment: .top, spacing: 8) {
                // Thread line indicator for nested comments
                if depth > 0 {
                    Rectangle()
                        .fill(Color.accentEnd.opacity(0.25))
                        .frame(width: 2)
                        .clipShape(Capsule())
                }
                
                // Vote arrows
                VoteControlView(
                    score: node.comment.score,
                    userVote: viewModel.userVotes[node.comment.id ?? ""] ?? 0,
                    compact: true,
                    onVote: { value in
                        guard let commentId = node.comment.id else { return }
                        Task { await viewModel.voteOnComment(commentId: commentId, value: value) }
                    }
                )
                
                VStack(alignment: .leading, spacing: 6) {
                    // Author + time
                    HStack(spacing: 8) {
                        Text(node.comment.authorUsername)
                            .font(.caption.bold())
                            .foregroundStyle(Color.accentEnd)
                        
                        Text(node.comment.createdAt.relativeString)
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                        
                        if node.comment.updatedAt != nil {
                            Text("(edited)")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                    }
                    
                    // Body
                    if isEditing {
                        TextEditor(text: $editText)
                            .frame(minHeight: 60, maxHeight: 120)
                            .padding(4)
                            .background(Color(.tertiarySystemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        
                        HStack {
                            Button("Cancel") { isEditing = false }
                                .font(.caption)
                            Button("Save") {
                                guard let commentId = node.comment.id else { return }
                                Task {
                                    await viewModel.editComment(commentId: commentId, newBody: editText)
                                    isEditing = false
                                }
                            }
                            .font(.caption.bold())
                            .disabled(!editText.isNotBlank)
                        }
                    } else {
                        Text(node.comment.body)
                            .font(.subheadline)
                            .foregroundStyle(.primary.opacity(0.9))
                    }
                    
                    // Action buttons
                    HStack(spacing: 16) {
                        Button {
                            showReplyComposer.toggle()
                        } label: {
                            Label("Reply", systemImage: "arrowshape.turn.up.left")
                                .font(.caption2.weight(.medium))
                        }
                        .foregroundStyle(.secondary)
                        
                        if isOwnComment {
                            Button {
                                editText = node.comment.body
                                isEditing = true
                            } label: {
                                Label("Edit", systemImage: "pencil")
                                    .font(.caption2.weight(.medium))
                            }
                            .foregroundStyle(.secondary)
                            
                            Button {
                                showDeleteAlert = true
                            } label: {
                                Label("Delete", systemImage: "trash")
                                    .font(.caption2.weight(.medium))
                            }
                            .foregroundStyle(.red.opacity(0.7))
                        }
                    }
                    .padding(.top, 2)
                    
                    // Reply composer (inline)
                    if showReplyComposer {
                        CommentComposerView(
                            placeholder: "Reply to \(node.comment.authorUsername)…",
                            onSubmit: { replyText in
                                Task {
                                    let mention = "@\(node.comment.authorUsername)"
                                    let cleanReply = replyText.trimmed
                                    let bodyToPost = cleanReply.hasPrefix("@")
                                        ? cleanReply
                                        : "\(mention) \(cleanReply)"

                                    let success = await viewModel.addComment(
                                        body: bodyToPost,
                                        parentCommentId: node.comment.id,
                                        depth: node.comment.depth + 1,
                                        authorUsername: currentUsername
                                    )
                                    if success { showReplyComposer = false }
                                }
                            },
                            onCancel: { showReplyComposer = false }
                        )
                        .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }
            }
            .padding(.leading, indentLevel)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            
            // MARK: Children (recursive)
            ForEach(node.children) { child in
                CommentRowView(
                    node: child,
                    depth: depth + 1,
                    viewModel: viewModel,
                    currentUserId: currentUserId,
                    currentUsername: currentUsername
                )
            }
        }
        .alert("Delete Comment?", isPresented: $showDeleteAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                guard let commentId = node.comment.id else { return }
                Task { await viewModel.deleteComment(commentId: commentId) }
            }
        }
        .id(node.comment.id)
        .animation(.easeInOut(duration: 0.2), value: showReplyComposer)
    }
}
