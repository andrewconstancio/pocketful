import SwiftUI

/// The card shown on the tree for one reflection: which insight it was on, a peek at what was said, and when.
struct ReflectionCardView: View {
    let reflection: TreeReflection

    /// Fixed so the tree can tell ahead of time whether two cards would overlap.
    static let size = CGSize(width: 240, height: 88)

    private var insight: Insight {
        reflection.savedInsight.insight
    }

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Image(systemName: insight.icon.systemName)
                        .foregroundStyle(.appGreen)
                    Text(insight.reminder)
                        .foregroundStyle(.textPrimary)
                }
                .font(.system(size: 16, weight: .semibold))
                .lineLimit(1)

                contentPreview
                    .foregroundStyle(.textPrimary.opacity(0.8))
                    .font(.system(size: 14))
                    .lineLimit(1)

                HStack(spacing: 6) {
                    Text(reflection.createdAt.formatted(.dateTime.month(.abbreviated).day()))
                        .foregroundStyle(.textPrimary.opacity(0.5))
                    Label("+\(reflection.waterPoints)", systemImage: "drop.fill")
                        .foregroundStyle(.waterBlue)
                }
                .font(.system(size: 13, weight: .medium))
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.textPrimary)
        }
        .padding(.horizontal, 18)
        .frame(width: Self.size.width, height: Self.size.height)
        .background(.appBackground.opacity(0.95), in: RoundedRectangle(cornerRadius: 20))
        // Same gold dashed border as the Home cards, so the card stands out against the leaves.
        .dashedOutline(cornerRadius: 20)
        .shadow(color: .textPrimary.opacity(0.12), radius: 10, y: 3)
    }

    /// Typed reflections show their first line; voice ones show their length.
    @ViewBuilder
    private var contentPreview: some View {
        switch reflection.content {
        case .text(let text):
            Text(text)
        case .voice(let clip):
            Label("Voice · \(clip.formattedDuration)", systemImage: "waveform")
        }
    }
}

#Preview {
    let savedInsight = SavedInsight(id: "1", insight: Insight(reminder: "Slow down", body: "", reflectionPrompt: "", icon: .calm))
    VStack(spacing: 16) {
        ReflectionCardView(reflection: TreeReflection(
            id: "1",
            createdAt: .now,
            content: .text("I took a long walk after lunch and didn't check my phone once."),
            savedInsight: savedInsight,
            treeSlot: 0,
            waterPoints: 10
        ))
        ReflectionCardView(reflection: TreeReflection(
            id: "2",
            createdAt: .now,
            content: .voice(VoiceClip(audioPath: "", duration: 42, waveform: [])),
            savedInsight: savedInsight,
            treeSlot: 1,
            waterPoints: 10
        ))
    }
    .padding()
    .background(.leafGreen)
}
