import SwiftUI
import Lottie

/// A preview of the user's newest journal entry; tapping it opens the Journal tab.
struct LatestJournalEntryView: View {

    /// App navigation, used to switch to the Journal tab.
    @Environment(AppRouter.self) private var router

    /// Nil when the user hasn't written an entry yet.
    let entry: JournalEntry?

    let isLoaded: Bool

    var body: some View {
        Button {
            HapticManager.shared.triggerImpact()
            router.selectedTab = .journal
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                LottieView(animationName: "pencil-writing", loopMode: .loop, speed: 0.5)
                    .frame(width: 36, height: 36)

                Text(entry.map { dayText(for: $0.createdAt) } ?? "Journal")
                    .font(.system(size: 16))
                    .fontWeight(.medium)

                content
            }
            .foregroundStyle(.textPrimary)
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: 24)
                    .fill(.white)
            )
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var content: some View {
        if let entry {
            Text(entry.text)
                .font(FontManager.CormorantGaramond.medium.font(size: 18))
                .lineLimit(3)
                .multilineTextAlignment(.leading)
        } else if isLoaded {
            Text("Write your first entry")
                .font(FontManager.CormorantGaramond.bold.font(size: 18))
        } else {
            Text("Felt calmer after a walk today.")
                .font(FontManager.CormorantGaramond.medium.font(size: 18))
                .redacted(reason: .placeholder)
        }
    }

    /// "Today", "Yesterday", or a short date like "Nov 20".
    private func dayText(for date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return "Today" }
        if calendar.isDateInYesterday(date) { return "Yesterday" }
        return date.formatted(.dateTime.month(.abbreviated).day())
    }
}

#Preview {
    LatestJournalEntryView(
        entry: JournalEntry(id: "1", text: "Felt calmer after the walk. Want to keep doing that before work.", createdAt: .now),
        isLoaded: true
    )
    .frame(width: 180, height: 180)
    .padding()
    .background(.appBackground)
    .environment(AppRouter())
}
