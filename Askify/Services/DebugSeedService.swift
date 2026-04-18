//
//  DebugSeedService.swift
//  Askify
//
//  Seeds demo users, questions, comments, and votes for local testing.
//  Uses a secondary Firebase app/auth instance so the current session stays intact.
//

import Foundation
import FirebaseCore
import FirebaseAuth
import FirebaseFirestore

#if DEBUG

final class DebugSeedService {
    static let shared = DebugSeedService()

    private let appName = "AskifyDebugSeeder"
    private let defaultPassword = "Askify123!"

    private init() {}

    struct SeedUser {
        let email: String
        let username: String
    }

    func seedDemoData() async throws {
        let users: [SeedUser] = [
            .init(email: "alex.seed@askify.dev", username: "alex_seed"),
            .init(email: "riley.seed@askify.dev", username: "riley_seed"),
            .init(email: "sam.seed@askify.dev", username: "sam_seed")
        ]

        let (auth, db) = try makeSecondaryClients()
        defer {
            try? auth.signOut()
        }

        var createdUsers: [(uid: String, username: String)] = []

        for user in users {
            let firebaseUser = try await signInOrCreate(auth: auth, email: user.email, password: defaultPassword)
            try await ensureUserDocument(db: db, uid: firebaseUser.uid, email: user.email, username: user.username)
            createdUsers.append((uid: firebaseUser.uid, username: user.username))
        }

        var allQuestionIds: [String] = []

        for (index, user) in createdUsers.enumerated() {
            let account = users[index]
            let _ = try await signInOrCreate(auth: auth, email: account.email, password: defaultPassword)
            let questionIds = try await ensureSeedQuestions(db: db, authorId: user.uid, authorUsername: user.username)
            allQuestionIds.append(contentsOf: questionIds)
        }

        guard !allQuestionIds.isEmpty else { return }

        // Add one top-level comment per seeded question by a non-author user.
        for (idx, questionId) in allQuestionIds.enumerated() {
            guard let question = try await fetchQuestion(db: db, questionId: questionId) else { continue }

            let commenter = createdUsers[(idx + 1) % createdUsers.count]
            let commenterEmail = users[(idx + 1) % users.count].email
            let _ = try await signInOrCreate(auth: auth, email: commenterEmail, password: defaultPassword)

            try await addComment(
                db: db,
                questionId: questionId,
                authorId: commenter.uid,
                authorUsername: commenter.username,
                body: "[Seed] I think this is a great question. Here is a sample answer."
            )

            // Add one upvote and one downvote from two different users.
            let upvoter = createdUsers[(idx + 1) % createdUsers.count]
            let upvoterEmail = users[(idx + 1) % users.count].email
            let _ = try await signInOrCreate(auth: auth, email: upvoterEmail, password: defaultPassword)
            try await applyVote(db: db, userId: upvoter.uid, targetQuestionId: questionId, value: 1)

            let downvoter = createdUsers[(idx + 2) % createdUsers.count]
            let downvoterEmail = users[(idx + 2) % users.count].email
            let _ = try await signInOrCreate(auth: auth, email: downvoterEmail, password: defaultPassword)
            try await applyVote(db: db, userId: downvoter.uid, targetQuestionId: questionId, value: -1)

            // Keep local variable used to avoid warning if code changes around it.
            _ = question
        }
    }

    private func makeSecondaryClients() throws -> (Auth, Firestore) {
        if let existingApp = FirebaseApp.app(name: appName) {
            return (Auth.auth(app: existingApp), Firestore.firestore(app: existingApp))
        }

        guard let options = FirebaseApp.app()?.options ?? FirebaseOptions.defaultOptions() else {
            throw NSError(domain: "DebugSeedService", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "Unable to find Firebase options. Check GoogleService-Info.plist setup."
            ])
        }

        FirebaseApp.configure(name: appName, options: options)

        guard let newApp = FirebaseApp.app(name: appName) else {
            throw NSError(domain: "DebugSeedService", code: 2, userInfo: [
                NSLocalizedDescriptionKey: "Failed to initialize secondary Firebase app."
            ])
        }

