import SwiftUI
import Lottie

/// A small card showing how much the user's tree has grown; tapping it opens the Tree tab.
struct TreeProgressCardView: View {

    /// App navigation, used to switch to the Tree tab.
    @Environment(AppRouter.self) private var router

    let reflectionCount: Int

    /// Nil if it couldn't load, so the row stays hidden instead of showing 0.
    let waterPoints: Int?

    var body: some View {
        Button {
            HapticManager.shared.triggerImpact()
            router.selectedTab = .tree
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                LottieView(animationName: "small-leaf", loopMode: .loop, speed: 0.5)
                    .frame(width: 36, height: 36)

                Text("Your Tree")
                    .font(.system(size: 16))
                    .fontWeight(.medium)

                Text(reflectionCount == 0 ? "Reflect to help it grow" : "Grown from \(reflectionCount) \(reflectionCount == 1 ? "reflection" : "reflections")")
                    .font(FontManager.CormorantGaramond.bold.font(size: 18))
                    .multilineTextAlignment(.leading)

                Spacer(minLength: 0)

                if let waterPoints {
                    Label("\(waterPoints)", systemImage: "drop.fill")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.waterBlue)
                }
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
}

#Preview {
    TreeProgressCardView(reflectionCount: 12, waterPoints: 120)
        .frame(width: 180, height: 180)
        .padding()
        .background(.appBackground)
        .environment(AppRouter())
}
