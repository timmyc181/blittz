import SwiftUI
import SmoothGradient

struct MatchSheet: View {
    @Environment(\.dismiss) private var dismiss

    let big: Person
    let little: Person
    let score: Int
    let bigRank: Int
    let littleRank: Int

    var body: some View {
        ZStack(alignment: .topLeading) {
            sheetContent

            Button("Back", systemImage: "chevron.backward") {
                dismiss()
            }
            .labelStyle(.iconOnly)
            .font(.body.weight(.semibold))
            .controlSize(.large)
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .tint(.primary)
            .padding(.horizontal, 16)
            .padding(.top, 8)
        }
        .colorScheme(.dark)
    }

    private var sheetContent: some View {
        ScrollView {
            VStack {
                VStack(spacing: 24) {
                    HStack(spacing: -40) {
                        profileImage(big)
                            .rotationEffect(.degrees(-2))
                            .overlay {
                                
                            }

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
                        VStack(spacing: 4) {
                            Text("Big")
                                .font(.body.weight(.medium))
                                .foregroundStyle(.tertiary)
                                .blendMode(.plusLighter)
                            Text(big.name)
                                .font(.system(.title, weight: .black).width(.condensed))
                                .fixedSize(horizontal: false, vertical: true)

                           
                        }
                        .frame(maxWidth: .infinity)

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Little")
                                .font(.body.weight(.medium))
                                .foregroundStyle(.tertiary)
                                .blendMode(.plusLighter)
                            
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
                .padding(.top, 60)
                .padding(.bottom, 40)
                
//                VStack {
//                    PersonListItem(person: big, description: "Big")
//                    PersonListItem(person: little, description: "Little")
//                }
////                .padding()
////                .background {
////                    RoundedRectangle(cornerRadius: 24)
////                        .opacity(0.1)
////                        .blendMode(.plusLighter)
////                }
////                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
//                .padding(.horizontal, 36)
//                .padding(.bottom, 20)

                VStack(alignment: .leading, spacing: 32) {
                    matchDetail(
                        title: "Pref List",
                        progress: 0.73,
                        color: Color.purple,
                        description: "1-2 match"
                    )
                    matchDetail(
                        title: "Personality",
                        progress: 0.53,
                        color: Color(red: 0.81, green: 0.91, blue: 0.32),
                        description: "This Guy loves playing pool, but True is not very good at it."
                    )
                    matchDetail(
                        title: "Year",
                        progress: 0.17,
                        color: Color.red,
                        description: "True is a freshman, this guy is a senior."
                    )
                }
                .frame(maxWidth: 424)
                .padding(.horizontal, 36)
                .padding(.top, 40)
                .padding(.bottom, 36)
                .background {
                    VStack(spacing: 0) {
                        SmoothLinearGradient(
                            from: Color.black.opacity(0),
                            to: Color.black.opacity(0),
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .frame(height: 100)
                        Color.black.opacity(0.25).ignoresSafeArea()

                    }
                    .padding(.bottom, -600)
                    .padding(.top, -100)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .fullscreenSheetBackground {
            MusicBackgroundView(imageName: big.imageName, secondImageName: little.imageName)
                .overlay(Color.black.opacity(0.35))
                .clipShape(ConcentricRectangle())

        }
        .colorScheme(.dark)
    }

    private func matchDetail(
        title: String,
        progress: Double,
        color: Color,
        description: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)

            GeometryReader { geometry in
                Capsule()
                    .fill(.primary.opacity(0.05))
                    .blendMode(.plusLighter)
                    .overlay(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.3))
                            .frame(width: geometry.size.width * progress)
                            .blendMode(.plusLighter)
                    }
            }
            .frame(height: 8)
//            .blendMode(.plusDarker)

            Text(description)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .blendMode(.plusLighter)
        }
    }

    private func profileImage(_ person: Person) -> some View {
        Image(person.imageName)
            .resizable()
            .scaledToFill()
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
        bigRank: 1,
        littleRank: 1
    )
    .background {
        MusicBackgroundView(imageName: "SampleProfile1", secondImageName: "SampleProfile2")
            .overlay(Color.black.opacity(0.35))
            .ignoresSafeArea()
    }
}

