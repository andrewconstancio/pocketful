import Foundation

enum DailyThoughtError: Error {
    /// The user already asked for the most new thoughts allowed today.
    case newThoughtLimitReached
}

protocol DailyThoughtServicing {
    func savedTodaysThought(uid: String) -> DailyThought?
    func pickTodaysThought(uid: String, insights: [SavedInsight]) async throws -> DailyThought
    func replaceTodaysThought(uid: String, insights: [SavedInsight]) async throws -> DailyThought
    func newThoughtsLeftToday(uid: String) -> Int
    func recordReflection(on savedInsight: SavedInsight, input: ReflectionInput, uid: String) async
    func personalContext(uid: String) -> PersonalContext
}

/// What the user reflected with, so a note can be made from it.
enum ReflectionInput {
    case text(String)

    /// A voice recording still saved on the device.
    case recording(URL)
}

/// Writes the user's daily thought with the on-device model once per day and keeps it on the device.
final class DailyThoughtService: DailyThoughtServicing {

    private let foundationModelService: FoundationModelServicing
    private let transcriptionService: TranscriptionServicing
    private let storage: ThoughtStorage

    /// How many shown thoughts to remember so new ones don't repeat them.
    private static let recentThoughtLimit = 30

    /// How many of those to show the model; it only sees a few thousand tokens.
    private static let recentThoughtsInPrompt = 10

    /// How many of the user's latest reflections to keep and show the model.
    private static let reflectionNoteLimit = 10

    /// How long to wait before rewriting what's been learned about the user.
    private static let learnedSummaryInterval: TimeInterval = 7 * 24 * 60 * 60

    /// How many summarized reflections the first learned summary waits for, so it isn't built from a single day.
    private static let notesForFirstLearnedSummary = 3

    /// Whether the user lets the model read what they wrote.
    private var isPersonalizing: Bool {
        UserDefaults.standard.personalizesWithUserText
    }

    init(foundationModelService: FoundationModelServicing, transcriptionService: TranscriptionServicing, storage: ThoughtStorage) {
        self.foundationModelService = foundationModelService
        self.transcriptionService = transcriptionService
        self.storage = storage
    }

    /// Today's thought if one was already picked today.
    func savedTodaysThought(uid: String) -> DailyThought? {
        let saved = storage.load(uid: uid)
        guard let thought = saved.todaysThought,
              let date = saved.todaysThoughtDate,
              Calendar.current.isDateInToday(date) else { return nil }
        return thought
    }

    /// Returns today's thought, writing a new one with the model if none was picked today.
    func pickTodaysThought(uid: String, insights: [SavedInsight]) async throws -> DailyThought {
        if let thought = savedTodaysThought(uid: uid) { return thought }
        return try await writeTodaysThought(uid: uid, insights: insights, newThoughtCount: 0)
    }

    /// Writes a different thought and saves it as today's, for when the user asks for a new one.
    func replaceTodaysThought(uid: String, insights: [SavedInsight]) async throws -> DailyThought {
        let usedToday = Constants.Limits.newThoughtsPerDay - newThoughtsLeftToday(uid: uid)
        guard usedToday < Constants.Limits.newThoughtsPerDay else { throw DailyThoughtError.newThoughtLimitReached }
        return try await writeTodaysThought(uid: uid, insights: insights, newThoughtCount: usedToday + 1)
    }

    /// How many more new thoughts the user can ask for today; the count starts over each day.
    func newThoughtsLeftToday(uid: String) -> Int {
        let saved = storage.load(uid: uid)
        guard let date = saved.todaysThoughtDate, Calendar.current.isDateInToday(date) else {
            return Constants.Limits.newThoughtsPerDay
        }
        return max(Constants.Limits.newThoughtsPerDay - (saved.newThoughtCount ?? 0), 0)
    }

    /// Saves the thought as today's along with `newThoughtCount`, how many new ones the user has asked for today.
    private func writeTodaysThought(uid: String, insights: [SavedInsight], newThoughtCount: Int) async throws -> DailyThought {
        var saved = storage.load(uid: uid)
        let context = Self.modelSafeContext(from: saved, isPersonalizing: isPersonalizing)
        // With personalizing off, insights the user wrote stay off the model too.
        let modelInsights = isPersonalizing ? insights : insights.filter { !$0.isUserWritten }
        guard !modelInsights.isEmpty else { throw FoundationModelError.emptyResponse }

        let thought = try await foundationModelService.generateDailyThought(
            from: modelInsights,
            reflections: context.reflections,
            learnedSummary: context.learnedSummary,
            avoiding: Array(saved.recentThoughtTexts.suffix(Self.recentThoughtsInPrompt))
        )
        // Rejects an exact repeat of a recent thought, since the model sometimes ignores the prompt.
        guard !saved.recentThoughtTexts.map(Self.normalized).contains(Self.normalized(thought.thought)) else {
            throw FoundationModelError.emptyResponse
        }

        saved = storage.load(uid: uid)
        saved.todaysThought = thought
        saved.todaysThoughtDate = .now
        saved.newThoughtCount = newThoughtCount
        saved.recentThoughtTexts = Array((saved.recentThoughtTexts + [thought.thought]).suffix(Self.recentThoughtLimit))
        try storage.save(saved, uid: uid)
        return thought
    }

