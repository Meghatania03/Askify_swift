//
//  NewsService.swift
//  Askify
//
//  Fetches top news from a free public API and maps JSON into NewsArticle.
//

import Foundation

final class NewsService {
    static let shared = NewsService()

    private let session: URLSession
    private let decoder: JSONDecoder

    private init(session: URLSession = .shared) {
        self.session = session

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let value = try container.decode(String.self)

            let iso = ISO8601DateFormatter()
            iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let date = iso.date(from: value) {
                return date
            }

            let fallback = ISO8601DateFormatter()
            fallback.formatOptions = [.withInternetDateTime]
            if let date = fallback.date(from: value) {
                return date
            }

            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Invalid ISO8601 date: \(value)")
        }
        self.decoder = decoder
    }

    func fetchTopNews(category: NewsCategory, limit: Int = 20) async throws -> [NewsArticle] {
        switch category {
        case .tech:
            return try await fetchTopTechNews(limit: limit)
        case .general:
            return try await fetchTopGeneralNews(limit: limit)
        }
    }

    private func fetchTopTechNews(limit: Int) async throws -> [NewsArticle] {
        guard let url = URL(string: "https://hn.algolia.com/api/v1/search?tags=front_page") else {
            throw URLError(.badURL)
        }

        let (data, response) = try await session.data(from: url)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }

        let decoded = try decoder.decode(HNResponse.self, from: data)

        return decoded.hits
            .compactMap { hit in
                guard let title = hit.title?.trimmingCharacters(in: .whitespacesAndNewlines),
                      !title.isEmpty,
                      let rawURL = hit.url,
                      let link = URL(string: rawURL) else {
                    return nil
                }

                return NewsArticle(
                    id: "hn_\(hit.objectID)",
                    title: title,
                    url: link,
                    author: hit.author,
                    source: "Hacker News",
                    publishedAt: hit.createdAt,
                    points: hit.points ?? 0,
                    commentsCount: hit.numComments ?? 0
                )
            }
            .prefix(limit)
            .map { $0 }
    }

    private func fetchTopGeneralNews(limit: Int) async throws -> [NewsArticle] {
        guard let url = URL(string: "https://www.reddit.com/r/worldnews/top.json?t=day&limit=\(limit)") else {
            throw URLError(.badURL)
        }

        var request = URLRequest(url: url)
        request.setValue("Askify/1.0", forHTTPHeaderField: "User-Agent")

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }

        let decoded = try JSONDecoder().decode(RedditResponse.self, from: data)

        return decoded.data.children.compactMap { child in
            let post = child.data
            guard let link = URL(string: post.url) else { return nil }

            return NewsArticle(
                id: "reddit_\(post.id)",
                title: post.title,
                url: link,
                author: post.author,
                source: "Reddit World News",
                publishedAt: Date(timeIntervalSince1970: post.createdUTC),
                points: post.score,
                commentsCount: post.numComments
            )
        }
    }
}

private struct HNResponse: Codable {
    let hits: [HNHit]
}

private struct HNHit: Codable {
    let objectID: String
    let title: String?
    let url: String?
    let author: String
    let createdAt: Date
    let points: Int?
    let numComments: Int?

    enum CodingKeys: String, CodingKey {
        case objectID
        case title
        case url
        case author
        case createdAt = "created_at"
        case points
        case numComments = "num_comments"
    }
}

private struct RedditResponse: Codable {
    let data: RedditListing
}

private struct RedditListing: Codable {
    let children: [RedditChild]
}

private struct RedditChild: Codable {
    let data: RedditPost
}

private struct RedditPost: Codable {
    let id: String
    let title: String
    let url: String
    let author: String
    let score: Int
    let numComments: Int
    let createdUTC: TimeInterval

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case url
        case author
        case score
        case numComments = "num_comments"
        case createdUTC = "created_utc"
    }
}
