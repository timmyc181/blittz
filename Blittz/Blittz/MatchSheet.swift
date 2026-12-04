import SwiftUI
import SmoothGradient

struct MatchSheet: View {
    @Environment(\.dismiss) private var dismiss

    let big: Person
    let little: Person
    let score: Double
    let maximumScore: Double
    let bigRank: Int
    let littleRank: Int

    var body: some View {
        NavigationStack {
            sheetContent
                .containerBackground(.clear, for: .navigation)
                .toolbar {
                    Button(role: .close) {
                        dismiss()
                    }
                }
        }
//        .colorScheme(.dark)
    }

    private var sheetContent: some View {
        ScrollView {
            VStack {
                VStack(spacing: 24) {
                    HStack(spacing: -40) {
                        profileImage(big)
                            .rotationEffect(.degrees(-2))

                        profileImage(little)
                            .rotationEffect(.degrees(2))
                            .background {
                                Circle()
                                    .padding(-4)
                                    .blendMode(.destinationOut)
                            }
//                            .offset(y: 30)

                    }
                    

                    .compositingGroup()
                    .shadow(color: .black.opacity(0.3), radius: 20, y: 18)
                    .padding(.top, 20)

                    HStack(alignment: .top, spacing: 16) {
                        VStack(alignment: .trailing, spacing: 4) {
                            Text("Big")
                                .font(.body.weight(.medium))
                                .foregroundStyle(.tertiary)
//                                .blendMode(.plusLighter)
                            Text(big.name)
                                .font(.system(.title, weight: .black).width(.condensed))
                                .fixedSize(horizontal: false, vertical: true)

                           
                        }
                        .frame(maxWidth: .infinity)

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Little")
                                .font(.body.weight(.medium))
                                .foregroundStyle(.tertiary)
//                                .blendMode(.plusLighter)
                            
                            Text(little.name)
                                .font(.system(.title, weight: .black).width(.condensed))
                                .fixedSize(horizontal: false, vertical: true)

                        }
                        .frame(maxWidth: .infinity)
                    }
                    .multilineTextAlignment(.center)
                }
                .frame(maxWidth: 440)
                .padding(.horizontal, 28)
                .padding(.bottom, 40)
                
                VStack(alignment: .leading, spacing: 32) {
                    matchDetail(
                        title: "Match score",
                        progress: maximumScore > 0 ? min(score / maximumScore, 1) : 0,
                        description: score.formatted(.number.precision(.fractionLength(0...2))) + " out of " + maximumScore.formatted()
                    )
                }
                .frame(maxWidth: 424)
                .padding(.horizontal, 36)
                .padding(.top, 40)
                .padding(.bottom, 36)
                .background {
//                    VStack(spacing: 0) {
//                        SmoothLinearGradient(
//                            from: Color.black.opacity(0),
//                            to: Color.black.opacity(0),
//                            startPoint: .top,
//                            endPoint: .bottom
//                        )
//                        .frame(height: 100)
//                        Color.black.opacity(0.2).ignoresSafeArea()
//
//                    }
//                    .padding(.bottom, -600)
//                    .padding(.top, -100)
                }
            }
        }
        .frame(maxWidth: .infinity)
//        .colorScheme(.dark)
    }

    private func matchDetail(
        title: String,
        progress: Double,
        description: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)

            GeometryReader { geometry in
                Capsule()
                    .fill(.primary.opacity(0.05))
//                    .blendMode(.plusLighter)
                    .overlay(alignment: .leading) {
                        Capsule()
                            .fill(progress >= 0.7 ? Color.green : progress >= 0.4 ? Color.orange : Color.red)
                            .frame(width: geometry.size.width * progress)
//                            .blendMode(.plusLighter)
                    }
            }
            .frame(height: 8)
//            .blendMode(.plusDarker)

            Text(description)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
//                .blendMode(.plusLighter)
        }
    }

    private func profileImage(_ person: Person) -> some View {
        PersonImage(person: person)
            .frame(maxWidth: 160, maxHeight: 160)
            .aspectRatio(1, contentMode: .fit)
            .clipShape(Circle())
    }
}

#Preview {
    MatchSheet(
        big: Person(name: "Piper Kennedy", year: "Sophomore", imageName: "SampleProfile1"),
        little: Person(name: "Chloe Shaw", year: "Freshman", imageName: "SampleProfile2"),
        score: 100,
        maximumScore: 100,
        bigRank: 1,
        littleRank: 1
    )
//    .background {
//        MusicBackgroundView(imageName: "SampleProfile1", secondImageName: "SampleProfile2")
//            .overlay(Color.black.opacity(0.35))
//            .ignoresSafeArea()
//    }
}

