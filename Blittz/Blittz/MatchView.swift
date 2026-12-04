import SwiftUI
import SwiftData
import UniformTypeIdentifiers

private nonisolated struct MatchCardDrag: Codable, Transferable {
    let matchID: PersistentIdentifier
    let personID: PersistentIdentifier
    let isBig: Bool

    static var transferRepresentation: some TransferRepresentation {
        CodableRepresentation(contentType: UTType(exportedAs: "app.blittz.match-card"))
            .visibility(.ownProcess)
    }
}

struct MatchView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var swapError: String?
    @State private var targetedRole: PersonType?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion


    let match: Match

    @State private var sheetOpen = false
    @State private var hasAppeared = false

    @Namespace private var animation

    var body: some View {
        ZStack {
            HStack(alignment: .center, spacing: 10) {
                card(.big)
                card(.little)
            }

            Button {
                sheetOpen = true
            } label: {
                ZStack(alignment: .bottom) {
                    Text(match.score, format: .number.precision(.fractionLength(0...2)))
                        .minimumScaleFactor(0.7)
                        .frame(width: 36, height: 36)
                        .foregroundStyle(.accent)
                        .fontWeight(.semibold)
                        .background {
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color.cardBackground.mix(with: Color.accentColor, by: 0.1))
                        }

                }
                .frame(width: 8, height: 36)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
            }
            .font(.subheadline)

            .buttonStyle(.plain)
            .matchedTransitionSource(id: "SCORE", in: animation)
            .opacity(hasAppeared ? 1 : 0)

        }

        .onAppear {
            guard !hasAppeared else { return }
            withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .smooth(duration: 0.45)) {
                hasAppeared = true
            }
        }
        .alert("Couldn’t swap matches", isPresented: Binding(
            get: { swapError != nil },
            set: { if !$0 { swapError = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(swapError ?? "")
        }
        .sheet(isPresented: $sheetOpen) {
            MatchSheet(
                big: match.big,
                little: match.little,
                score: match.score,
                maximumScore: match.round.matchWeights.total,
                bigRank: match.bigRank,
                littleRank: match.littleRank
            )
//            .presentationDetents([.fraction(0.98)])
//            .presentationDragIndicator(.visible)
//            .preferredColorScheme(.dark)
//            .navigationTransition(.zoom(sourceID: "SCORE", in: animation))
        }
    }
    private func card(_ role: PersonType) -> some View {
        let person = role == .big ? match.big : match.little
        return PersonView(person: person, type: role)
            .scaleEffect(hasAppeared || reduceMotion ? 1 : 0.75, anchor: .center)
            .opacity(hasAppeared ? 1 : 0)
            .accessibilityHint(role == .big ? "Drag onto another big to swap." : "Drag onto another little to swap.")
            .draggable(MatchCardDrag(matchID: match.persistentModelID,
                                     personID: person.persistentModelID,
                                     isBig: role == .big))
            .overlay {
                if targetedRole == role {
                    RoundedRectangle(cornerRadius: 20)
                        .strokeBorder(Color.accentColor, lineWidth: 2)
                        .allowsHitTesting(false)
                }
            }
            .dropDestination(for: MatchCardDrag.self) { items, _ in
                guard items.count == 1, let drag = items.first,
                      drag.isBig == (role == .big) else { return false }
                return swap(drag, at: role == .big ? \.big : \.little)
            } isTargeted: { hovering in
                if hovering {
                    targetedRole = role
                } else if targetedRole == role {
                    targetedRole = nil
                }
            }
    }

    private func swap(_ drag: MatchCardDrag, at slot: ReferenceWritableKeyPath<Match, Person>) -> Bool {
        guard let source = match.round.matches.first(where: { $0.persistentModelID == drag.matchID }),
              source !== match,
              source[keyPath: slot].persistentModelID == drag.personID else { return false }

        do {
            try RoundMatching.swap(source, match, at: slot, in: modelContext)
            return true
        } catch {
            swapError = error.localizedDescription
            return false
        }
    }

}

#Preview {
    PreviewView {
        MatchView(
            match: Match(
                big: Person(name: "Piper Kennedy", year: "Sophomore", imageName: "SampleProfile1"),
                little: Person(name: "Chloe Shaw", year: "Freshman", imageName: "SampleProfile2"),
                score: 65,
                bigRank: 1,
                littleRank: 1,
                round: Round(roundNumber: 1)
            )
        )
        .padding()
    }

}
