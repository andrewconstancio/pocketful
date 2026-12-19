import SwiftUI

/// The onboarding view model.
@Observable
final class OnBoardingViewModel {

    /// The most answers the user can pick on a multi-select question, ranked 1 to this number.
    static let maxSelections = 3

    /// The most times the user can regenerate each insight.
    static let maxRegenerationsPerInsight = 2

    /// How many times to ask the model for an insight unlike the ones already shown before giving up.
    private static let maxGenerationAttempts = 5

    /// The most characters the user can type for what they want from Pocketful, so it fits the model's small context.
    static let ownWordsCharacterLimit = 200

    /// What the user hopes to get more of, from the life goals page, most important first.
    private(set) var selectedLifeGoals: [LifeGoal] = []
    
    /// The selected stress level for the user.
    private(set) var selectedStressLevel: StressLevel?
    
    /// What's challenging the user, most important first.
    private(set) var selectedChallengeAreas: [ChallengeArea] = []

    /// What helps the user feel their best, most important first.
    private(set) var selectedHelpsBest: [HelpsBest] = []

    /// The times of day the user would like a check-in; not sent to the model.
    private(set) var selectedCheckInTimes: Set<CheckInTime> = []

    /// True when the user picked "No check-ins for now", which clears any times.
    private(set) var wantsNoCheckIns = false

    /// The name the user wants to be called.
    var nameText = ""

    /// What the user hopes to get from Pocketful, in their own words; optional.
    var ownWordsText = "" {
        didSet {
            if ownWordsText.count > Self.ownWordsCharacterLimit {
                ownWordsText = String(ownWordsText.prefix(Self.ownWordsCharacterLimit))
            }
        }
    }

    /// The question the questions screen is showing.
    private(set) var currentQuestion: OnboardingQuestion = .getToKnow

    /// The insights made from the answers, or `nil` until they're ready.
    private(set) var insights: OnboardingInsights?

    /// The position of the insight being rewritten, or `nil` when none is.
    private(set) var regeneratingInsightIndex: Int?

    /// How many times each insight has been regenerated, keyed by its position in the list.
    private var regenerationCounts: [Int: Int] = [:]

    /// Insights the user regenerated away, so a later regenerate doesn't bring one back.
    private var replacedInsights: [Insight] = []

    /// True while the Finish save is in flight, to block double taps.
    private(set) var isCompletingOnboarding = false

    /// An alert to present to the user.
    var activeAlert: AppAlert?
    
    /// The auth service for this app.
    private let authService: AuthServicing
    
    private let foundationModelService: FoundationModelServicing

    /// Reads and writes the user's Firestore doc.
    private let userService: UserServicing

