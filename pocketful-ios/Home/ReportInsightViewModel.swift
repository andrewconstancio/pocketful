import SwiftUI

/// The view model for the "report this insight" sheet: holds the chosen reason and note, and sends the report.
@Observable
final class ReportInsightViewModel {

    /// The most characters the note can hold, so reports stay short.
    static let noteCharacterLimit = 300

    var reason: InsightReportReason?

    var note = "" {
        didSet {
            if note.count > Self.noteCharacterLimit {
                note = String(note.prefix(Self.noteCharacterLimit))
            }
        }
    }

    /// True while the report is being sent, to block double taps.
    private(set) var isSending = false

    /// True once the report is saved, so the sheet can say thanks.
    private(set) var hasSent = false

    /// An alert to present to the user.
    var activeAlert: AppAlert?

    /// The insight being reported, shown at the top of the sheet.
    let insight: Insight

    /// Called once the report is saved, so onboarding can swap the insight for a new one.
    private let onReportSent: () -> Void

    private let authService: AuthServicing
    private let insightReportsService: InsightReportsServicing

    /// A reason is required; the note is optional.
    var canSend: Bool {
        reason != nil && !isSending
    }

    init(
        insight: Insight,
        authService: AuthServicing,
        insightReportsService: InsightReportsServicing,
        onReportSent: @escaping () -> Void
    ) {
        self.insight = insight
        self.onReportSent = onReportSent
        self.authService = authService
        self.insightReportsService = insightReportsService
    }

    /// Saves the report to Firestore and switches the sheet to its thank-you message.
    func sendReport() async {
        guard let reason, !isSending else { return }
        guard let uid = authService.currentUserId else {
            activeAlert = AlertContext.unknownError
            return
        }
        isSending = true
        defer { isSending = false }

        let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
        let report = InsightReport(
            insight: insight,
            reason: reason,
            note: trimmedNote.isEmpty ? nil : trimmedNote
        )
        do {
            try await insightReportsService.sendReport(report, uid: uid)
            hasSent = true
            onReportSent()
            HapticManager.shared.triggerNotification(type: .success)
        } catch {
            activeAlert = AlertContext.customError("We couldn't send your report. Check your connection and try again.")
        }
    }
}
