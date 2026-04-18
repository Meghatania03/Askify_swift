//
//  NewsRowView.swift
//  Askify
//
//  Card row for a news article in the Top News feed.
//

import SwiftUI

struct NewsRowView: View {
    let article: NewsArticle

    var body: some View {
        Link(destination: article.url) {
            VStack(alignment: .leading, spacing: 8) {
                Text(article.title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(3)

                HStack(spacing: 12) {
                    Label(article.author, systemImage: "person.fill")
                    Label(article.source, systemImage: "newspaper")
                    Label(article.publishedAt.relativeString, systemImage: "clock")
                    Spacer()
                    Label("\(article.points)", systemImage: "arrow.up")
                    Label("\(article.commentsCount)", systemImage: "text.bubble")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            .cardStyle()
        }
        .buttonStyle(.plain)
    }
}
