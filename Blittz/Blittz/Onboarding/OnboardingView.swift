import SwiftUI
import SwiftData

struct OnboardingView: View {
    let session: GoogleSession
    var onComplete: () -> Void = {}
    @State private var showsIntake = false

    var body: some View {
        NavigationStack {
            WelcomeView(session: session) { showsIntake = true }
                .navigationDestination(isPresented: $showsIntake) {
                    ShareIntakeView(onImportComplete: onComplete)
                        .navigationBarTitleDisplayMode(.inline)
                }
        }
        .onChange(of: session.state, initial: true) { _, state in
            showsIntake = state == .signedIn
        }
    }
}

struct OnboardingBackground: View {
    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let height = geometry.size.height
            let diameter = min(width, height)

            ZStack {
                Color.background

//                Circle()
//                    .fill(Color.accentColor.opacity(0.28))
//                    .frame(width: diameter * 0.9, height: diameter * 0.9)
//                    .blur(radius: diameter * 0.18)
//                    .position(x: width * 0.08, y: height * 0.18)

                Circle()
                    .fill(Color.accentColor.opacity(0.6))
                    .frame(width: diameter * 1.5, height: diameter * 1.5)
//                    .blur(radius: diameter * 0.16)
                    .position(x: width * 0.5, y: height * 0.33)

                Circle()
                    .fill(Color.accentColor.opacity(0.4))
                    .frame(width: diameter, height: diameter)
                    .position(x: width * 0.35, y: height * 0.98)
            }
            .blur(radius: diameter * 0.4)

        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

#Preview {
    OnboardingView(session: GoogleSession())
        .modelContainer(for: [Person.self, Round.self, Match.self], inMemory: true)
}
