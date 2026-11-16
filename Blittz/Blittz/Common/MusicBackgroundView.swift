import SwiftUI

/// Artwork layers, radial distortion, and blur inspired by https://www.aadishv.dev/music.
struct MusicBackgroundView: View {
    let imageName: String
    let secondImageName: String?

    init(imageName: String, secondImageName: String? = nil) {
        self.imageName = imageName
        self.secondImageName = secondImageName
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var startDate = Date()

    var body: some View {
        GeometryReader { geometry in
            let longestSide = max(geometry.size.width, geometry.size.height, 1)
            let scale = longestSide / 256
            let size = CGSize(
                width: max(geometry.size.width / scale, 1),
                height: max(geometry.size.height / scale, 1)
            )

            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion || scenePhase != .active)) { timeline in
                let time = reduceMotion ? 0 : timeline.date.timeIntervalSince(startDate)

                artwork(size: size, time: time)
                    .distortionEffect(
                        ShaderLibrary.musicBackgroundTwist(
                            .float2(Float(size.width), Float(size.height)),
                            .float(Float(time))
                        ),
                        maxSampleOffset: size
                    )
                    .saturation(2)
                    
                    .blur(radius: 18, opaque: true)
                    .scaleEffect(1.2)
                    .frame(width: size.width, height: size.height)
                    .clipped()
                    .scaleEffect(scale * 2)

                    .frame(width: geometry.size.width, height: geometry.size.height)
            }
        }
        .clipped()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func artwork(size: CGSize, time: TimeInterval) -> some View {
        let side = max(size.width, size.height)
        // Work in a small surface; the final blur hides the upscaling.
        return ZStack {
            Color.black
            artworkLayer(imageName: imageName, side: side * 1.6, angle: time * 3)
            artworkLayer(imageName: secondImageName ?? imageName, side: side * 0.8, angle: -time * 5 + 90)
            artworkLayer(imageName: imageName, side: side * 0.5, angle: time * 7 + 180)
                .offset(x: cos(time * 0.09) * side * 0.28,
                        y: sin(time * 0.09) * side * 0.28)
            artworkLayer(imageName: secondImageName ?? imageName, side: side * 0.25, angle: -time * 9 + 270)
                .offset(x: sin(time * 0.12) * side * 0.38,
                        y: cos(time * 0.12) * side * 0.38)
        }
        .frame(width: size.width, height: size.height)
        .clipped()
        .drawingGroup(opaque: true)
    }

    private func artworkLayer(imageName: String, side: CGFloat, angle: Double) -> some View {
        Image(imageName)
            .resizable()
            .scaledToFill()
            .frame(width: side, height: side)
            .clipped()
            .rotationEffect(.degrees(angle))
    }
}

#Preview {
    MusicBackgroundView(imageName: "SampleProfile1", secondImageName: "SampleProfile2")
        .ignoresSafeArea()
}
