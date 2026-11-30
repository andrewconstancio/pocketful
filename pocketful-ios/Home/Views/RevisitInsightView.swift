import SwiftUI

/// Nudges the user back to the insight they've gone longest without reflecting on.
struct RevisitInsightView: View {

    /// App navigation, used to open the insight.
    @Environment(AppRouter.self) private var router

    let savedInsight: SavedInsight

    /// Nil when the user has never reflected on this insight.
    let lastReflectedAt: Date?

    var body: some View {
        Button {
            HapticManager.shared.triggerImpact(style: .medium)
            router.homePath.append(HomeRoute.insightDetail(savedInsight))
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                Text(timeSinceText)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.textOffWhite.opacity(0.7))

                Text(savedInsight.insight.reminder)
                    .font(FontManager.CormorantGaramond.bold.font(size: 26))
                    .foregroundStyle(.textOffWhite)
                    .multilineTextAlignment(.leading)

                Text("Reflect now")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.appGreen)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(.appBackground))
                    .padding(.top, 6)
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 24)
                    .fill(.appGreen)
            )
        }
        .buttonStyle(.plain)
    }

    /// Counted in calendar days, so last night reads "yesterday" rather than "0 days".
    private var timeSinceText: String {
        guard let lastReflectedAt else { return "You haven't reflected on this yet" }
        let calendar = Calendar.current
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: lastReflectedAt), to: calendar.startOfDay(for: .now)).day ?? 0
        return days <= 1 ? "Last reflected yesterday" : "It's been \(days) days"
    }
}

#Preview {
    let insight = Insight(reminder: "Set boundaries at work", body: "", reflectionPrompt: "", icon: .calm)
    RevisitInsightView(
        savedInsight: SavedInsight(id: "1", insight: insight),
        lastReflectedAt: Calendar.current.date(byAdding: .day, value: -6, to: .now)
    )
    .padding()
    .background(.appBackground)
    .environment(AppRouter())
}
