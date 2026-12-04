import SwiftUI

struct WelcomeView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var orbitStart = Date()
    let session: GoogleSession
    @State private var profileColors: [String: Color] = [:]

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            GeometryReader { geometry in
                let size = min(geometry.size.width, geometry.size.height)
                let center = CGPoint(x: geometry.size.width / 2, y: geometry.size.height / 2)
                let ringRadius = size * 0.37

                ZStack {
                    TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion || scenePhase != .active)) { timeline in
                        let elapsed = timeline.date.timeIntervalSince(orbitStart)
                        let orbitAngle = reduceMotion ? 0 : elapsed * 2 * .pi / 40

                        ZStack {
                            ForEach(Array(surroundingProfiles.enumerated()), id: \.offset) { index, profile in
                                let angle = Double(index) * 2 * .pi / Double(surroundingProfiles.count) - .pi / 2 + orbitAngle
        
                                profileImage(profile.image, diameter: size * profile.scale, glow: false)
                                    .rotationEffect(.degrees(profile.rotation))
                                    .position(
                                        x: center.x + ringRadius * cos(angle),
                                        y: center.y + ringRadius * sin(angle)
                                    )
    //                                .blur(radius: 4)
                            }
                        }
                        .frame(width: geometry.size.width, height: geometry.size.height)
                    }

                    profileImage("SampleProfile1", diameter: size * 0.42)
                        .rotationEffect(.degrees(-6))
                        .position(x: center.x - size * 0.14, y: center.y - size * 0.07)

                    profileImage("SampleProfile2", diameter: size * 0.42)
                        .rotationEffect(.degrees(6))
                        .position(x: center.x + size * 0.14, y: center.y + size * 0.07)
                }
            }
            .aspectRatio(0.95, contentMode: .fit)
            Spacer()


            Text("Welcome to Blittz")
                .font(.largeTitle)
                .fontWeight(.bold)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)

            Text("Sign in with your @wm.edu Google account.")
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
            Button {
                Task { await session.signIn() }
            } label: {
                Text(session.working ? "Signing in…" : "Sign in with Google")
                    .fontWeight(.bold)
            }
            .controlSize(.large)
            .buttonSizing(.flexible)
            .buttonStyle(.glassProminent)
            .disabled(session.working)
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            ZStack(alignment: .top) {
                Color.background

                Ellipse()
                    .fill(Color(red: 1, green: 0.72, blue: 0.22).opacity(colorScheme == .dark ? 0.15 : 0.35))
                    .frame(height: 220)
                    .blur(radius: 70)
                    .offset(y: -130)
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
        }
    }
    private let surroundingProfiles: [(image: String, scale: CGFloat, rotation: Double)] = [
        ("SampleProfile3", 0.16, 8),
        ("SampleProfile4", 0.13, -10),
        ("SampleProfile5", 0.18, 12),
        ("SampleProfile6", 0.12, 6),
        ("SampleProfile3", 0.17, -7),
        ("SampleProfile4", 0.15, -12),
        ("SampleProfile5", 0.09, 5)
    ]

    private func profileImage(_ imageName: String, diameter: CGFloat, glow: Bool = true) -> some View {
        Image(imageName)
            .resizable()
            .scaledToFill()
            .frame(width: diameter, height: diameter)
            .clipShape(Circle())
            .background {
                if glow {
                    ZStack {
                        Circle()
                            .fill(profileColors[imageName] ?? .clear)
                            .blur(radius: 20)
                            .opacity(colorScheme == .dark ? 0.3 : 0.65)
                            .offset(y: 8)

                        Circle()
                            .fill(profileColors[imageName] ?? .clear)
                            .blur(radius: 40)
                            .opacity(colorScheme == .dark ? 0.18 : 0.4)
                            .offset(y: 12)
                    }
                    .saturation(1.5)
                }

            }
            .task(id: imageName) {
                guard profileColors[imageName] == nil,
                      let dominant = await PaletteExtractor.shared.dominant(from: imageName),
                      !Task.isCancelled else { return }
                profileColors[imageName] = dominant.color
            }
    }
}

#Preview {
    WelcomeView(session: GoogleSession())
}
