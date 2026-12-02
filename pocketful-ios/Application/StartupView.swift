import SwiftUI
import Lottie

struct StartupView: View {
    var body: some View {
        VStack(alignment: .center) {
            LottieView(animationName: "four-leafs", loopMode: .loop, speed: 1.0)
                .frame(width: 140, height: 140)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.appBackground)
    }
}

#Preview {
    StartupView()
}
