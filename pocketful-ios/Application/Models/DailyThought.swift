import Foundation
import FoundationModels

/// One day's thought, written from the user's insights.
struct DailyThought: Codable, Equatable {
    let thought: String

    /// The Firestore IDs of the insights this thought was written from.
    let relatedInsightIDs: [String]
}

/// One thought as the model writes it; it names an insight by its number in the prompt, since the model can't know Firestore IDs.
@Generable
struct GeneratedThought {
    // First, so the model picks the insight before writing about it.
    @Guide(description: "The number of the insight this thought builds on, from the numbered list of insights.")
    let insightNumber: Int

    @Guide(description: "One short, original sentence under 25 words of gentle encouragement that the user can carry through their day. Not a famous quote.")
    let thought: String
}

/// A short note about one reflection, kept only on the device so future thoughts can build on it.
struct ReflectionNote: Codable, Equatable {
    /// The reminder of the insight they reflected on, like "Slow down".
    let insightReminder: String

    /// True when the user wrote that insight themselves; optional so notes saved before it existed still load.
    var insightIsUserWritten: Bool?

    /// When the reflection was noted; optional so notes saved before it existed still load.
    var date: Date?

    // The fields below come from `GeneratedReflectionSummary`. They're `nil` for voice reflections,
    // when personalizing is off, when the model couldn't summarize it, and in notes saved before they existed.
    var summary: String?
    var mood: ReflectionMood?
    var theme: ReflectionTheme?
    var whatHelped: String?

    init(insightReminder: String, insightIsUserWritten: Bool = false, summary: GeneratedReflectionSummary? = nil) {
        self.insightReminder = insightReminder
        self.insightIsUserWritten = insightIsUserWritten
        self.date = .now
        self.summary = summary?.summary
        self.mood = summary?.mood
        self.theme = summary?.theme
        self.whatHelped = summary.map(\.whatHelped).flatMap { $0.isEmpty ? nil : $0 }
    }
}

/// What the user has shared in their reflections, so new insights can build on it.
struct PersonalContext {
    let learnedSummary: String?
    let reflections: [ReflectionNote]

    /// No reflections yet, like during onboarding.
    static let empty = PersonalContext(learnedSummary: nil, reflections: [])
}

/// A few sentences about the patterns in the user's reflections over time, rewritten every week or so.
@Generable
struct GeneratedLearnedSummary {
    @Guide(description: "Two to four short sentences, under 70 words total, about the user as 'they': what tends to weigh on them, what helps them, and what they care about. Patterns only, no single-day details.")
    let summary: String
}

/// What the model pulls out of one typed reflection, so many reflections fit in the model's small context.
@Generable
struct GeneratedReflectionSummary {
    @Guide(description: "One short sentence, under 20 words, describing what the user shared, written about them as 'they'. No quotes from their text.")
    let summary: String

    @Guide(description: "The feeling that best fits the reflection.")
    let mood: ReflectionMood

    @Guide(description: "The part of life the reflection is mostly about.")
    let theme: ReflectionTheme

    @Guide(description: "A few words naming something they said helped them, like 'a walk after lunch'. Empty if they didn't mention anything.")
    let whatHelped: String
}

@Generable
enum ReflectionMood: String, Codable {
    case calm, hopeful, grateful, proud, tired, stressed, low, mixed
}

@Generable
enum ReflectionTheme: String, Codable {
    case work, relationships, family, sleep, health, selfCare, growth, other
}

#if DEBUG
extension DailyThought {
    /// A sample thought for previews.
    static let preview = DailyThought(
        thought: "Make room for the things that make you feel alive, not just the things that keep you busy.",
        relatedInsightIDs: []
    )
}
#endif
