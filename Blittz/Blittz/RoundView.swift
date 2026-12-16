import SwiftUI
import SwiftData

struct RoundView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var form = RoundRequestForm()
    @State private var matchMessage = ""
    @State private var isShowingMatchMessage = false

    @Query private var people: [Person]
    let round: Round

    private var isInitialRound: Bool { round.isInitial }

    private var initialRosterReady: Bool {
        isInitialRound && people.contains { $0.role.lowercased() == "big" }
            && people.contains { $0.role.lowercased() == "little" }
    }

    private var readyToMatch: Bool {
        isInitialRound || (try? SubmittedRound(round, roster: people)) != nil
    }

    private struct MeetingGroup: Identifiable {
        let id: PersistentIdentifier
        let title: String?
        let matches: [Match]
    }

    private var meetingGroups: [MeetingGroup] {
        let byBig = Dictionary(grouping: round.matches, by: { $0.big.persistentModelID })
        let byLittle = Dictionary(grouping: round.matches, by: { $0.little.persistentModelID })
        var shown = Set<PersistentIdentifier>()

        return round.matches.compactMap { match in
            let id = match.persistentModelID
            guard !shown.contains(id) else { return nil }
            let group: [Match]
            let title: String?
            if let twins = byBig[match.big.persistentModelID], twins.count > 1 {
                group = twins
                title = "Twins"
            } else if let coBigs = byLittle[match.little.persistentModelID], coBigs.count > 1 {
                group = coBigs
                title = "Co-bigs"
            } else {
                group = [match]
                title = nil
            }
            shown.formUnion(group.map(\.persistentModelID))
            return MeetingGroup(id: id, title: title, matches: group)
        }
    }

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: 20) {
                    if round.matches.isEmpty {
                        Spacer(minLength: 0)
                        if !isInitialRound {
                            RoundSummaryCard(form: form, round: round, refreshResponses: refreshResponses)
                        }
                        if readyToMatch {
                            Button(action: makeMatches) {
                                Label(isInitialRound ? "Make Initial Matches" : "Make Matches",
                                      systemImage: "person.2.fill")
                                    .symbolRenderingMode(.hierarchical)
                                    .fontWeight(.semibold)
                                    .padding(8)
                            }
                            .buttonStyle(.glassProminent)
                            .disabled(form.isImporting)
                            .transition(.opacity)
                        }
                        Spacer(minLength: 0)
                    } else {
                        VStack(spacing: 10) {
                            ForEach(meetingGroups) { group in
                                VStack(alignment: .leading, spacing: 10) {
                                    if let title = group.title {
                                        Text(title)
                                            .font(.headline)
                                            .accessibilityAddTraits(.isHeader)
                                            .padding(.top, 8)
                                    }
                                    ForEach(group.matches) { match in
                                        MatchView(match: match)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(20)
                .frame(maxWidth: .infinity, minHeight: geometry.size.height, alignment: .top)
                .animation(reduceMotion ? .easeInOut(duration: 0.2) : .smooth(duration: 0.45), value: round.matches.count)
            }
            .refreshable { await refreshResponses() }
            .task(id: initialRosterReady) {
                if initialRosterReady && round.matches.isEmpty { makeMatches() }
            }
            .task(id: scenePhase == .active ? round.requestSheetID : nil) {
                if scenePhase == .active { await refreshResponses() }
            }
            .scrollEdgeEffectStyle(.soft, for: .vertical)
        }
        .alert("Make Matches", isPresented: $isShowingMatchMessage) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(matchMessage)
        }
    }

    private func refreshResponses() async {
        guard !isInitialRound else { return }
        await form.importResponses(for: round, in: modelContext)
    }

    private func makeMatches() {
        do {
            let message = try isInitialRound
                ? RoundMatching.generateInitial(for: round, in: modelContext)
                : RoundMatching.generate(for: SubmittedRound(round, roster: people), in: modelContext)
            guard let message else { return }
            matchMessage = message
        } catch {
            matchMessage = error.localizedDescription
        }
        isShowingMatchMessage = true
    }
}

#Preview {
    PreviewView(matched: true) { round in
        RoundView(round: round)
            .background(Color.background.ignoresSafeArea())
    }
}
