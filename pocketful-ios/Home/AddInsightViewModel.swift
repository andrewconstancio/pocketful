import SwiftUI

/// The view model for the "add your own insight" sheet: holds the form and saves or generates insights.
@Observable
final class AddInsightViewModel {

    // The reminder field wraps onto more lines, so Return would add a line break; this drops it to keep it a single phrase.
    var reminder = "" {
        didSet { if reminder.contains("\n") { reminder.replace("\n", with: "") } }
    }
    var insightBody = ""
    var icon: InsightIcon = .sparkles

    /// True while the save is in flight, to block double taps.
    private(set) var isSaving = false

    /// True while the AI is writing an insight.
    private(set) var isGenerating = false

    /// An alert to present to the user.
    var activeAlert: AppAlert?

    private let authService: AuthServicing
    private let foundationModelService: FoundationModelServicing
    private let insightsService: InsightsServicing

    /// Reads what the user has shared in reflections, so new insights can build on it.
    private let dailyThoughtService: DailyThoughtServicing

    /// Reads the saved onboarding answers that AI insights are based on.
    private let userService: UserServicing

    /// The insights the user already has, so the new one sorts last and the AI avoids repeats.
    private let existingInsights: [SavedInsight]

    /// Called after a successful save so Home can show the new insight.
    private let onInsightSaved: (SavedInsight) -> Void

    /// Cached after the first fetch so generating again doesn't re-read Firestore.
    private var onboardingAnswers: OnboardingAnswers?

    /// Every insight the AI wrote in this sheet, so tapping generate again gives something new; the last one is what's in the form.
    private var generatedInsights: [Insight] = []

    /// How many times to ask the model for a reminder unlike the ones the user already has before giving up.
    private static let maxGenerationAttempts = 5

    /// True unless the form still holds exactly what the AI wrote, since any edit puts the user's own words in it.
    private var isUserWritten: Bool {
        guard let generatedInsight = generatedInsights.last else { return true }
        return trimmed(reminder) != trimmed(generatedInsight.reminder)
            || trimmed(insightBody) != trimmed(generatedInsight.body)
    }

    /// How many insights the user already has, for the "5 / 8" indicator.
    var insightCount: Int { existingInsights.count }

    /// True once the user already has the most insights allowed.
    var hasReachedInsightLimit: Bool {
        insightCount >= Constants.Limits.maxInsights
    }

    /// Reminder and body are both required, and the user must have room for another insight.
    var canSave: Bool {
        !trimmed(reminder).isEmpty && !trimmed(insightBody).isEmpty && !isSaving && !isGenerating && !hasReachedInsightLimit
    }

    init(
        authService: AuthServicing,
        foundationModelService: FoundationModelServicing,
        insightsService: InsightsServicing,
        dailyThoughtService: DailyThoughtServicing,
        userService: UserServicing,
        existingInsights: [SavedInsight],
        onInsightSaved: @escaping (SavedInsight) -> Void
    ) {
        self.authService = authService
        self.foundationModelService = foundationModelService
        self.insightsService = insightsService
        self.dailyThoughtService = dailyThoughtService
        self.userService = userService
        self.existingInsights = existingInsights
        self.onInsightSaved = onInsightSaved
    }

    /// Asks the on-device AI for an insight from the onboarding answers and puts it into the form, replacing anything typed.
    func generateInsight() async {
        guard let uid = authService.currentUserId else {
            activeAlert = AlertContext.unknownError
            return
        }
        isGenerating = true
        defer { isGenerating = false }

        do {
            if onboardingAnswers == nil {
                onboardingAnswers = try await userService.fetchOnboardingAnswers(uid: uid)
            }
            guard let onboardingAnswers else {
                activeAlert = AlertContext.customError("We couldn't find your onboarding answers to base an insight on.")
                return
            }
            let context = dailyThoughtService.personalContext(uid: uid)
            guard let insight = try await generateNewInsight(from: onboardingAnswers, context: context) else {
                activeAlert = AlertContext.customError("We couldn't come up with a new insight right now. Try again, or write your own.")
                return
            }
            generatedInsights.append(insight)
            reminder = insight.reminder
            insightBody = insight.body
            icon = insight.icon
            HapticManager.shared.triggerNotification(type: .success)
        } catch FoundationModelError.modelUnavailable {
            activeAlert = AlertContext.customError("Turn on Apple Intelligence in Settings to generate insights.")
        } catch {
            activeAlert = AlertContext.customError("We couldn't write an insight right now. Please try again.")
        }
    }

    /// Asks the model until its insight doesn't repeat one the user already has and its body doesn't talk about their choices (both checked on the device).
    /// After `maxGenerationAttempts` tries it settles for the first new reminder even if its body talks about their choices, or returns nil if every reminder was a repeat.
    private func generateNewInsight(from answers: OnboardingAnswers, context: PersonalContext) async throws -> Insight? {
        let takenInsights = existingInsights.map(\.insight) + generatedInsights
        // Insights the user wrote are left out, so their own words never reach the model.
        var avoided = existingInsights.filter { !$0.isUserWritten }.map(\.insight) + generatedInsights
        var fallback: Insight?

        for _ in 0..<Self.maxGenerationAttempts {
            let insight = try await foundationModelService.generateInsight(from: answers, avoiding: avoided, focusingOn: nil, context: context)
            if takenInsights.contains(where: insight.repeats) {
                // The repeat was written by the model, so it's safe to show it back and steer the next try away from it.
                avoided.append(insight)
                continue
            }
            if !insight.mentionsAnswers { return insight }
            fallback = fallback ?? insight
        }
        return fallback
    }

    /// Saves the form to Firestore; returns true if it worked, so the sheet knows to close.
    func saveInsight() async -> Bool {
        guard !hasReachedInsightLimit else {
            activeAlert = AppAlert(
                title: "Insight limit reached",
                message: "You can have up to \(Constants.Limits.maxInsights) insights."
            )
            return false
        }
        guard canSave else { return false }
        guard let uid = authService.currentUserId else {
            activeAlert = AlertContext.unknownError
            return false
        }
        isSaving = true
        defer { isSaving = false }

        let insight = Insight(
            reminder: trimmed(reminder),
            body: trimmed(insightBody),
            icon: icon
        )

        do {
            let savedInsight = try await insightsService.addInsight(insight, isUserWritten: isUserWritten, uid: uid)
            onInsightSaved(savedInsight)
            HapticManager.shared.triggerNotification(type: .success)
            return true
        } catch {
            activeAlert = AlertContext.customError("We couldn't save your insight. Check your connection and try again.")
            return false
        }
    }

    private func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
