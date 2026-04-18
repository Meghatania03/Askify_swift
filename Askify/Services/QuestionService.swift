//
//  QuestionService.swift
//  Askify
//
//  Firestore operations for /questions. Supports paginated fetching,
//  creation, updating, and deletion.
//

import Foundation
import FirebaseFirestore

final class QuestionService {
    static let shared = QuestionService()
    private let db = Firestore.firestore()
    private var questionsRef: CollectionReference { db.collection("questions") }
    
    private init() {}
    
    // MARK: - Paginated Fetch
    
    /// Fetches a page of questions ordered by createdAt (newest first).
    /// Returns the questions and the last document snapshot for cursor-based pagination.
    func fetchQuestions(
        limit: Int = 20,
        after lastDocument: DocumentSnapshot? = nil
    ) async throws -> ([Question], DocumentSnapshot?) {
        var query: Query = questionsRef
            .order(by: "createdAt", descending: true)
            .limit(to: limit)
        
        if let lastDocument {
            query = query.start(afterDocument: lastDocument)
        }
        
        let snapshot = try await query.getDocuments()
        let questions = snapshot.documents.compactMap { doc in
            try? doc.data(as: Question.self)
        }
        return (questions, snapshot.documents.last)
    }
    
    /// Fetches questions sorted by upvoteCount descending (for "Top" sort).
    func fetchTopQuestions(
        limit: Int = 20,
        after lastDocument: DocumentSnapshot? = nil
    ) async throws -> ([Question], DocumentSnapshot?) {
        var query: Query = questionsRef
            .order(by: "upvoteCount", descending: true)
            .limit(to: limit)
        
        if let lastDocument {
            query = query.start(afterDocument: lastDocument)
        }
        
        let snapshot = try await query.getDocuments()
        let questions = snapshot.documents.compactMap { doc in
            try? doc.data(as: Question.self)
        }
        return (questions, snapshot.documents.last)
    }
    
    /// Fetches questions by a specific user.
    func fetchQuestions(byAuthor authorId: String) async throws -> [Question] {
        let snapshot = try await questionsRef
            .whereField("authorId", isEqualTo: authorId)
            .getDocuments()

        let questions = snapshot.documents.compactMap { try? $0.data(as: Question.self) }
        return questions.sorted { $0.createdAt > $1.createdAt }
    }

    /// Fetches questions containing a specific tag.
    func fetchQuestions(withTag tag: String) async throws -> [Question] {
        let normalized = tag.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !normalized.isEmpty else { return [] }

        let snapshot = try await questionsRef
            .whereField("tags", arrayContains: normalized)
            .getDocuments()

        let questions = snapshot.documents.compactMap { try? $0.data(as: Question.self) }
        return questions.sorted { $0.createdAt > $1.createdAt }
    }

    /// Fetches newest questions from the users that `userId` follows.
    /// Firestore `in` queries support up to 10 values, so we chunk IDs.
    func fetchQuestionsFromFollowing(userId: String, limit: Int = 50) async throws -> [Question] {
        let followingSnapshot = try await db.collection("users")
            .document(userId)
            .collection("following")
            .getDocuments()

        let authorIds = followingSnapshot.documents.map { $0.documentID }
        guard !authorIds.isEmpty else { return [] }

        var allQuestions: [Question] = []
        let chunks = stride(from: 0, to: authorIds.count, by: 10).map {
            Array(authorIds[$0..<min($0 + 10, authorIds.count)])
        }

        for ids in chunks {
            let snapshot = try await questionsRef
                .whereField("authorId", in: ids)
                .limit(to: limit)
                .getDocuments()
            allQuestions.append(contentsOf: snapshot.documents.compactMap { try? $0.data(as: Question.self) })
        }

        return allQuestions
            .sorted { $0.createdAt > $1.createdAt }
            .prefix(limit)
            .map { $0 }
    }
    
    // MARK: - Single Fetch
    
    func fetchQuestion(id: String) async throws -> Question? {
        let doc = try await questionsRef.document(id).getDocument()
        return try? doc.data(as: Question.self)
    }
    
    // MARK: - Create
    
    func createQuestion(_ question: Question) async throws -> String {
        let ref = try questionsRef.addDocument(from: question)
        return ref.documentID
    }
    
    // MARK: - Update
    
    func updateQuestion(id: String, title: String, body: String, tags: [String]) async throws {
        try await questionsRef.document(id).updateData([
            "title": title,
            "body": body,
            "tags": tags,
            "updatedAt": Date()
        ])
    }
    
    // MARK: - Delete
    
    /// Deletes a question and all its comments (subcollection).
    /// NOTE: A Cloud Function would be better at scale for cascading deletes.
    func deleteQuestion(id: String) async throws {
        // First, delete all comments in the subcollection
        let commentsSnapshot = try await questionsRef
            .document(id)
            .collection("comments")
            .getDocuments()
        
        let batch = db.batch()
        for doc in commentsSnapshot.documents {
            batch.deleteDocument(doc.reference)
        }
        // Then delete the question itself
        batch.deleteDocument(questionsRef.document(id))
        try await batch.commit()
    }
}
