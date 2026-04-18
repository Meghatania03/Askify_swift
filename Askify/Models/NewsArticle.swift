//
//  NewsArticle.swift
//  Askify
//
//  Represents a single news item shown in the Top News feed.
//

import Foundation

enum NewsCategory: String, CaseIterable, Identifiable {
    case tech = "Tech"
    case general = "General"
    var id: String { rawValue }
}

struct NewsArticle: Identifiable, Hashable {
    let id: String
    let title: String
    let url: URL
    let author: String
    let source: String
    let publishedAt: Date
    let points: Int
    let commentsCount: Int
}
