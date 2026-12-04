import SwiftUI

/// The user's name and email, their check-in times, and account actions like signing out.
struct ProfileView: View {

    @Environment(SessionStore.self) private var session

    @State private var viewModel: ProfileViewModel

    /// Shows the "are you sure?" sheet before anything is deleted.
    @State private var isConfirmingDelete = false

    /// Lets the on-device model read what the user writes, to make thoughts more personal.
    @AppStorage(Constants.DefaultsKeys.personalizeWithReflections) private var personalizeWithReflections = true

    init(dependencies: AppDependencies) {
        _viewModel = State(initialValue: dependencies.makeProfileViewModel())
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("Profile")
                    .foregroundStyle(.textPrimary)
                    .font(FontManager.CormorantGaramond.bold.font(size: 32))

                header
                checkInsSection
                privacySection
                accountSection
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
        }
        .scrollIndicators(.hidden)
        .background(.appBackground)
        .task {
            await session.loadUserName()
            await viewModel.loadCheckInTimes()
        }
        .appAlert(alert: $viewModel.activeAlert)
        .confirmationDialog("Delete your account?", isPresented: $isConfirmingDelete, titleVisibility: .visible) {
            Button("Delete Account", role: .destructive) {
                Task { await session.deleteAccount() }
            }
        } message: {
            Text("This permanently deletes your insights, reflections, voice recordings, journal and tree. You'll be asked to sign in with Google once more to confirm. This can't be undone.")
        }
    }

    /// A circle with the first letter of the user's name, then their name and email.
    private var header: some View {
        HStack(spacing: 16) {
            Text(initial)
                .foregroundStyle(.textOffWhite)
                .font(FontManager.CormorantGaramond.bold.font(size: 30))
                .frame(width: 64, height: 64)
                .background(.appGreen, in: Circle())
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(session.userName ?? "Friend")
                    .foregroundStyle(.textPrimary)
                    .font(FontManager.CormorantGaramond.bold.font(size: 26))

                if let email = session.currentUserEmail {
                    Text(email)
                        .foregroundStyle(.textPrimary.opacity(0.6))
                        .font(.system(size: 14))
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.white, in: RoundedRectangle(cornerRadius: 20))
    }

    /// The first letter of the user's name, or a leaf until the name loads.
    private var initial: String {
        session.userName?.first.map { String($0).uppercased() } ?? "🌱"
    }

    private var checkInsSection: some View {
        section(title: "Check-ins") {
            if !viewModel.hasLoadedCheckInTimes {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .padding()
            } else if viewModel.checkInTimes.isEmpty {
                Text("You haven't picked any check-in times yet.")
                    .foregroundStyle(.textPrimary.opacity(0.7))
                    .font(.system(size: 15))
                    .padding()
            } else {
                ForEach(viewModel.checkInTimes) { time in
                    checkInRow(time)
                    if time != viewModel.checkInTimes.last {
                        Divider().padding(.leading, 52)
                    }
                }
            }
        }
    }

    private func checkInRow(_ time: CheckInTime) -> some View {
        HStack(spacing: 16) {
            Image(systemName: time.iconName)
                .foregroundStyle(.appGreen)
                .frame(width: 20)

            VStack(alignment: .leading, spacing: 2) {
                Text(time.title)
                    .foregroundStyle(.textPrimary)
                    .font(.system(size: 16, weight: .semibold))

                Text(time.subtitle)
                    .foregroundStyle(.textPrimary.opacity(0.6))
                    .font(.system(size: 13))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
    }

    private var privacySection: some View {
        section(title: "Privacy") {
            VStack(alignment: .leading, spacing: 6) {
                Toggle(isOn: $personalizeWithReflections) {
                    Text("Use my reflections to personalize")
                        .foregroundStyle(.textPrimary)
                        .font(.system(size: 16, weight: .semibold))
                }
                .tint(.appGreen)

                Text("Pocketful's AI reads what you write to make your thoughts more personal. The AI runs on your phone, so your words are never sent to an AI service.")
                    .foregroundStyle(.textPrimary.opacity(0.6))
                    .font(.system(size: 13))
            }
            .padding()
        }
    }

    private var accountSection: some View {
        section(title: "Account") {
            Button {
                session.signOut()
            } label: {
                accountRow(title: "Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
            }
            .foregroundStyle(.textPrimary)

            Divider().padding(.leading, 52)

            Button(role: .destructive) {
                isConfirmingDelete = true
            } label: {
                if session.isDeletingAccount {
                    HStack(spacing: 16) {
                        ProgressView()
                            .frame(width: 20)
                        Text("Deleting your account…")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                } else {
                    accountRow(title: "Delete Account", systemImage: "trash")
                }
            }
            .foregroundStyle(.red)
            .disabled(session.isDeletingAccount)
        }
    }

    private func accountRow(title: String, systemImage: String) -> some View {
        HStack(spacing: 16) {
            Image(systemName: systemImage)
                .frame(width: 20)
            Text(title)
                .font(.system(size: 16, weight: .semibold))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .contentShape(.rect)
    }

    /// A small heading above a white rounded card holding `content`.
    private func section<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .foregroundStyle(.textPrimary.opacity(0.6))
                .font(.system(size: 13, weight: .semibold))
                .textCase(.uppercase)
                .padding(.leading, 4)

            VStack(spacing: 0) {
                content()
            }
            .background(.white, in: RoundedRectangle(cornerRadius: 20))
        }
    }
}

#Preview {
    let dependencies = AppDependencies(
        authService: PreviewAuthService(userID: "preview"),
        userService: PreviewUserService(),
        accountDeletionService: PreviewAccountDeletionService()
    )
    ProfileView(dependencies: dependencies)
        .environment(dependencies.session)
}
