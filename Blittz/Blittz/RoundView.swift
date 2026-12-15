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

    private var readyToMatch: Bool { (try? SubmittedRound(round, roster: people)) != nil }

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: 20) {
                    if round.matches.isEmpty {
                        Spacer(minLength: 0)
                        RoundSummaryCard(form: form, round: round, refreshResponses: refreshResponses)
                        if readyToMatch {
                            Button(action: makeMatches) {
                                Label("Make Matches", systemImage: "person.2.fill")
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
                            ForEach(round.matches) { match in
                                MatchView(match: match)
                            }
                        }
                    }
                }
                .padding(20)
                .frame(maxWidth: .infinity, minHeight: geometry.size.height, alignment: .top)
                .animation(reduceMotion ? .easeInOut(duration: 0.2) : .smooth(duration: 0.45), value: round.matches.count)
            }
            .refreshable { await refreshResponses() }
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
        await form.importResponses(for: round, in: modelContext)
    }

    private func makeMatches() {
        do {
            guard let message = try RoundMatching.generate(for: SubmittedRound(round, roster: people), in: modelContext) else { return }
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