    /// What the user has shared in reflections, safe to send to the model, for writing new insights that fit them.
    func personalContext(uid: String) -> PersonalContext {
        Self.modelSafeContext(from: storage.load(uid: uid), isPersonalizing: isPersonalizing)
    }

    /// With personalizing off, nothing the user wrote reaches the model: only which model-written insights they reflected on.
    private static func modelSafeContext(from saved: SavedThoughts, isPersonalizing: Bool) -> PersonalContext {
        guard !isPersonalizing else {
            return PersonalContext(learnedSummary: saved.learnedSummary, reflections: saved.reflectionNotes)
        }
        let reflections = saved.reflectionNotes
            .filter { $0.insightIsUserWritten != true }
            .map { ReflectionNote(insightReminder: $0.insightReminder) }
        return PersonalContext(learnedSummary: nil, reflections: reflections)
    }

    /// Notes which insight was reflected on, plus a short summary of what they said when personalizing is on, so the next thought is written with it in mind.
    func recordReflection(on savedInsight: SavedInsight, input: ReflectionInput, uid: String) async {
        // A user-written insight's reminder is the user's own words, so it's only noted when personalizing is on.
        guard isPersonalizing || !savedInsight.isUserWritten else { return }
        let reminder = savedInsight.insight.reminder

        var summary: GeneratedReflectionSummary?
        // A failed transcript or summary (an unsupported language, no Apple Intelligence, or the safety filter declining) still leaves a note of which insight it was.
        if isPersonalizing, let text = try? await text(from: input) {
            summary = try? await foundationModelService.summarizeReflection(text, insightReminder: reminder)
        }

        // Loaded after the model call, so a thought saved while it ran isn't overwritten.
        var saved = storage.load(uid: uid)
        let note = ReflectionNote(insightReminder: reminder, insightIsUserWritten: savedInsight.isUserWritten, summary: summary)
        saved.reflectionNotes = Array((saved.reflectionNotes + [note]).suffix(Self.reflectionNoteLimit))
        // Losing a note only makes future thoughts a little less personal, so it's not worth an alert.
        try? storage.save(saved, uid: uid)

        if isPersonalizing {
            await updateLearnedSummaryIfDue(uid: uid)
        }
    }

    /// Rewrites what's been learned about the user once a week, or sooner if unsummarized notes are about to be dropped.
    private func updateLearnedSummaryIfDue(uid: String) async {
        let saved = storage.load(uid: uid)
        let newNotes = Self.notesSinceLearnedSummary(in: saved)
        let summarizedNotes = newNotes.filter { $0.summary != nil }
        guard !summarizedNotes.isEmpty else { return }

        let isDue: Bool
        if newNotes.count >= Self.reflectionNoteLimit {
            // The next note pushes the oldest one out, so it's folded in now before it's lost.
            isDue = true
        } else if let lastUpdate = saved.learnedSummaryDate {
            isDue = Date.now.timeIntervalSince(lastUpdate) >= Self.learnedSummaryInterval
        } else {
            isDue = summarizedNotes.count >= Self.notesForFirstLearnedSummary
        }
        guard isDue else { return }

        // Taken before the model call, so a note saved while it runs counts as new next time.
        let startedAt = Date.now
        guard let learnedSummary = try? await foundationModelService.updateLearnedSummary(saved.learnedSummary, with: summarizedNotes) else { return }

        var updated = storage.load(uid: uid)
        updated.learnedSummary = learnedSummary
        updated.learnedSummaryDate = startedAt
        // A failed save just means the summary is rewritten again after the next reflection.
        try? storage.save(updated, uid: uid)
    }

    /// Notes made after the learned summary was last written. Notes saved before notes had dates only count when there's no summary yet.
    private static func notesSinceLearnedSummary(in saved: SavedThoughts) -> [ReflectionNote] {
        guard let lastUpdate = saved.learnedSummaryDate else { return saved.reflectionNotes }
        return saved.reflectionNotes.filter { note in
            guard let date = note.date else { return false }
            return date > lastUpdate
        }
    }

    private func text(from input: ReflectionInput) async throws -> String {
        switch input {
        case .text(let text):
            return text
        case .recording(let fileURL):
            return try await transcriptionService.transcribe(fileURL: fileURL)
        }
    }

    /// Lowercased with the ends trimmed, so small differences don't hide a repeat.
    private static func normalized(_ text: String) -> String {
        text.lowercased().trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
    }
}

#if DEBUG
/// A fake thought service so previews don't need Apple Intelligence.
final class PreviewDailyThoughtService: DailyThoughtServicing {
    func savedTodaysThought(uid: String) -> DailyThought? { nil }
    func pickTodaysThought(uid: String, insights: [SavedInsight]) async throws -> DailyThought { .preview }
    func replaceTodaysThought(uid: String, insights: [SavedInsight]) async throws -> DailyThought { .preview }
    func newThoughtsLeftToday(uid: String) -> Int { Constants.Limits.newThoughtsPerDay }
    func recordReflection(on savedInsight: SavedInsight, input: ReflectionInput, uid: String) async {}
    func personalContext(uid: String) -> PersonalContext { .empty }
}
#endif
