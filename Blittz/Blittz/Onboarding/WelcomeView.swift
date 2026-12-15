import SwiftUI

struct WelcomeView: View {
    let session: GoogleSession
    let onContinue: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            WelcomeArtwork()
                .frame(maxWidth: 400)

            Spacer()

            Text("Welcome to Blittz")
                .font(.largeTitle)
                .fontWeight(.bold)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)

            Group {
//                if let email = session.accountEmail {
//                    Text("Signed in as \(email).")
//                } else {
//                    Text("Sign in with your @wm.edu Google account.")
//                }
                Text("Matching app for Bigs and Littles")
            }
            .font(.title3)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)

            Spacer()

            if let message = session.message {
                Text(message)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            Group {
                if session.state == .signedIn {
                    Button("Continue", action: onContinue)
                } else {
                    Button(session.working ? "Signing in…" : "Sign in with Google") {
                        Task { await session.signIn() }
                    }
                }
            }
            .fontWeight(.bold)
            .controlSize(.large)
            .buttonSizing(.flexible)
            .buttonStyle(.glassProminent)
            .disabled(session.working)
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            Color.background
                .ignoresSafeArea()
                .allowsHitTesting(false)
        }
    }
}

private struct WelcomeArtwork: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { bounds in
            let width = min(bounds.size.width, bounds.size.height * 1.32)

            ZStack {
                outerPortrait(.sampleProfile3, size: width * 0.28, drift: CGSize(width: 3, height: -4), duration: 2.8)
                    .offset(x: -width * 0.32, y: -width * 0.20)
                outerPortrait(.sampleProfile4, size: width * 0.14, drift: CGSize(width: -2, height: 3), duration: 3.4)
                    .offset(x: width * 0.31, y: -width * 0.18)
                outerPortrait(.sampleProfile5, size: width * 0.21, drift: CGSize(width: -3, height: -3), duration: 3.1)
                    .offset(x: -width * 0.30, y: width * 0.22)
                outerPortrait(.sampleProfile6, size: width * 0.18, drift: CGSize(width: 2, height: 4), duration: 3.7)
                    .offset(x: width * 0.31, y: width * 0.23)

                portrait(.sampleProfile1, size: width * 0.54)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1.32, contentMode: .fit)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func outerPortrait(_ image: ImageResource, size: CGFloat, drift: CGSize, duration: TimeInterval) -> some View {
        let photo = portrait(image, size: size)
        if reduceMotion {
            photo
        } else {
            photo.phaseAnimator([false, true]) { content, forward in
                content
                    .rotationEffect(.degrees(forward ? 2 : -2))
                    .offset(x: forward ? drift.width : -drift.width,
                            y: forward ? drift.height : -drift.height)
            } animation: { _ in
                .easeInOut(duration: duration)
            }
        }
    }

    private func portrait(_ image: ImageResource, size: CGFloat) -> some View {
        let photo = Image(image)
            .resizable()
            .scaledToFill()
            .frame(width: size, height: size)
            .clipShape(Circle())

        return photo.background {
            photo
                .blur(radius: size * 0.095)
                .opacity(0.55)
                .offset(y: size * 0.065)
        }
    }
}

#Preview {
    WelcomeView(session: GoogleSession(), onContinue: {})
}
