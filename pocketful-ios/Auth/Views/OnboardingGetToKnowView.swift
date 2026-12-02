import SwiftUI

/// A small preview page before getting started with the onboarding process.
struct OnboardingGetToKnowView: View {

    var body: some View {
        VStack {
            Spacer().frame(height: 10)
            VStack(alignment: .leading, spacing: 8) {
                title
                description
            }
            .padding(.horizontal)
            
            Spacer()
            flowerImage
            Spacer()
        }
    }
    
    /// The main title for this view.
    private var title: some View {
        Text("Let's get to know you a little.")
            .foregroundStyle(.textPrimary)
            .font(FontManager.CormorantGaramond.bold.font(size: 28))
    }
    
    /// The description for this view.
    private var description: some View {
        Text("A few questions to help create personalized reflections, reminders, and insights just for you.")
            .foregroundStyle(.textPrimary)
            .font(FontManager.CormorantGaramond.regular.font(size: 22))
    }
    
    /// The main flower image of this view.
    private var flowerImage: some View {
        Image("wildflower_4")
            .resizable()
            .scaledToFit()
            .frame(width: 375)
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
}

#Preview {
    OnboardingGetToKnowView()
}
