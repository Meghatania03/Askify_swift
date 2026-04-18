//
//  VoteControlView.swift
//  Askify
//
//  Reusable vertical vote control: up-arrow, score, down-arrow.
//  Highlights the arrow the user has voted for.
//  Provides haptic feedback on tap.
//

import SwiftUI

struct VoteControlView: View {
    let score: Int
    let userVote: Int     // 1, -1, or 0
    var compact: Bool = false
    let onVote: (Int) -> Void
    
    var body: some View {
        VStack(spacing: compact ? 2 : 4) {
            // Upvote arrow
            Button {
                let generator = UIImpactFeedbackGenerator(style: .light)
                generator.impactOccurred()
                onVote(1)
            } label: {
                Image(systemName: userVote == 1 ? "arrowtriangle.up.fill" : "arrowtriangle.up")
                    .font(compact ? .caption : .body)
                    .foregroundStyle(userVote == 1 ? Color.upvoteOrange : Color.neutralVote)
                    .scaleEffect(userVote == 1 ? 1.15 : 1.0)
                    .animation(.spring(response: 0.25), value: userVote)
            }
            .buttonStyle(.plain)
            
            // Score
            Text("\(score)")
                .font(compact ? .caption.bold() : .subheadline.bold())
                .foregroundStyle(scoreColor)
                .monospacedDigit()
                .contentTransition(.numericText())
                .animation(.default, value: score)
            
            // Downvote arrow
            Button {
                let generator = UIImpactFeedbackGenerator(style: .light)
                generator.impactOccurred()
                onVote(-1)
            } label: {
                Image(systemName: userVote == -1 ? "arrowtriangle.down.fill" : "arrowtriangle.down")
                    .font(compact ? .caption : .body)
                    .foregroundStyle(userVote == -1 ? Color.downvoteBlue : Color.neutralVote)
                    .scaleEffect(userVote == -1 ? 1.15 : 1.0)
                    .animation(.spring(response: 0.25), value: userVote)
            }
            .buttonStyle(.plain)
        }
        .frame(minWidth: compact ? 28 : 36)
    }
    
    private var scoreColor: Color {
        if userVote == 1  { return .upvoteOrange }
        if userVote == -1 { return .downvoteBlue }
        return .primary
    }
}
