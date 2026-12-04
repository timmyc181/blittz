import SwiftData
import SwiftUI

struct SettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    let accountEmail: String?

    var body: some View {
        NavigationStack {
            List {
                NavigationLink {
                    List {
                        LabeledContent("Email", value: accountEmail ?? "Unavailable")
                    }
                    .navigationTitle("Google Account")
                } label: {
                    settingsLabel("Google Account", symbol: "person.crop.circle.fill",
                                  top: Color("TileBlueTop"), bottom: Color("TileBlueBottom"))
                }
                NavigationLink {
                    RosterSettingsView()
                } label: {
                    settingsLabel("Bigs and Littles", symbol: "person.2.fill",
                                  top: Color("TileGreenTop"), bottom: Color("TileGreenBottom"))
                }
                NavigationLink {
                    WeightSettingsView()
                } label: {
                    settingsLabel("Weights", symbol: "slider.horizontal.3",
                                  top: Color("TileCoralTop"), bottom: Color("TileCoralBottom"))
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                Button(role: .close) { dismiss() }
            }
        }
    }

    private func settingsLabel(_ title: LocalizedStringKey, symbol: String, top: Color, bottom: Color) -> some View {
        Label {
            Text(title).fontWeight(.semibold)
        } icon: {
            Image(systemName: symbol)
                .resizable()
                .scaledToFit()
                .symbolRenderingMode(.monochrome)
                .fontWeight(.semibold)
                .frame(width: 16, height: 16)
                .foregroundStyle(.white)
                .frame(width: 28, height: 28)
                .background(
                    LinearGradient(colors: [top, bottom], startPoint: .top, endPoint: .bottom),
                    in: RoundedRectangle(cornerRadius: 7, style: .continuous)
                )
                .accessibilityHidden(true)
        }
    }
}

private struct WeightSettingsView: View {
    @State private var weights = MatchWeights.load()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @GestureState private var drag: CategoryDrag?
    @ScaledMetric(relativeTo: .subheadline) private var labelHeight = 32.0
    private let categories = MatchWeight.allCases
    private let bandSpacing: CGFloat = 2
    private let bandInset: CGFloat = 3
    private let minimumDragHeight: CGFloat = 140

    private struct CategoryDrag {
        let category: MatchWeight
        let change: Double
    }

    private var displayedWeights: MatchWeights {
        var current = weights
        if let drag {
            current[drag.category] += drag.change
        }
        return current
    }

    var body: some View {
        let gapHeight = bandSpacing * CGFloat(categories.count - 1)
        let fixedHeight = labelHeight * CGFloat(categories.count) + gapHeight + 2 * bandInset
        GeometryReader { bounds in
            let available = max(minimumDragHeight, bounds.size.height - fixedHeight)
            let current = displayedWeights
            let total = current.total
            let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
            ScrollView {
                VStack(spacing: bandSpacing) {
                    ForEach(categories, id: \.self) { category in
                        let share = total > 0 ? current[category] / total : 1 / Double(categories.count)
                        let percentage = total > 0 ? Int((share * 100).rounded()) : 0
                        HStack(spacing: 8) {
                            Text(category.rawValue)
                            Text(percentage.formatted())
                                .monospacedDigit()
                                .opacity(0.25)
                                .blendMode(.plusDarker)
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 20)
                        .frame(maxWidth: .infinity)
                        .frame(height: labelHeight + share * available)
                        .background(category.color.opacity(0.9), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .contentShape(Rectangle())
                        .highPriorityGesture(
                            DragGesture(coordinateSpace: .global)
                                .updating($drag) { value, state, _ in
                                    state = CategoryDrag(category: category, change: change(for: value, in: available))
                                }
                                .onEnded { value in
                                    adjust(category, by: change(for: value, in: available))
                                }
                        )
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(category.rawValue)
                        .accessibilityValue("\(percentage) out of 100")
                        .accessibilityAdjustableAction { direction in
                            switch direction {
                            case .increment: adjust(category, by: 1)
                            case .decrement: adjust(category, by: -1)
                            @unknown default: break
                            }
                        }
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 24 - bandInset, style: .continuous))
                .padding(bandInset)
                .glassEffect(.clear.interactive(), in: shape)
                .background(.white, in: shape)
                .animation(reduceMotion ? nil : .interactiveSpring(response: 0.16, dampingFraction: 1), value: current.values)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .padding(16)
        .navigationTitle("Weights")
    }

    private func change(for drag: DragGesture.Value, in height: CGFloat) -> Double {
        drag.translation.height / height * MatchWeights.range.upperBound
    }

    private func adjust(_ category: MatchWeight, by change: Double) {
        weights[category] += change.rounded()
        weights.save()
    }
}

private struct RosterSettingsView: View {
    @Query(sort: \Person.name) private var people: [Person]
    @State private var selection: PersonType = .big

    var body: some View {
        let roster = people.filter { $0.role.lowercased() == selection.rawValue }

        List {
            Picker("Role", selection: $selection) {
                Text("Bigs").tag(PersonType.big)
                Text("Littles").tag(PersonType.little)
            }
            .pickerStyle(.segmented)
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets())

            Section {
                if roster.isEmpty {
                    Text(selection == .big ? "No Bigs yet" : "No Littles yet")
                        .foregroundStyle(.secondary)
                }
                ForEach(roster) { person in
                    PersonListItem(person: person, description: person.year)
                }
            }

        }
        .listSectionSpacing(.compact)
        .contentMargins(.top, 0)
        .navigationTitle("Bigs and Littles")
        
    }
}

#Preview("Weight Settings") {
    NavigationStack {
        WeightSettingsView()
    }
}

#Preview("Bigs and Littles") {
    NavigationStack {
        RosterSettingsView()
    }
}

