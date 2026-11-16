import SwiftUI

struct MatchView: View {
    let match: Match
    
    @State private var sheetOpen = false
    
    @Namespace private var animation

    private var scoreProgress: CGFloat {
        CGFloat(min(max(match.score, 0), 100)) / 100
    }

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            PersonView(person: match.big, type: .big)

            HStack(spacing: 8) {
//                Text(match.bigRank, format: .number)
//                    .foregroundStyle(.secondary)
//                    .accessibilityLabel("Big rank: \(match.bigRank)")

                Button {
                    sheetOpen = true
                } label: {
                    ZStack(alignment: .bottom) {
//                        Text(String(match.score))
//                            .frame(width: 36, height: 36)
//                            .foregroundStyle(.accent)
//                            .fontWeight(.semibold)
//                            .background {
//                                RoundedRectangle(cornerRadius: 12)
//                                    .fill(Color.accentColor.opacity(0.1))
//                            }
                        Capsule()
                            .fill(Color.accentColor.opacity(0.2))

                        Capsule()
                            .fill(Color.accentColor)
                            .frame(height: 36 * scoreProgress)
                    }
                    .frame(width: 8, height: 36)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
//                .matchedTransitionSource(id: "SCORE", in: animation)
            }
            .font(.subheadline)
            .fixedSize()

            PersonView(person: match.little, type: .little)
        }
        .fullscreenSheet(isPresented: $sheetOpen) {
            MatchSheet(
                big: match.big,
                little: match.little,
                score: match.score,
                bigRank: match.bigRank,
                littleRank: match.littleRank
            )
//            .navigationTransition(.zoom(sourceID: "SCORE", in: animation))
        }
    }
}

#Preview {
    MatchView(
        match: Match(
            big: Person(name: "Piper Kennedy", year: "Sophomore", imageName: "SampleProfile1"),
            little: Person(name: "Chloe Shaw", year: "Freshman", imageName: "SampleProfile2"),
            score: 65,
            bigRank: 1,
            littleRank: 1,
            week: Week(weekNumber: 1)
        )
    )
    .padding()
}