    /// The name with leading and trailing spaces removed.
    private var trimmedName: String {
        nameText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// The user's own words with leading and trailing spaces removed, or `nil` if they left it empty.
    private var trimmedOwnWords: String? {
        let trimmed = ownWordsText.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    /// True on an optional question the user left empty, so the button can say Skip.
    var isSkippingCurrentQuestion: Bool {
        currentQuestion == .ownWords && trimmedOwnWords == nil
    }

    /// Whether the current question is answered, so Next can be tapped.
    var canContinue: Bool {
        switch currentQuestion {
        case .getToKnow: true
        case .name: !trimmedName.isEmpty
        case .lifeGoals: !selectedLifeGoals.isEmpty
        case .stressLevel: selectedStressLevel != nil
        case .challengingMost: !selectedChallengeAreas.isEmpty
        case .helpsTheBest: !selectedHelpsBest.isEmpty
        case .ownWords: true
        case .checkInTimes: !selectedCheckInTimes.isEmpty || wantsNoCheckIns
        }
    }

    init(
        authService: AuthServicing,
        foundationModelService: FoundationModelServicing,
        userService: UserServicing
    ) {
        self.authService = authService
        self.foundationModelService = foundationModelService
        self.userService = userService
    }

    /// Everything the user picked, in the shape the model and Firestore expect.
    private var answers: OnboardingAnswers {
        OnboardingAnswers(
            lifeGoals: selectedLifeGoals,
            stressLevel: selectedStressLevel,
            challengeAreas: selectedChallengeAreas,
            helpsBest: selectedHelpsBest,
            ownWords: trimmedOwnWords
        )
    }

    /// Makes insights from the answers with the on-device model; nothing is saved until Finish.
    func generateInsights() async {
        do {
            let generated = try await foundationModelService.generateInsights(from: answers).insights
            insights = OnboardingInsights(insights: await replacingRepeats(in: generated))
            regenerationCounts = [:]
            replacedInsights = []
        } catch {
            activeAlert = AppAlert(title: "Oops!", message: "Something went wrong. Please try again later.")
        }
    }

    /// How many more times the insight at this position can be regenerated.
    func regenerationsLeft(at index: Int) -> Int {
        Self.maxRegenerationsPerInsight - regenerationCounts[index, default: 0]
    }

    /// Swaps one insight for a newly written one and leaves the others alone.
    func regenerateInsight(at index: Int) async {
        guard regenerationsLeft(at: index) > 0 else { return }
        if await replaceInsight(at: index) {
            regenerationCounts[index, default: 0] += 1
        }
    }

    /// Swaps a reported insight for a new one; it doesn't use up a regeneration, since the user didn't choose to spend one.
    func replaceReportedInsight(at index: Int) async {
        await replaceInsight(at: index)
    }

    /// Writes a new insight in place of the one at `index`, steering away from every insight shown so far; returns true if it was replaced.
    @discardableResult
    private func replaceInsight(at index: Int) async -> Bool {
        guard regeneratingInsightIndex == nil,
              let currentInsights = insights?.insights,
              currentInsights.indices.contains(index) else { return false }
        regeneratingInsightIndex = index
        defer { regeneratingInsightIndex = nil }

        do {
            guard let replacement = try await generateUnrepeatedInsight(focusingOn: index, avoiding: currentInsights + replacedInsights) else {
                activeAlert = AlertContext.customError("We couldn't come up with a different insight right now. Please try again.")
                return false
            }
            replacedInsights.append(currentInsights[index])
            var updatedInsights = currentInsights
            updatedInsights[index] = replacement
            insights = OnboardingInsights(insights: updatedInsights)
            HapticManager.shared.triggerNotification(type: .success)
            return true
        } catch {
            activeAlert = AlertContext.customError("We couldn't write a new insight right now. Please try again.")
            return false
        }
    }

    /// Rewrites any insight that repeats an earlier one (which happens when short answer lists give two insights the same focus) or whose body talks about what the user chose.
    private func replacingRepeats(in generated: [Insight]) async -> [Insight] {
        var kept: [Insight] = []
        for (index, insight) in generated.enumerated() {
            guard kept.contains(where: insight.repeats) || insight.mentionsAnswers else {
                kept.append(insight)
                continue
            }
            // Avoids the later insights too, so the rewrite doesn't match one that comes after it.
            let others = kept + generated.dropFirst(index + 1)
            // Keeps the original when the rewrite fails or nothing better comes back, since the first insights already worked.
            let rewrite = try? await generateUnrepeatedInsight(focusingOn: index, avoiding: others)
            kept.append(rewrite.flatMap { $0 } ?? insight)
        }
        return kept
    }

    /// Asks the model until its insight doesn't repeat one already shown and its body doesn't talk about the user's choices (both checked on the device, since the model sometimes ignores the prompt).
    /// After `maxGenerationAttempts` tries it settles for the first new reminder even if its body talks about their choices, or returns nil if every reminder was a repeat.
    private func generateUnrepeatedInsight(focusingOn index: Int, avoiding shownInsights: [Insight]) async throws -> Insight? {
        var avoided = shownInsights
        var fallback: Insight?
        // The same focus keeps the new insight in the user's ranked order; a focus shared with an earlier insight is dropped, so the model covers answers the others don't.
        let focusIndex = answers.hasOwnFocus(at: index) ? index : nil
        for _ in 0..<Self.maxGenerationAttempts {
            let insight = try await foundationModelService.generateInsight(from: answers, avoiding: avoided, focusingOn: focusIndex, context: .empty)
            if shownInsights.contains(where: insight.repeats) {
                avoided.append(insight)
                continue
            }
            if !insight.mentionsAnswers { return insight }
            fallback = fallback ?? insight
        }
        return fallback
    }

    /// Saves the name, answers and insights to Firestore; returns true if it worked, so the view knows to leave onboarding.
    func completeOnboarding() async -> Bool {
        guard !isCompletingOnboarding, let insights else { return false }
        guard let uid = authService.currentUserId else {
            activeAlert = AlertContext.unknownError
            return false
        }
        isCompletingOnboarding = true
        defer { isCompletingOnboarding = false }

        do {
            try await userService.completeOnboarding(
                uid: uid,
                name: trimmedName,
                answers: answers,
                insights: insights.insights,
                // Saved in morning-to-evening order; empty means no check-ins.
                checkInTimes: CheckInTime.allCases.filter(selectedCheckInTimes.contains)
            )
            return true
        } catch {
            activeAlert = AlertContext.customError("We couldn't save your insights. Check your connection and try again.")
            return false
        }
    }

    /// Moves to the next question; does nothing on the last one.
    func goToNextQuestion() {
        if let next = currentQuestion.next {
            currentQuestion = next
        }
    }

    /// Moves to the previous question; does nothing on the first one.
    func goToPreviousQuestion() {
        if let previous = currentQuestion.previous {
            currentQuestion = previous
        }
    }

    /// Picks the goal as the next most important, or unpicks it if it's already picked.
    func toggleLifeGoal(_ goal: LifeGoal) {
        Self.toggleRanked(goal, in: &selectedLifeGoals)
    }

    /// The goal's importance from 1 to 3, or nil if it isn't picked.
    func rank(of goal: LifeGoal) -> Int? {
        Self.rank(of: goal, in: selectedLifeGoals)
    }

    /// False once the max is reached, except for goals already picked (so they can be unpicked).
    func canSelectLifeGoal(_ goal: LifeGoal) -> Bool {
        Self.canSelect(goal, in: selectedLifeGoals)
    }

    /// Selects the stress level
    func selectStressLevel(_ level: StressLevel) {
        selectedStressLevel = level
    }

    /// Picks the challenge area as the next most important, or unpicks it if it's already picked.
    func toggleChallengeArea(_ area: ChallengeArea) {
        Self.toggleRanked(area, in: &selectedChallengeAreas)
    }

    /// The challenge area's importance from 1 to 3, or nil if it isn't picked.
    func rank(of area: ChallengeArea) -> Int? {
        Self.rank(of: area, in: selectedChallengeAreas)
    }

    /// False once the max is reached, except for areas already picked (so they can be unpicked).
    func canSelectChallengeArea(_ area: ChallengeArea) -> Bool {
        Self.canSelect(area, in: selectedChallengeAreas)
    }

    /// Picks the helps-best option as the next most important, or unpicks it if it's already picked.
    func toggleHelpsBest(_ item: HelpsBest) {
        Self.toggleRanked(item, in: &selectedHelpsBest)
    }

    /// The helps-best option's importance from 1 to 3, or nil if it isn't picked.
    func rank(of item: HelpsBest) -> Int? {
        Self.rank(of: item, in: selectedHelpsBest)
    }

    /// False once the max is reached, except for options already picked (so they can be unpicked).
    func canSelectHelpsBest(_ item: HelpsBest) -> Bool {
        Self.canSelect(item, in: selectedHelpsBest)
    }

    /// Picks or unpicks a check-in time; picking one turns off "No check-ins for now".
    func toggleCheckInTime(_ time: CheckInTime) {
        if selectedCheckInTimes.contains(time) {
            selectedCheckInTimes.remove(time)
        } else {
            selectedCheckInTimes.insert(time)
            wantsNoCheckIns = false
        }
    }

    /// Turns "No check-ins for now" on or off; turning it on clears any picked times.
    func toggleNoCheckIns() {
        wantsNoCheckIns.toggle()
        if wantsNoCheckIns {
            selectedCheckInTimes.removeAll()
        }
    }

    // The three multi-pick questions share these; a list's order is its ranking, so the first pick is number 1.

    /// Adds the option at the end of the ranking, or removes it so the picks after it move up one.
    private static func toggleRanked<Option: Equatable>(_ option: Option, in picks: inout [Option]) {
        if let index = picks.firstIndex(of: option) {
            picks.remove(at: index)
        } else if picks.count < maxSelections {
            picks.append(option)
        }
    }

    private static func rank<Option: Equatable>(of option: Option, in picks: [Option]) -> Int? {
        picks.firstIndex(of: option).map { $0 + 1 }
    }

    private static func canSelect<Option: Equatable>(_ option: Option, in picks: [Option]) -> Bool {
        picks.contains(option) || picks.count < maxSelections
    }
}
