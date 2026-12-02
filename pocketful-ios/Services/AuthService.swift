import FirebaseAuth
import FirebaseCore
import GoogleSignIn
import UIKit

protocol AuthServicing {
    var currentUserId: String? { get }
    var currentUserEmail: String? { get }
    func userIDChanges() -> AsyncStream<String?>
    func signInWithGoogle() async throws
    func signOut() throws
    func reauthenticateWithGoogle() async throws -> Bool
    func deleteCurrentUser() async throws
}

enum AuthError: Error {
    case missingClientID
    case missingPresenter
    case missingIDToken
    case noSignedInUser
}

final class AuthService: AuthServicing {
    
    var currentUserId: String? {
        Auth.auth().currentUser?.uid
    }

    var currentUserEmail: String? {
        Auth.auth().currentUser?.email
    }

    func userIDChanges() -> AsyncStream<String?> {
        AsyncStream { continuation in
            let handle = Auth.auth().addStateDidChangeListener { _, user in
                continuation.yield(user?.uid)
            }
            continuation.onTermination = { _ in
                Auth.auth().removeStateDidChangeListener(handle)
            }
        }
    }

    func signInWithGoogle() async throws {
        guard let credential = try await googleCredential() else { return }
        try await Auth.auth().signIn(with: credential)
    }
    
    func signOut() throws {
        try Auth.auth().signOut()
    }

    /// Firebase only deletes an account that was signed in to recently, so this has the user pick their Google account again. Returns `false` if they cancel.
    func reauthenticateWithGoogle() async throws -> Bool {
        guard let user = Auth.auth().currentUser else { throw AuthError.noSignedInUser }
        guard let credential = try await googleCredential() else { return false }
        try await user.reauthenticate(with: credential)
        return true
    }

    /// Deletes the Firebase account, which signs the user out.
    func deleteCurrentUser() async throws {
        guard let user = Auth.auth().currentUser else { throw AuthError.noSignedInUser }
        try await user.delete()
        // Also signs out of Google, so the next sign-in asks which account to use.
        GIDSignIn.sharedInstance.signOut()
    }

    /// Shows Google's sign-in sheet and turns the result into a Firebase credential, or `nil` if the user cancels.
    private func googleCredential() async throws -> AuthCredential? {
        guard let clientID = FirebaseApp.app()?.options.clientID else { throw AuthError.missingClientID }
        guard let presenter = rootViewController() else { throw AuthError.missingPresenter }

        GIDSignIn.sharedInstance.configuration = GIDConfiguration(clientID: clientID)

        let result: GIDSignInResult
        do {
            result = try await GIDSignIn.sharedInstance.signIn(withPresenting: presenter)
        } catch let error as GIDSignInError where error.code == .canceled {
            return nil
        }

        guard let idToken = result.user.idToken?.tokenString else { throw AuthError.missingIDToken }
        return GoogleAuthProvider.credential(
            withIDToken: idToken,
            accessToken: result.user.accessToken.tokenString
        )
    }

    /// Google's sheet has to be presented from a UIKit view controller, so grab the window's root one.
    private func rootViewController() -> UIViewController? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first?
            .keyWindow?
            .rootViewController
    }
}

#if DEBUG
/// A fake auth service so previews don't need Firebase.
final class PreviewAuthService: AuthServicing {

    var currentUserId: String? { userID }

    var currentUserEmail: String? { nil }

    /// The user ID to report, or `nil` for signed out.
    let userID: String?

    init(userID: String? = nil) {
        self.userID = userID
    }

    func userIDChanges() -> AsyncStream<String?> {
        AsyncStream { continuation in
            continuation.yield(userID)
        }
    }

    func signInWithGoogle() async throws {}
    func signOut() throws {}
    func reauthenticateWithGoogle() async throws -> Bool { true }
    func deleteCurrentUser() async throws {}
}
#endif
