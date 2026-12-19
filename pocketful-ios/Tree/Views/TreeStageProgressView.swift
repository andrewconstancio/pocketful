import SwiftUI

/// The tree's stage name with a bar showing how close the user is to the next stage.
struct TreeStageProgressView: View {
    let stage: TreeStage
    let waterPoints: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "tree")
                    .foregroundStyle(.leafShade)
                Text(stage.name)
                    .foregroundStyle(.textPrimary.opacity(0.7))
            }
            .font(.system(size: 14, weight: .medium))

            ProgressView(value: stage.progressToNext(waterPoints: waterPoints))
                .tint(.leafGreen)
                .frame(width: 160)
                .animation(.default, value: waterPoints)

            Text(caption)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.textPrimary.opacity(0.5))
        }
        .accessibilityElement(children: .combine)
        .allowsHitTesting(false)
    }

    private var caption: String {
        guard let next = stage.next else { return "Your tree is fully grown" }
        return "\(next.pointsNeeded - waterPoints) more points to \(next.name)"
    }
}

#Preview {
    VStack(alignment: .leading, spacing: 24) {
        TreeStageProgressView(stage: .seedling, waterPoints: 20)
        TreeStageProgressView(stage: .sapling, waterPoints: 220)
        TreeStageProgressView(stage: .oldGrowth, waterPoints: 640)
    }
    .padding()
    .background(.appBackground)
}
