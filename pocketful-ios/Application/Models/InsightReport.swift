import Foundation

/// A user's report that an onboarding insight was wrong or unhelpful, saved so the prompts can be improved.
struct InsightReport {
    let insight: Insight

    let reason: InsightReportReason

    /// Extra detail the user typed, or `nil` if they left it empty.
    let note: String?
}

/// Why the user reported an insight; the raw value is what's saved in Firestore.
enum InsightReportReason: String, CaseIterable, Identifiable {
    case doesNotFit = "does_not_fit"
    case confusing
    case repetitive
    case hurtful
    case other

    var id: Self { self }

    var title: String {
        switch self {
        case .doesNotFit: "It doesn't sound like me"
        case .confusing: "It doesn't make sense"
        case .repetitive: "It repeats itself or another insight"
        case .hurtful: "It's hurtful or inappropriate"
        case .other: "Something else"
        }
    }
}
