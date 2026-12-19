import Foundation
import FirebaseFirestore

protocol InsightReportsServicing {
    func sendReport(_ report: InsightReport, uid: String) async throws
}

/// Saves insight reports to the top-level `insight_reports` collection, so every user's reports can be read in one place.
final class InsightReportsService: InsightReportsServicing {
    /// Lazy so it resolves after `FirebaseApp.configure()` runs.
    private var db: Firestore { Firestore.firestore() }

    func sendReport(_ report: InsightReport, uid: String) async throws {
        var data: [String: Any] = [
            // Lets account deletion find this user's reports, and lets security rules check who wrote them.
            Constants.FirestorePaths.uidField: uid,
            "reminder": report.insight.reminder,
            "body": report.insight.body,
            "icon": report.insight.icon.rawValue,
            "reason": report.reason.rawValue,
            "created_at": FieldValue.serverTimestamp()
        ]
        if let note = report.note {
            data["note"] = note
        }
        // Lets reports be matched to the prompt wording that release shipped with.
        if let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String {
            data["app_version"] = appVersion
        }
        try await db.collection(Constants.FirestorePaths.insightReports).addDocument(data: data)
    }
}

#if DEBUG
final class PreviewInsightReportsService: InsightReportsServicing {
    func sendReport(_ report: InsightReport, uid: String) async throws {}
}
#endif
