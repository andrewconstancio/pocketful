enum Constants {
    enum DefaultsKeys {
        static let userName = "userName"

        /// Whether the on-device model may read what the user writes. Missing means on.
        static let personalizeWithReflections = "personalizeWithReflections"

        /// The last tree stage the user was shown a celebration for. The user ID is added on the end, so each account has its own.
        static let celebratedTreeStagePrefix = "celebratedTreeStage_"
    }

    /// Firestore collection names, shared so reads and writes always use the same paths.
    enum FirestorePaths {
        static let users = "users"
        static let insights = "insights"
        static let onboarding = "onboarding"
        static let reflections = "reflections"
        static let journalEntries = "journal_entries"
        static let savedThoughts = "saved_thoughts"
        static let insightReports = "insight_reports"
        static let userWrittenField = "user_written"
        static let uidField = "uid"
    }

    enum Limits {
        /// The most insights a user can have, counting the ones made at onboarding.
        static let maxInsights = 8

        /// How many times a day the user can ask for a new thought.
        static let newThoughtsPerDay = 3
    }
}
