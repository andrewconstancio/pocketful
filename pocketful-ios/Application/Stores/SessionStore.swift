import Foundation

/// Who is signed in and how far through setup they are. The app's single source of truth for the session.
@Observable
final class SessionStore {
    
    /// The current auth state.
    private(set) var authState: AuthState = .startup

    /// The Firebase Auth wrapper.
    private let authService: AuthServicing

    /// Reads and writes the user's Firestore doc.
    private let userService: UserServicing

    /// Wipes the user's data when they delete their account.
    private let accountDeletionService: AccountDeletionServicing

    /// Reads the user's insights, which today's thought is written from.
    private let insightsService: InsightsServicing

    /// Writes today's thought during startup, so home can show it right away.
    private let dailyThoughtService: DailyThoughtServicing

    /// Caches small values like the user's name.
    private let defaults = UserDefaults.standard

    /// An alert to present to the user.
    var activeAlert: AppAlert?

    /// True while the account is being deleted, so the view can show progress and block a second tap.
    private(set) var isDeletingAccount = false

    // MARK: - Current user

    /// The signed-in user's uid, or `nil` when signed out.
    var currentUserId: String? {
        authService.currentUserId
    }

    /// The signed-in user's email, or `nil` when signed out.
    var currentUserEmail: String? {
        authService.currentUserEmail
    }

    /// The signed-in user's name, or `nil` until it's loaded.
    private(set) var userName: String?

    init(
        authService: AuthServicing,
        userService: UserServicing,
        accountDeletionService: AccountDeletionServicing = AccountDeletionService(),
        insightsService: InsightsServicing = InsightsService(),
        dailyThoughtService: DailyThoughtServicing = DailyThoughtService(
            foundationModelService: FoundationModelService(),
            transcriptionService: TranscriptionService(),
            storage: ThoughtStorage()
        )
    ) {
        self.authService = authService
        self.userService = userService
        self.accountDeletionService = accountDeletionService
        self.insightsService = insightsService
        self.dailyThoughtService = dailyThoughtService
    }

    /// Keeps `authState` in sync with Firebase Auth until the calling task is cancelled.
    func observeAuthChanges() async {
        for await userID in authService.userIDChanges() {
            guard let userID else {
                userName = nil
                defaults.removeObject(forKey: Constants.DefaultsKeys.userName)
                authState = .unauthenticated
                continue
            }
            // Shows the startup screen after signing in too, instead of leaving the login screen up while we load.
            if authState == .unauthenticated {
                authState = .startup
            }
            guard await hasCompletedOnboarding(userID: userID) else {
                authState = .setupUser
                continue
            }
            await prepareTodaysThought(userID: userID)
            authState = .authenticated
        }
    }

    /// Writes today's thought if there isn't one yet; a failure is skipped, since home retries and has a backup thought.
    private func prepareTodaysThought(userID: String) async {
        guard dailyThoughtService.savedTodaysThought(uid: userID) == nil,
              let insights = try? await insightsService.fetchInsights(uid: userID) else { return }
        _ = try? await dailyThoughtService.pickTodaysThought(uid: userID, insights: insights)
    }

    /// Loads the user's name, from the saved copy if there is one, otherwise from Firestore.
    func loadUserName() async {
        guard let userID = currentUserId else {
            return
        }
        if let cachedName = defaults.string(forKey: Constants.DefaultsKeys.userName) {
            userName = cachedName
            return
        }
        do {
            userName = try await userService.fetchName(uid: userID)
            defaults.set(userName, forKey: Constants.DefaultsKeys.userName)
        } catch {
            print(error.localizedDescription)
        }
    }

    /// Creates or updates the signed-in user's Firestore doc.
    func saveUser() async {
        guard let userID = currentUserId, let email = currentUserEmail else {
            return
        }
        do {
            try await userService.saveUser(uid: userID, email: email)
        } catch {
            activeAlert = AppAlert(title: "Oops!", message: "Something went wrong. Please try again later.")
            print(error.localizedDescription)
        }
    }

    /// Reads the `onboarding_completed` flag; a failed read counts as not onboarded.
    private func hasCompletedOnboarding(userID: String) async -> Bool {
        do {
            return try await userService.hasCompletedOnboarding(uid: userID)
        } catch {
            activeAlert = AppAlert(title: "Oops!", message: "Something went wrong. Please try again later.")
            print(error.localizedDescription)
            return false
        }
    }

    /// Signs in with Google. `authState` updates on its own through `observeAuthChanges()`.
    func signInWithGoogle() async {
        do {
            try await authService.signInWithGoogle()
        } catch {
            activeAlert = AppAlert(title: "Oops!", message: "Something went wrong. Please try again later.")
            print(error.localizedDescription)
        }
    }
    
    /// Signing out the user.
    func signOut() {
        do {
            try authService.signOut()
        } catch {
            activeAlert = AppAlert(title: "Oops!", message: "Something went wrong. Please try again later.")
            print(error.localizedDescription)
        }
    }
    
    /// Deletes the user's data, then their account. `authState` moves to signed out on its own once the account is gone.
    func deleteAccount() async {
        guard let userID = currentUserId, !isDeletingAccount else { return }
        isDeletingAccount = true
        defer { isDeletingAccount = false }
        do {
            // Confirming who they are comes first, so nothing is deleted if they cancel.
            guard try await authService.reauthenticateWithGoogle() else { return }
            try await accountDeletionService.deleteAllData(uid: userID)
            try await authService.deleteCurrentUser()
        } catch {
            activeAlert = AppAlert(title: "Couldn't delete your account", message: "Something went wrong. Please try again.")
        }
    }
    
    /// Shows the startup screen while today's thought is written, then moves to home.
    func finishOnboarding() async {
        guard let userID = currentUserId else { return }
        authState = .startup
        await prepareTodaysThought(userID: userID)
        authState = .authenticated
    }
}
