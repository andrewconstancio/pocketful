import Foundation

/// Something the user hopes to get more of, picked during onboarding.
enum LifeGoal: String, CaseIterable, Identifiable, Codable {
    case peace
    case focus
    case relationships
    case confidence
    case creativity
    case purpose
    case health
    case joy

    var id: Self { self }

    /// The text shown on the option row.
    var title: String {
        switch self {
        // Worded around calm rather than stress, since the stress question already covers that.
        case .peace: "Feeling calmer day to day"
        case .focus: "More focus and productivity"
        case .relationships: "Better relationships"
        case .confidence: "More confidence"
        case .creativity: "Time for hobbies and creativity"
        case .purpose: "A stronger sense of purpose"
        case .health: "More energy and better health"
        case .joy: "More joy and gratitude"
        }
    }

    /// The SF Symbol shown on the option row.
    var iconName: String {
        switch self {
        case .peace: "leaf"
        case .focus: "scope"
        case .relationships: "person.3"
        case .confidence: "heart"
        case .creativity: "paintpalette"
        case .purpose: "mountain.2"
        case .health: "bolt.heart"
        case .joy: "sun.max"
        }
    }
}
