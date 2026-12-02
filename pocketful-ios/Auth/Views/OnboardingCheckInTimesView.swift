import SwiftUI

/// Onboarding question: "When would a check-in help most?" The user can pick any times, or none.
struct OnboardingCheckInTimesView: View {

    /// Holds the user's picks so they survive going back and forth in the flow.
    @Environment(OnBoardingViewModel.self) private var viewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            title
            subtitle
                .padding(.top, 8)
            // Plus one for "No check-ins for now".
            OnboardingOptionCountLabel(count: CheckInTime.allCases.count + 1)
                .padding(.top, 10)
                .padding(.bottom, 24)

            ScrollView {
                VStack(spacing: 12) {
                    ForEach(CheckInTime.allCases) { time in
                        CheckInOptionRow(
                            iconName: time.iconName,
                            title: time.title,
                            subtitle: time.subtitle,
                            isSelected: viewModel.selectedCheckInTimes.contains(time)
                        ) {
                            HapticManager.shared.triggerImpact(style: .light)
                            viewModel.toggleCheckInTime(time)
                        }
                    }

                    CheckInOptionRow(
                        iconName: "bell.slash",
                        title: "No check-ins for now",
                        subtitle: "Just open the app when you like",
                        isSelected: viewModel.wantsNoCheckIns
                    ) {
                        HapticManager.shared.triggerImpact(style: .light)
                        viewModel.toggleNoCheckIns()
                    }
                }
                .padding(.vertical, 4)
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize)
        }
    }

    private var title: some View {
        Text("When would a check-in help most?")
            .foregroundStyle(.textPrimary)
            .font(FontManager.CormorantGaramond.bold.font(size: 34))
    }

    private var subtitle: some View {
        Text("Pick any times that suit you.")
            .foregroundStyle(.textPrimary.opacity(0.7))
            .font(FontManager.CormorantGaramond.regular.font(size: 20))
    }
}

/// One tappable option with an icon, a title and short line, and a checkmark when picked.
private struct CheckInOptionRow: View {
    let iconName: String
    let title: String
    let subtitle: String
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 16) {
                Image(systemName: iconName)
                    .font(.system(size: 20))
                    .foregroundStyle(.textPrimary.opacity(0.7))
                    .frame(width: 32)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .foregroundStyle(.textPrimary)
                        .font(.system(size: 17))
                    Text(subtitle)
                        .foregroundStyle(.textPrimary.opacity(0.6))
                        .font(.system(size: 14))
                }
                .multilineTextAlignment(.leading)

                Spacer()

                if isSelected {
                    checkmark
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
            .frame(minHeight: 64)
            .background(
                Capsule()
                    .fill(isSelected ? Color.textPrimary.opacity(0.06) : Color.textOffWhite.opacity(0.7))
            )
            .overlay(
                Capsule()
                    .stroke(.textPrimary.opacity(isSelected ? 0.15 : 0.05), lineWidth: 1)
            )
            .shadow(color: .textPrimary.opacity(0.05), radius: 4, y: 2)
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.15), value: isSelected)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var checkmark: some View {
        Image(systemName: "checkmark")
            .font(.system(size: 14, weight: .bold))
            .foregroundStyle(.textOffWhite)
            .frame(width: 30, height: 30)
            .background(Circle().fill(.appGreen))
    }
}

#Preview {
    OnboardingCheckInTimesView()
        .padding()
        .background(.appBackground)
        .environment(OnBoardingViewModel(authService: PreviewAuthService(), foundationModelService: PreviewFoundationModelService(), userService: PreviewUserService()))
}
