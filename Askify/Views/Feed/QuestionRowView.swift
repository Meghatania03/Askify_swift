//
//  QuestionRowView.swift
//  Askify
//
//  A card that shows a question summary in the feed: title, body preview,
//  vote control, author, time, tags, and comment count.
//

import SwiftUI

struct QuestionRowView: View {
    let question: Question
    let userVote: Int          // current user's vote: 1, -1, or 0
    let onVote: (Int) -> Void  // called with 1 (up) or -1 (down)
    var onQuestionTap: () -> Void = {}
    var onAuthorTap: ((String) -> Void)? = nil
    var onTagTap: ((String) -> Void)? = nil
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // MARK: Vote Control (left side)
            VoteControlView(
                score: question.score,
                userVote: userVote,
                onVote: onVote
            )
            
            // MARK: Content (right side)
            VStack(alignment: .leading, spacing: 8) {
                Button(action: onQuestionTap) {
                    VStack(alignment: .leading, spacing: 8) {
                        // Title
                        Text(question.title)
                            .font(.headline)
                            .foregroundStyle(.primary)
                            .lineLimit(2)

                        // Body preview (first ~100 chars)
                        Text(question.body.truncated(to: 100))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)

                        // Footer: author, time, comment count
                        HStack(spacing: 12) {
                            Button {
                                onAuthorTap?(question.authorId)
                            } label: {
                                Label(question.authorUsername, systemImage: "person.fill")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)

                            Label(question.createdAt.relativeString, systemImage: "clock")
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            Spacer()

                            Label("\(question.commentCount)", systemImage: "bubble.right")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .buttonStyle(.plain)

                // Tags
                if !question.tags.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(question.tags, id: \.self) { tag in
                                Button {
                                    onTagTap?(tag)
                                } label: {
                                    TagPill(text: tag)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
        }
        .cardStyle()
    }
}
