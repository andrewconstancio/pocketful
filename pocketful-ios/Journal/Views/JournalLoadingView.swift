import SwiftUI
import Lottie

/// A small growing leaf, shown while the journal loads for someone who had nothing in it last time.
struct JournalLoadingView: View {

    var body: some View {
        LottieView(animationName: "small-leaf", loopMode: .loop, speed: 0.5)
            .frame(width: 120, height: 120)
            .frame(maxWidth: .infinity, minHeight: 320)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Loading your journal")
    }
}

#Preview {
    JournalLoadingView()
        .padding()
        .background(.appBackground)
}
