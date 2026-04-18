//
//  ErrorView.swift
//  Askify
//

import SwiftUI

struct ErrorView: View {
    let message: String
    var retryAction: (() -> Void)?
    
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 40))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(.orange)
            
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            
            if let retryAction {
                Button("Try Again", action: retryAction)
                    .font(.subheadline.bold())
                    .foregroundStyle(Color.accentEnd)
            }
        }
        .padding()
    }
}
