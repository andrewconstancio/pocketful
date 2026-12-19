import Foundation
import FirebaseFirestore
import FirebaseStorage

protocol AccountDeletionServicing {
    func deleteAllData(uid: String) async throws
}

/// Deletes everything a user has stored: voice recordings in Cloud Storage, every Firestore doc under `users/{uid}`, their insight reports, and this device's copies.
///
/// Safe to run again after a failure, since anything already deleted is skipped.
final class AccountDeletionService: AccountDeletionServicing {
    /// Firestore allows at most 500 writes in one batch.
    private static let batchLimit = 500

    /// Lazy so they resolve after `FirebaseApp.configure()` runs.
    private var db: Firestore { Firestore.firestore() }
    private var storage: Storage { Storage.storage() }

    private let thoughtStorage: ThoughtStorage

    init(thoughtStorage: ThoughtStorage = ThoughtStorage()) {
        self.thoughtStorage = thoughtStorage
    }

    func deleteAllData(uid: String) async throws {
        let user = db.collection(Constants.FirestorePaths.users).document(uid)
        var documents: [DocumentReference] = []
        var reflectionIDs: [String] = []

        // Firestore doesn't delete a doc's subcollections with it, so every reflection is found and deleted one by one.
        for insight in try await user.collection(Constants.FirestorePaths.insights).getDocuments().documents {
            let reflections = try await insight.reference.collection(Constants.FirestorePaths.reflections).getDocuments().documents
            for reflection in reflections {
                if let audioPath = reflection.get("audio_path") as? String {
                    try await deleteFile(at: audioPath)
                }
                documents.append(reflection.reference)
                reflectionIDs.append(reflection.documentID)
            }
            documents.append(insight.reference)
        }

        let otherCollections = [
            Constants.FirestorePaths.journalEntries,
            Constants.FirestorePaths.savedThoughts,
            Constants.FirestorePaths.onboarding
        ]
        for collection in otherCollections {
            documents += try await user.collection(collection).getDocuments().documents.map(\.reference)
        }
        documents.append(user)
        // Reports live in their own top-level collection, so they're found by the uid saved on each one.
        documents += try await db.collection(Constants.FirestorePaths.insightReports)
            .whereField(Constants.FirestorePaths.uidField, isEqualTo: uid)
            .getDocuments()
            .documents.map(\.reference)
        try await deleteInBatches(documents)

        thoughtStorage.delete(uid: uid)
        for reflectionID in reflectionIDs {
            // Only voice reflections that were played have a downloaded copy, so a missing file is fine.
            try? FileManager.default.removeItem(at: ReflectionsService.cachedAudioURL(reflectionID: reflectionID))
        }
    }

    private func deleteInBatches(_ documents: [DocumentReference]) async throws {
        for start in stride(from: 0, to: documents.count, by: Self.batchLimit) {
            let batch = db.batch()
            for document in documents[start..<min(start + Self.batchLimit, documents.count)] {
                batch.deleteDocument(document)
            }
            try await batch.commit()
        }
    }

    /// A file that's already gone counts as deleted, so a retry after a failed attempt doesn't get stuck.
    private func deleteFile(at path: String) async throws {
        do {
            try await storage.reference(withPath: path).delete()
        } catch let error as NSError where error.domain == StorageErrorDomain && error.code == StorageErrorCode.objectNotFound.rawValue {
            return
        }
    }
}

#if DEBUG
final class PreviewAccountDeletionService: AccountDeletionServicing {
    func deleteAllData(uid: String) async throws {}
}
#endif
