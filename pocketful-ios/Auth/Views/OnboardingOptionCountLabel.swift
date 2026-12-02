import SwiftUI

/// A small label under an onboarding question saying how many answers there are to choose from.
struct OnboardingOptionCountLabel: View {
    let count: Int

    var body: some View {
        HStack {
            Spacer()
            Text("(\(count) options)")
                .foregroundStyle(.textPrimary.opacity(0.5))
                .font(.system(size: 14, weight: .medium))
        }
    }
}

#Preview {
    OnboardingOptionCountLabel(count: 8)
        .padding()
        .background(.appBackground)
}
