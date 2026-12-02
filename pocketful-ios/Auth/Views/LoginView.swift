import SwiftUI

struct LoginView: View {

    /// Who is signed in, and how to sign in.
    @Environment(SessionStore.self) private var session

    var body: some View {
        VStack {
            Spacer()
            title
            description
            Spacer()
            flowerImage
            Spacer()
            googleSignInButton
            Spacer()
        }
        .padding()
        .background(.appBackground)
    }
    
    private var title: some View {
        Text("Pocketful")
            .foregroundStyle(.textPrimary)
            .font(FontManager.CormorantGaramond.bold.font(size: 56))
    }
    
    private var description: some View {
        Text("A little more of what matters")
            .foregroundStyle(.textPrimary)
            .font(FontManager.CormorantGaramond.regular.font(size: 22))
    }
    
    private var flowerImage: some View {
        Image("wildflower_1")
            .resizable()
            .scaledToFit()
            .frame(width: 350)
            .mask(
                LinearGradient(
                    stops: [
                        .init(color: .black, location: 0.6),
                        .init(color: .clear, location: 1.0)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
    }
    
    private var googleSignInButton: some View {
        Button {
            HapticManager.shared.triggerImpact(style: .heavy)
            Task {
                await session.signInWithGoogle()
                await session.saveUser()
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "g.circle.fill")
                    .resizable()
                    .frame(width: 30, height: 30)
                
                Text("Sign in with Google")
            }
        }
        .buttonStyle(AppButtonStyle(
            backgroundColor: .appGreen,
            foregroundColor: .textOffWhite,
            borderColor: .textOffWhite,
            borderWidth: 2,
            cornerRadius: 30,
        ))
    }
}

//#Preview {
//    LoginView()
//        .environment(SessionStore(authService: PreviewAuthService(), userService: PreviewUserService()))
//}
