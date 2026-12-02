import Foundation

/// A time of day the user would like a gentle check-in, picked during onboarding.
enum CheckInTime: String, CaseIterable, Identifiable, Codable {
    case morning
    case midday
    case evening

    var id: Self { self }

    /// The text shown on the option row.
    var title: String {
        switch self {
        case .morning: "Morning"
        case .midday: "Midday"
        case .evening: "Evening"
        }
    }

    /// A short line under the title about what that check-in is for.
    var subtitle: String {
        switch self {
        case .morning: "Start the day with intention"
        case .midday: "A pause in the middle of the day"
        case .evening: "Wind down and look back"
        }
    }

    /// The SF Symbol shown on the option row.
    var iconName: String {
        switch self {
        case .morning: "sunrise"
        case .midday: "sun.max"
        case .evening: "moon.stars"
        }
    }
}