        return (Auth.auth(app: newApp), Firestore.firestore(app: newApp))
    }

    private func signInOrCreate(auth: Auth, email: String, password: String) async throws -> FirebaseAuth.User {
        do {
            let result = try await auth.signIn(withEmail: email, password: password)
            return result.user
        } catch {
            let nsError = error as NSError
            let authCode = AuthErrorCode(rawValue: nsError.code)

            if authCode == .userNotFound || authCode == .invalidCredential {
                let result = try await auth.createUser(withEmail: email, password: password)
                return result.user
            }

            throw error
        }
    }

    private func ensureUserDocument(db: Firestore, uid: String, email: String, username: String) async throws {
        let ref = db.collection("users").document(uid)
        let snap = try await ref.getDocument()

        if snap.exists { return }

        try await ref.setData([
            "email": email,
            "username": username,
            "createdAt": Timestamp(date: Date()),
            "karma": 0
        ])
    }

    private func ensureSeedQuestions(db: Firestore, authorId: String, authorUsername: String) async throws -> [String] {
        let snapshot = try await db.collection("questions")
            .whereField("authorId", isEqualTo: authorId)
            .getDocuments()

        let existingSeedDocs = snapshot.documents.filter {
            (($0.data()["title"] as? String) ?? "").hasPrefix("[Seed]")
        }

        if existingSeedDocs.count >= 2 {
            return existingSeedDocs.compactMap { $0.documentID }
        }

        var ids: [String] = existingSeedDocs.map { $0.documentID }

        let templates: [(String, String, [String])] = [
            (
                "[Seed] How do I structure Firestore for nested comments?",
                "I am building a threaded discussion app. What is a clean collection/subcollection strategy?",
                ["firebase", "firestore", "ios"]
            ),
            (
                "[Seed] Best way to keep feed sorting fast?",
                "I need New, Top, and Hot sorting. Which fields should be denormalized on the question document?",
                ["swift", "performance", "architecture"]
            )
        ]

        for template in templates where ids.count < 2 {
            let ref = db.collection("questions").document()
            try await ref.setData([
                "authorId": authorId,
                "authorUsername": authorUsername,
                "title": template.0,
                "body": template.1,
                "createdAt": Timestamp(date: Date()),
                "updatedAt": NSNull(),
                "upvoteCount": 0,
                "downvoteCount": 0,
                "commentCount": 0,
                "tags": template.2
            ])
            ids.append(ref.documentID)
        }

        return ids
    }

    private func fetchQuestion(db: Firestore, questionId: String) async throws -> [String: Any]? {
        let snap = try await db.collection("questions").document(questionId).getDocument()
        return snap.data()
    }

    private func addComment(
        db: Firestore,
        questionId: String,
        authorId: String,
        authorUsername: String,
        body: String
    ) async throws {
        // Avoid creating duplicates every time seeding runs.
        let existing = try await db.collection("questions")
            .document(questionId)
            .collection("comments")
            .whereField("authorId", isEqualTo: authorId)
            .whereField("body", isEqualTo: body)
            .limit(to: 1)
            .getDocuments()

        if !existing.documents.isEmpty { return }

        let questionRef = db.collection("questions").document(questionId)
        let commentRef = questionRef.collection("comments").document()
        let mirrorRef = db.collection("users").document(authorId).collection("comments").document(commentRef.documentID)

        let payload: [String: Any] = [
            "id": commentRef.documentID,
            "questionId": questionId,
            "parentCommentId": NSNull(),
            "authorId": authorId,
            "authorUsername": authorUsername,
            "body": body,
            "createdAt": Timestamp(date: Date()),
            "updatedAt": NSNull(),
            "upvoteCount": 0,
            "downvoteCount": 0,
            "depth": 0
        ]

        let batch = db.batch()
        batch.setData(payload, forDocument: commentRef)
        batch.setData(payload, forDocument: mirrorRef)
        batch.updateData(["commentCount": FieldValue.increment(Int64(1))], forDocument: questionRef)
        try await batch.commit()
    }

    private func applyVote(db: Firestore, userId: String, targetQuestionId: String, value: Int) async throws {
        let voteId = "\(userId)_\(targetQuestionId)"
        let voteRef = db.collection("votes").document(voteId)
        let questionRef = db.collection("questions").document(targetQuestionId)

        let _ = try await db.runTransaction { transaction, errorPointer -> Any? in
            do {
                let voteSnap = try transaction.getDocument(voteRef)
                let questionSnap = try transaction.getDocument(questionRef)

                let oldValue = voteSnap.data()?["value"] as? Int ?? 0
                var up = questionSnap.data()?["upvoteCount"] as? Int ?? 0
                var down = questionSnap.data()?["downvoteCount"] as? Int ?? 0

                if oldValue == 1 { up -= 1 }
                if oldValue == -1 { down -= 1 }
                if value == 1 { up += 1 }
                if value == -1 { down += 1 }

                transaction.updateData([
                    "upvoteCount": up,
                    "downvoteCount": down
                ], forDocument: questionRef)

                if value == 0 {
                    transaction.deleteDocument(voteRef)
                } else {
                    transaction.setData([
                        "userId": userId,
                        "targetId": targetQuestionId,
                        "targetType": "question",
                        "value": value,
                        "createdAt": FieldValue.serverTimestamp()
                    ], forDocument: voteRef)
                }
            } catch {
                errorPointer?.pointee = error as NSError
            }

            return nil
        }
    }
}

#endif
