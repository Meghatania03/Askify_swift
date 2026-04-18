//
//  VoteService.swift
//  Askify
//
//  Handles upvoting / downvoting via Firestore transactions.
//  Each vote is stored at /votes/{userId}_{targetId}.
//  The transaction reads the old vote, computes deltas, and updates
//  both the vote doc and the target's upvoteCount/downvoteCount.
//

import Foundation
import FirebaseFirestore

final class VoteService {
    static let shared = VoteService()
    private let db = Firestore.firestore()
    
    private init() {}
    
    // MARK: - Cast or Change a Vote
    
    /// Votes on a target (question or comment).
    /// - Parameters:
    ///   - userId: The current user's ID.
    ///   - target: What to vote on (.question or .comment with its questionId).
    ///   - value: 1 (upvote), -1 (downvote), or 0 (remove vote).
    ///
    /// Uses a Firestore transaction so the vote doc and the target's
    /// counts are updated atomically — no race conditions.
    func vote(userId: String, target: VoteTarget, value: Int) async throws {
        let voteId = "\(userId)_\(target.targetId)"
        let voteRef = db.collection("votes").document(voteId)
        
        // Determine the Firestore reference for the thing being voted on.
        let targetRef: DocumentReference
        switch target {
        case .question(let id):
            targetRef = db.collection("questions").document(id)
        case .comment(let id, let questionId):
            targetRef = db.collection("questions")
                .document(questionId)
                .collection("comments")
                .document(id)
        }
        
        let _ = try await db.runTransaction { (transaction, errorPointer) -> Any? in
            // 1. Read the existing vote (may not exist yet).
            let voteSnap: DocumentSnapshot
            do {
                voteSnap = try transaction.getDocument(voteRef)
            } catch {
                errorPointer?.pointee = error as NSError
                return nil
            }
            let oldValue = voteSnap.data()?["value"] as? Int ?? 0
            
            // If the user is casting the same vote they already have, nothing changes.
            if oldValue == value { return nil }
            
            // 2. Read the target's current counts.
            let targetSnap: DocumentSnapshot
            do {
                targetSnap = try transaction.getDocument(targetRef)
            } catch {
                errorPointer?.pointee = error as NSError
                return nil
            }
            var currentUp   = targetSnap.data()?["upvoteCount"] as? Int ?? 0
            var currentDown = targetSnap.data()?["downvoteCount"] as? Int ?? 0
            
            // 3. Remove the effect of the old vote.
            if oldValue == 1  { currentUp -= 1 }
            if oldValue == -1 { currentDown -= 1 }
            
            // 4. Apply the new vote.
            if value == 1  { currentUp += 1 }
            if value == -1 { currentDown += 1 }
            
            // 5. Write back the counts.
            transaction.updateData([
                "upvoteCount": currentUp,
                "downvoteCount": currentDown
            ], forDocument: targetRef)
            
            // 6. Write or delete the vote document.
            if value == 0 {
                transaction.deleteDocument(voteRef)
            } else {
                let voteData: [String: Any] = [
                    "userId": userId,
                    "targetId": target.targetId,
                    "targetType": target.targetTypeString,
                    "value": value,
                    "createdAt": FieldValue.serverTimestamp()
                ]
                transaction.setData(voteData, forDocument: voteRef)
            }
            
            return nil
        }
    }
    
    // MARK: - Batch-Fetch Votes for Visible Items
    
    /// Fetches the current user's votes for a list of target IDs.
    /// Returns a dictionary mapping targetId → vote value (1 or -1).
    /// Firestore `whereField(in:)` is limited to 30 items, so we chunk.
    func fetchVotes(userId: String, targetIds: [String]) async throws -> [String: Int] {
        guard !targetIds.isEmpty else { return [:] }
        
        var result: [String: Int] = [:]
        
        // Process in chunks of 30 (Firestore "in" query limit).
        for chunk in targetIds.chunked(into: 30) {
            let voteIds = chunk.map { "\(userId)_\($0)" }
            let snapshot = try await db.collection("votes")
                .whereField(FieldPath.documentID(), in: voteIds)
                .getDocuments()
            
            for doc in snapshot.documents {
                let data = doc.data()
                if let targetId = data["targetId"] as? String,
                   let value = data["value"] as? Int {
                    result[targetId] = value
                }
            }
        }
        
        return result
    }
}
