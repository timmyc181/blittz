import SwiftUI
import SwiftData

struct WeekView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var matchMessage = ""
    @State private var isShowingMatchMessage = false

    let week: Week

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: 36) {
                    ScrollView(.horizontal) {
                        HStack(spacing: 40) {
                            
                            Text("Week 1")
                                .opacity(0.4)
                            Text("Week \(week.weekNumber)")
                            Text("Week 3")
                                .opacity(0.4)
                        }
                        .titleText()
                    }
                    .scrollIndicators(.hidden)
                    
                    

                    if !week.matches.isEmpty {
                        VStack(spacing: 28) {
                            ForEach(week.matches) { match in
                                MatchView(match: match)
                            }
                        }
                    } else {
                        Spacer()
                        Button(action: makeMatches) {
                            HStack {
                                Image(systemName: "person.2.fill")
                                    .symbolRenderingMode(.hierarchical)
                                Text("Make Matches")
                                    .fontWeight(.semibold)
                            }

                                .padding(8)
                        }
                        .buttonStyle(.borderedProminent)
//                        AppButton("Make Matches", icon: "person.2.fill", action: makeMatches)
                        Spacer()
                    }
                }
                .padding(20)
                .frame(minHeight: geometry.size.height, alignment: .top)
            }
        }
        .alert("Make Matches", isPresented: $isShowingMatchMessage) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(matchMessage)
        }
    }

    private func makeMatches() {
        guard week.matches.isEmpty else { return }

        var newMatches: [Match] = []
        do {
            let people = try modelContext.fetch(FetchDescriptor<Person>()).shuffled()
            guard people.count >= 2 else {
                matchMessage = "Add at least two people before making matches."
                isShowingMatchMessage = true
                return
            }

            for index in stride(from: 0, to: people.count - 1, by: 2) {
                // Scores are random placeholders; preference ranks are not calculated yet.
                let match = Match(
                    big: people[index],
                    little: people[index + 1],
                    score: Int.random(in: 0...100),
                    bigRank: 0,
                    littleRank: 0,
                    week: week
                )
                modelContext.insert(match)
                newMatches.append(match)
            }

            week.matches = newMatches
            try modelContext.save()

            if people.count.isMultiple(of: 2) == false, let unmatchedPerson = people.last {
                matchMessage = "\(unmatchedPerson.name) was left unmatched because there is an odd number of people."
                isShowingMatchMessage = true
            }
        } catch {
            week.matches = []
            for match in newMatches {
                modelContext.delete(match)
            }
            matchMessage = "Could not save matches: \(error.localizedDescription)"
            isShowingMatchMessage = true
        }
    }
}

#Preview {
    PreviewView {
        WeekView(week: Week(weekNumber: 1))
    }
}
