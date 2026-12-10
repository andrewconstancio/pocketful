import SwiftUI

/// A blank card with a glow sweeping across it, standing in for a whole home section while it loads.
struct HomeSectionSkeletonView: View {

    /// Roughly the loaded section's height, so the page doesn't jump much when it swaps in.
    let height: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Seconds for the glow to cross the card once.
    private let sweepDuration: TimeInterval = 1.4

    private let shape = RoundedRectangle(cornerRadius: 24)

    var body: some View {
        shape
            .fill(.white)
            // A light gray tint, so the white glow stands out against the card.
            .overlay(shape.fill(.textPrimary.opacity(0.08)))
            .overlay {
                if !reduceMotion {
                    glow
                }
            }
            .clipShape(shape)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .accessibilityElement()
            .accessibilityLabel("Loading")
    }

    /// A soft white band that slides left to right, redrawn every frame from the clock so all skeletons sweep in step.
    private var glow: some View {
        TimelineView(.animation) { timeline in
            let elapsed = timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: sweepDuration)
            let progress = CGFloat(elapsed / sweepDuration)
            // Slides the gradient so its bright middle travels from just off the left edge to just off the right.
            let startX: CGFloat = -1 + 2 * progress
            LinearGradient(
                colors: [.clear, .white, .clear],
                startPoint: UnitPoint(x: startX, y: 0.5),
                endPoint: UnitPoint(x: startX + 1, y: 0.5)
            )
        }
    }
}

#Preview {
    VStack(spacing: 12) {
        HomeSectionSkeletonView(height: 295)
        HomeSectionSkeletonView(height: 116)
    }
    .padding()
    .background(.appBackground)
}
