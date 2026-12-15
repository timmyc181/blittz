import SwiftUI

struct MatchSheet: View {
    @Environment(\.dismiss) private var dismiss
    let match: Match

    var body: some View {
        let weights = match.round.matchWeights
        let breakdown = RoundMatching.breakdown(for: match)
        NavigationStack {
            List {
                Section {
                    pairHeader
                        .frame(maxWidth: 480)
                        .frame(maxWidth: .infinity)
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }

                Section {
                    MatchScoreCard(score: match.score, maximum: weights.total, breakdown: breakdown)
                        .padding(.vertical, 6)
                }

                MatchCategoriesSection(weights: weights, breakdown: breakdown,
                                       isEstimated: match.scoreBreakdown == nil && breakdown != nil)
            }
            .listStyle(.insetGrouped)
            .contentMargins(.top, 0)
            .toolbar {
                Button(role: .close) { dismiss() }
            }
        }
    }

    private var pairHeader: some View {
        VStack(spacing: 24) {
            MatchPortraitPair(big: match.big, little: match.little)
                .padding(.top, 20)

            HStack(alignment: .top, spacing: 16) {
                MatchPersonLabel(person: match.big, role: .big)
                    .frame(maxWidth: .infinity)
                MatchPersonLabel(person: match.little, role: .little)
                    .frame(maxWidth: .infinity)
            }
            .font(.title)
            .multilineTextAlignment(.center)
        }
    }

}

private struct MatchPortraitPair: View {
    let big: Person
    let little: Person

    var body: some View {
        GeometryReader { bounds in
            let diameter = bounds.size.height
            let radius = diameter * 0.08
            let margin = ceil(radius * 4)
            Canvas { context, size in
                guard let bigPhoto = context.resolveSymbol(id: PersonType.big),
                      let littlePhoto = context.resolveSymbol(id: PersonType.little) else { return }
                let left = CGRect(x: margin, y: margin, width: diameter, height: diameter)
                let right = left.offsetBy(dx: size.width - 2 * margin - diameter, dy: 0)
                let bigFrame = context.environment.layoutDirection == .leftToRight ? left : right
                let littleFrame = context.environment.layoutDirection == .leftToRight ? right : left

                var glow = context
                glow.opacity = 0.45
                glow.addFilter(.blur(radius: radius))
                glow.translateBy(x: 0, y: radius)
                glow.draw(bigPhoto, in: bigFrame)
                glow.draw(littlePhoto, in: littleFrame)

                // Isolate the cutout so it only clears the rear photo.
                context.drawLayer { photos in
                    photos.draw(bigPhoto, in: bigFrame)
                    photos.blendMode = .destinationOut
                    photos.fill(Path(ellipseIn: littleFrame.insetBy(dx: -4, dy: -4)), with: .color(.black))
                    photos.blendMode = .normal
                    photos.draw(littlePhoto, in: littleFrame)
                }
            } symbols: {
                portrait(big, diameter: diameter, role: .big)
                portrait(little, diameter: diameter, role: .little)
            }
            .padding(-margin)
        }
        .aspectRatio(1.75, contentMode: .fit)
        .frame(maxWidth: 280, maxHeight: 160)
        .accessibilityHidden(true)
    }

    private func portrait(_ person: Person, diameter: CGFloat, role: PersonType) -> some View {
        // Give Canvas one symbol per role, even as the image loader changes child IDs.
        ZStack {
            PersonImage(person: person)
        }
        .frame(width: diameter, height: diameter)
        .clipShape(Circle())
        .tag(role)
    }
}

#Preview {
    PreviewView(matched: true) { round in
        if let match = round.matches.first {
            MatchSheet(match: match)
        }
    }
}
