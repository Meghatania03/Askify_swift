//
//  CommentComposerView.swift
//  Askify
//
//  A compact inline text field for writing a reply.
//  Used both for top-level answers and nested replies.
//

import SwiftUI

struct CommentComposerView: View {
    let placeholder: String
    let onSubmit: (String) -> Void
    let onCancel: () -> Void
    
    @State private var text = ""
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextEditor(text: $text)
                .frame(minHeight: 60, maxHeight: 100)
                .padding(6)
                .background(Color(.tertiarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(Color.subtleDivider, lineWidth: 1)
                )
                .overlay(alignment: .topLeading) {
                    if text.isEmpty {
                        Text(placeholder)
                            .font(.subheadline)
                            .foregroundStyle(.tertiary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 14)
                            .allowsHitTesting(false)
                    }
                }
            
            HStack(spacing: 12) {
                Button("Cancel") { onCancel() }
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                
                Spacer()
                
                Button {
                    onSubmit(text)
                    text = ""
                } label: {
                    Text("Reply")
                        .font(.subheadline.bold())
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(text.isNotBlank ? Color.accentGradient : LinearGradient(colors: [.gray], startPoint: .leading, endPoint: .trailing))
                        .clipShape(Capsule())
                }
                .disabled(!text.isNotBlank)
            }
        }
        .padding(.top, 6)
    }
}
