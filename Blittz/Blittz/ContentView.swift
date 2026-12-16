import SwiftUI
import SwiftData
import OSLog

struct ContentView: View {
    var accountEmail: String? = nil
    @State private var showingSettings = false
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Round.roundNumber) private var rounds: [Round]
    @State private var scrollPosition = ScrollPosition(idType: PersistentIdentifier.self)
    @State private var pendingRoundID: PersistentIdentifier?

    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                ScrollView(.horizontal) {
                    LazyHStack(spacing: 0) {
                        ForEach(rounds) { round in
                            RoundView(round: round)
                                .containerRelativeFrame(.horizontal)
                                .id(round.persistentModelID)
                        }
                    }
                    .scrollTargetLayout()
    
                }
                .scrollTargetBehavior(.paging)
                .scrollPosition($scrollPosition)
                .onChange(of: rounds.map(\.persistentModelID)) { _, roundIDs in
                    guard let pendingRoundID, roundIDs.contains(pendingRoundID) else { return }
    
                    // Wait until the query includes the saved round before targeting its page.
                    withAnimation {
                        scrollPosition.scrollTo(id: pendingRoundID, anchor: .leading)
                    }
                    self.pendingRoundID = nil
                }
                .scrollIndicators(.hidden, axes: .horizontal)
                .scrollEdgeEffectStyle(.soft, for: .top)
                .scrollEdgeEffectStyle(.soft, for: .bottom)
    

            }
            .background {
                ZStack(alignment: .top) {
                    Color(UIColor.systemGroupedBackground)

//                    Ellipse()
//                        .fill(Color(red: 1, green: 0.72, blue: 0.22).opacity(colorScheme == .dark ? 0.15 : 0.35))
//                        .frame(height: 220)
//                        .blur(radius: 70)
//                        .offset(y: -130)
                }
                .ignoresSafeArea()
                .allowsHitTesting(false)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Previous Round", systemImage: "chevron.left") {
                        navigateRound(by: -1)
                    }
                    .tint(.primary)
                    .disabled(currentRoundIndex == 0 || rounds.isEmpty)
                    .animation(.smooth, value: currentRoundIndex == 0 || rounds.isEmpty)
                }
                ToolbarItem(placement: .bottomBar) {
                    Button("Settings", systemImage: "gearshape") {
                        showingSettings = true
                    }
                    .labelStyle(.iconOnly)
                    .tint(.primary)
                }
                ToolbarSpacer(.flexible, placement: .bottomBar)
                ToolbarItem(placement: .principal) {
                    if !rounds.isEmpty {
                        Text(rounds[currentRoundIndex].displayTitle)
                            .font(.headline)
                            .contentTransition(.numericText(value: Double(rounds[currentRoundIndex].roundNumber)))
                            .animation(.smooth, value: rounds[currentRoundIndex].roundNumber)
                            .accessibilityAddTraits(.isHeader)
                    }
                }
                if isLastRound {
                    ToolbarItem(id: "addRound", placement: .topBarTrailing) {
                        Button("Add Round", systemImage: "plus") {
                            addRound()
                        }
                        .tint(.primary)
                    }
                } else {
                    ToolbarItem(id: "nextRound", placement: .topBarTrailing) {
                        Button("Next Round", systemImage: "chevron.right") {
                            navigateRound(by: 1)
                        }
                        .tint(.primary)
                    }
                }
            }
            .sheet(isPresented: $showingSettings) {
                SettingsSheet(accountEmail: accountEmail)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.hidden)
            }
            .animation(.smooth, value: isLastRound)
            .task { prepareInitialRound() }
        }
    }

    private var currentRoundIndex: Int {
        let visibleID = scrollPosition.viewID(type: PersistentIdentifier.self)
        return rounds.firstIndex { $0.persistentModelID == visibleID } ?? 0
    }

    private var isLastRound: Bool {
        rounds.isEmpty || currentRoundIndex == rounds.count - 1
    }

    private func navigateRound(by offset: Int) {
        let index = currentRoundIndex + offset
        guard rounds.indices.contains(index) else { return }

        withAnimation {
            scrollPosition.scrollTo(id: rounds[index].persistentModelID, anchor: .leading)
        }
    }

    private func prepareInitialRound() {
        do {
            guard let round = try RoundMatching.prepareInitialRound(in: modelContext) else { return }
            let id = round.persistentModelID
            if rounds.contains(where: { $0.persistentModelID == id }) {
                scrollPosition.scrollTo(id: id, anchor: .leading)
            } else {
                pendingRoundID = id
            }
        } catch {
            Logger(subsystem: "Blittz", category: "Persistence")
                .error("Failed to prepare initial round: \(error.localizedDescription)")
        }
    }

    private func addRound() {
        do {
            var descriptor = FetchDescriptor<Round>(
                sortBy: [SortDescriptor(\Round.roundNumber, order: .reverse)]
            )
            descriptor.fetchLimit = 1
            let latestRound = try modelContext.fetch(descriptor).first
            let round = Round(roundNumber: (latestRound?.roundNumber ?? 0) + 1)
            modelContext.insert(round)

            do {
                try modelContext.save()
                pendingRoundID = round.persistentModelID
            } catch {
                modelContext.delete(round)
                throw error
            }
        } catch {
            Logger(subsystem: "Blittz", category: "Persistence")
                .error("Failed to add round: \(error.localizedDescription)")
        }
    }
}


#Preview {
    PreviewView {
        ContentView()
    }
}
