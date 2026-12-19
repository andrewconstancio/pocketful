import SwiftUI

/// The composition root: builds every service and shared store once, at launch, and makes the view models.
final class AppDependencies {
        
    // MARK: - Services
    
    let authService: AuthServicing
    let foundationModelService: FoundationModelServicing
    let userService: UserServicing
    let insightsService: InsightsServicing
    let reflectionsService: ReflectionsServicing
    let journalService: JournalServicing
    let dailyThoughtService: DailyThoughtServicing
    let savedThoughtsService: SavedThoughtsServicing
    let accountDeletionService: AccountDeletionServicing
    let insightReportsService: InsightReportsServicing
    
    // MARK: - Stores
    
    /// App-level navigation.
    let router: AppRouter
    
    /// The state of the users current session.
    let session: SessionStore

    /// The toast shown at the top of the app.
    let toastCenter: ToastCenter
    
    init(
        authService: AuthServicing = AuthService(),
        foundationModelService: FoundationModelServicing = FoundationModelService(),
        transcriptionService: TranscriptionServicing = TranscriptionService(),
        userService: UserServicing = UserService(),
        insightsService: InsightsServicing = InsightsService(),
        reflectionsService: ReflectionsServicing = ReflectionsService(),
        journalService: JournalServicing = JournalService(),
        dailyThoughtService: DailyThoughtServicing? = nil,
        savedThoughtsService: SavedThoughtsServicing = SavedThoughtsService(),
        accountDeletionService: AccountDeletionServicing = AccountDeletionService(),
        insightReportsService: InsightReportsServicing = InsightReportsService()
    ) {
        self.authService                = authService
        self.foundationModelService     = foundationModelService
        self.userService                = userService
        self.insightsService            = insightsService
        self.reflectionsService         = reflectionsService
        self.journalService             = journalService
        // Built here by default because it needs the model and transcription services passed in above.
        self.dailyThoughtService        = dailyThoughtService ?? DailyThoughtService(
            foundationModelService: foundationModelService,
            transcriptionService: transcriptionService,
            storage: ThoughtStorage()
        )
        self.savedThoughtsService       = savedThoughtsService
        self.accountDeletionService     = accountDeletionService
        self.insightReportsService      = insightReportsService
        
        self.router                     = AppRouter()
        self.session                    = SessionStore(
            authService: authService,
            userService: userService,
            accountDeletionService: accountDeletionService,
            insightsService: insightsService,
            dailyThoughtService: self.dailyThoughtService
        )
        self.toastCenter                = ToastCenter()
    }
    
    // MARK: - Feature view models
    
    func makeOnboardingViewModel() -> OnBoardingViewModel {
        OnBoardingViewModel(
            authService: authService,
            foundationModelService: foundationModelService,
            userService: userService
        )
    }
    
    func makeHomeViewModel() -> HomeViewModel {
        HomeViewModel(
            authService: authService,
            dailyThoughtService: dailyThoughtService,
            savedThoughtsService: savedThoughtsService,
            insightsService: insightsService,
            reflectionsService: reflectionsService,
            journalService: journalService
        )
    }

    func makeSavedThoughtsViewModel() -> SavedThoughtsViewModel {
        SavedThoughtsViewModel(
            authService: authService,
            savedThoughtsService: savedThoughtsService
        )
    }

    func makeAddInsightViewModel(existingInsights: [SavedInsight], onInsightSaved: @escaping (SavedInsight) -> Void) -> AddInsightViewModel {
        AddInsightViewModel(
            authService: authService,
            foundationModelService: foundationModelService,
            insightsService: insightsService,
            dailyThoughtService: dailyThoughtService,
            userService: userService,
            existingInsights: existingInsights,
            onInsightSaved: onInsightSaved
        )
    }

    func makeInsightReflectionsViewModel(insightID: String) -> InsightReflectionsViewModel {
        InsightReflectionsViewModel(
            insightID: insightID,
            authService: authService,
            reflectionsService: reflectionsService
        )
    }

    func makeInsightDetailViewModel(savedInsight: SavedInsight) -> InsightDetailViewModel {
        InsightDetailViewModel(
            savedInsight: savedInsight,
            authService: authService,
            insightsService: insightsService,
            reflectionsService: reflectionsService
        )
    }

    func makeTreeViewModel() -> TreeViewModel {
        TreeViewModel(
            authService: authService,
            insightsService: insightsService,
            reflectionsService: reflectionsService
        )
    }

    func makeJournalViewModel() -> JournalViewModel {
        JournalViewModel(
            authService: authService,
            insightsService: insightsService,
            reflectionsService: reflectionsService,
            journalService: journalService
        )
    }

    func makeAddJournalEntryViewModel(onEntrySaved: @escaping (JournalEntry) -> Void) -> AddJournalEntryViewModel {
        AddJournalEntryViewModel(
            authService: authService,
            journalService: journalService,
            onEntrySaved: onEntrySaved
        )
    }

    func makeAddReflectionViewModel(savedInsight: SavedInsight) -> AddReflectionViewModel {
        AddReflectionViewModel(
            savedInsight: savedInsight,
            authService: authService,
            reflectionsService: reflectionsService,
            dailyThoughtService: dailyThoughtService,
            foundationModelService: foundationModelService,
            toastCenter: toastCenter
        )
    }

    func makeReportInsightViewModel(insight: Insight, onReportSent: @escaping () -> Void) -> ReportInsightViewModel {
        ReportInsightViewModel(
            insight: insight,
            authService: authService,
            insightReportsService: insightReportsService,
            onReportSent: onReportSent
        )
    }

    func makeProfileViewModel() -> ProfileViewModel {
        ProfileViewModel(
            authService: authService,
            userService: userService
        )
    }
}
