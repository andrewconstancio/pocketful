import SwiftUI

struct ProfileView: View {
    @Environment(SessionStore.self) private var session

    /// Shows the "are you sure?" sheet before anything is deleted.
    @State private var isConfirmingDelete = false

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Button("Sign Out") {
                session.signOut()
            }
            .foregroundStyle(.red)

            Button("Delete Account", role: .destructive) {
                isConfirmingDelete = true
            }
            .disabled(session.isDeletingAccount)

            if session.isDeletingAccount {
                ProgressView("Deleting your account…")
            }
            Spacer()
        }
        .confirmationDialog("Delete your account?", isPresented: $isConfirmingDelete, titleVisibility: .visible) {
            Button("Delete Account", role: .destructive) {
                Task { await session.deleteAccount() }
            }
        } message: {
            Text("This permanently deletes your insights, reflections, voice recordings, journal and tree. You'll be asked to sign in with Google once more to confirm. This can't be undone.")
        }
    }
}

#Preview {
    ProfileView()
        .environment(SessionStore(
            authService: PreviewAuthService(userID: "preview"),
            userService: PreviewUserService(),
            accountDeletionService: PreviewAccountDeletionService()
        ))
}
