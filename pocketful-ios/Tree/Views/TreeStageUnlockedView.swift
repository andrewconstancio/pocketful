import SwiftUI

/// A small card shown once when the tree reaches a new stage, saying what it unlocked.
struct TreeStageUnlockedView: View {
    let stage: TreeStage
    let onDismiss: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "sparkles")
                .font(.system(size: 26))
                .foregroundStyle(.leafGreen)

            Text("New stage")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.textPrimary.opacity(0.5))
                .textCase(.uppercase)

            Text(stage.name)
                .font(FontManager.CormorantGaramond.bold.font(size: 30))
                .foregroundStyle(.textPrimary)

            Text(stage.unlockMessage)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(.textPrimary.opacity(0.7))
                .multilineTextAlignment(.center)

            Button("Lovely", action: onDismiss)
                .buttonStyle(.borderedProminent)
                .tint(.leafShade)
                .padding(.top, 6)
        }
        .padding(24)
        .frame(maxWidth: 300)
        .background(.appBackground, in: RoundedRectangle(cornerRadius: 24))
        .shadow(color: .black.opacity(0.15), radius: 16, y: 6)
        .onAppear {
            HapticManager.shared.triggerNotification(type: .success)
        }
    }
}

#Preview {
    TreeStageUnlockedView(stage: .sprout, onDismiss: {})
        .padding()
}
