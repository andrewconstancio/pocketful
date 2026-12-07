import SwiftUI

/// Optional onboarding question: what the user hopes to get from Pocketful, in their own words.
struct OnboardingOwnWordsView: View {

    /// The onboarding view model.
    @Environment(OnBoardingViewModel.self) private var viewModel

    /// Whether the keyboard is up for the text box.
    @FocusState private var isTextBoxFocused: Bool

    var body: some View {
        @Bindable var viewModel = viewModel

        VStack(alignment: .leading, spacing: 0) {
            title
            subtitle
                .padding(.top, 8)
                .padding(.bottom, 24)

            OnboardingTextBox(
                placeholder: "e.g. I want to stop overthinking at night and be more present when doing my hobbies.",
                text: $viewModel.ownWordsText,
                height: 160
            )
            .focused($isTextBoxFocused)

            characterCount
                .padding(.top, 8)

            Spacer(minLength: 0)
        }
        .background {
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture { isTextBoxFocused = false }
        }
        .ignoresSafeArea(.keyboard)
    }

    private var title: some View {
        Text("Anything else you'd like from Pocketful?")
            .foregroundStyle(.textPrimary)
            .font(FontManager.CormorantGaramond.bold.font(size: 34))
    }

    private var subtitle: some View {
        Text("Optional. A sentence or two helps make your insights more personal.")
            .foregroundStyle(.textPrimary.opacity(0.7))
            .font(FontManager.CormorantGaramond.regular.font(size: 20))
    }

    private var characterCount: some View {
        Text("\(viewModel.ownWordsText.count)/\(OnBoardingViewModel.ownWordsCharacterLimit)")
            .foregroundStyle(.textPrimary.opacity(0.5))
            .font(.system(size: 13))
            .frame(maxWidth: .infinity, alignment: .trailing)
    }
}

#Preview {
    OnboardingOwnWordsView()
        .padding()
        .background(.appBackground)
        .environment(OnBoardingViewModel(authService: PreviewAuthService(), foundationModelService: PreviewFoundationModelService(), userService: PreviewUserService()))
}
