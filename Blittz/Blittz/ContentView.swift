import SwiftUI
import SwiftData
import OSLog

struct ContentView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Week.weekNumber) private var weeks: [Week]
    @State private var scrollPosition = ScrollPosition(idType: PersistentIdentifier.self)
    @State private var pendingWeekID: PersistentIdentifier?

    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                ScrollView(.horizontal) {
                    LazyHStack(spacing: 0) {
                        ForEach(weeks) { week in
                            WeekView(week: week)
                                .containerRelativeFrame(.horizontal)
                                .id(week.persistentModelID)
                        }
                    }
                    .scrollTargetLayout()
    
                }
                .scrollTargetBehavior(.paging)
                .scrollPosition($scrollPosition)
                .onChange(of: weeks.map(\.persistentModelID)) { _, weekIDs in
                    guard let pendingWeekID, weekIDs.contains(pendingWeekID) else { return }
    
                    // Wait until the query includes the saved week before targeting its page.
                    withAnimation {
                        scrollPosition.scrollTo(id: pendingWeekID, anchor: .leading)
                    }
                    self.pendingWeekID = nil
                }
                .scrollIndicators(.hidden, axes: .horizontal)
                .scrollEdgeEffectHidden()
    

            }
            .background {
                ZStack(alignment: .top) {
                    Color.background

                    Ellipse()
                        .fill(Color(red: 1, green: 0.72, blue: 0.22).opacity(colorScheme == .dark ? 0.15 : 0.35))
                        .frame(height: 220)
                        .blur(radius: 70)
                        .offset(y: -130)
                }
                .ignoresSafeArea()
                .allowsHitTesting(false)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Add Week", systemImage: "plus", action: addWeek)
                        .tint(.primary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("More", systemImage: "ellipsis") {}
                        .tint(.primary)
                }
            }
        }
    }

    private func addWeek() {
        do {
            var descriptor = FetchDescriptor<Week>(
                sortBy: [SortDescriptor(\Week.weekNumber, order: .reverse)]
            )
            descriptor.fetchLimit = 1
            let latestWeek = try modelContext.fetch(descriptor).first
            let week = Week(weekNumber: (latestWeek?.weekNumber ?? 0) + 1)
            modelContext.insert(week)

            do {
                try modelContext.save()
                pendingWeekID = week.persistentModelID
            } catch {
                modelContext.delete(week)
                throw error
            }
        } catch {
            Logger(subsystem: "Blittz", category: "Persistence")
                .error("Failed to add week: \(error.localizedDescription)")
        }
    }
}


#Preview {
    PreviewView {
        ContentView()
    }
}
