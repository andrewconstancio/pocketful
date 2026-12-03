import Foundation

/// The view model for the profile screen: loads the check-in times the user picked during onboarding.
@Observable
final class ProfileViewModel {

    /// The times of day the user asked to be checked in on, in the order they appear in onboarding.
    private(set) var checkInTimes: [CheckInTime] = []

    /// Whether the first load has finished, even if it failed.
    private(set) var hasLoadedCheckInTimes = false

    /// An alert to present to the user.
    var activeAlert: AppAlert?

    private let authService: AuthServicing
    private let userService: UserServicing

    init(authService: AuthServicing, userService: UserServicing) {
        self.authService = authService
        self.userService = userService
    }

    func loadCheckInTimes() async {
        guard let uid = authService.currentUserId else { return }
        defer { hasLoadedCheckInTimes = true }
        do {
            let savedTimes = try await userService.fetchCheckInTimes(uid: uid)
            checkInTimes = CheckInTime.allCases.filter(savedTimes.contains)
        } catch {
            activeAlert = AlertContext.customError("We couldn't load your check-in times. Check your connection and try again.")
        }
    }
}
