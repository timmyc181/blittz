import SwiftUI
import SwiftData
import SmoothGradient

struct PersonSheet: View {
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \Round.roundNumber, order: .reverse) private var rounds: [Round]
    @Query private var people: [Person]
    let person: Person

    @State private var imageColor: Color = .clear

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
        .presentationBackground(alignment: .top) {
            SmoothLinearGradient(
                from: imageColor.opacity(0.3),
                to: imageColor.opacity(0),
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 300)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .task(id: person.imageName) {
            imageColor = .clear
            let dominant = await PaletteExtractor.shared.dominant(from: person.imageName)
            guard !Task.isCancelled else { return }
            
            withAnimation {
                imageColor = dominant?.color ?? .clear
            }
        }
    }

    private struct RequestsInRound: Identifiable {
        let round: Round
        let choices: [(label: String, rank: Int)]
        var id: PersistentIdentifier { round.persistentModelID }
    }

    private var requestHistory: [RequestsInRound] {
        rounds.compactMap { round in
            guard let ballots = try? round.loadRequestBallots(),
                  let choices = ballots.rankedChoices(for: person.requestLabel) else { return nil }
            return RequestsInRound(round: round, choices: choices)
        }
    }

    private var sheetContent: some View {
        let pairings = rounds.flatMap { $0.matches.filter { $0.big == person || $0.little == person } }
        let requests = requestHistory
        let roster = Dictionary(grouping: people, by: \.requestLabel)

        return List {
            Section {
                PersonSheetHeader(person: person)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }

            Section("Pairings") {
                if pairings.isEmpty {
                    Text("No pairings yet").foregroundStyle(.secondary)
                }
                ForEach(pairings) { match in
                    PersonListItem(person: match.big == person ? match.little : match.big,
                                   description: "Round \(match.round.roundNumber)")
                }
            }

            if requests.isEmpty {
                Section("Requests") {
                    Text("No saved requests yet").foregroundStyle(.secondary)
                }
            }
            ForEach(requests) { entry in
                Section("Requests · Round \(entry.round.roundNumber)") {
                    if entry.choices.isEmpty {
                        Text("No preferences listed").foregroundStyle(.secondary)
                    }
                    ForEach(entry.choices, id: \.label) { choice in
                        if let candidates = roster[choice.label], candidates.count == 1, let target = candidates.first {
                            PrefListItem(person: target, rank: choice.rank)
                        } else {
                            LabeledContent(choice.label, value: choice.rank.formatted())
                        }
                    }
                }
            }
        }
        .contentMargins(.top, 0)
    }
}

private struct PersonSheetHeader: View {
    let person: Person

    var body: some View {
        VStack {
            PersonImage(person: person, portraitDiameter: 176)
                .accessibilityHidden(true)

            Text(person.name)
                .font(.title.bold())
                .padding(.top, 24)

            Text([person.year, person.role].filter { !$0.isEmpty }.joined(separator: " "))
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.bottom, 24)
    }
}

extension Color {
    init(hex: UInt, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xff) / 255,
            green: Double((hex >> 08) & 0xff) / 255,
            blue: Double((hex >> 00) & 0xff) / 255,
            opacity: alpha
        )
    }
}

extension Comparable {
    func clamped(to limits: ClosedRange<Self>) -> Self {
        min(max(self, limits.lowerBound), limits.upperBound)
    }
}

#Preview {
    PreviewView(matched: true) { round in
        if let person = round.matches.first?.big {
            PersonSheet(person: person)
        }
    }
}
