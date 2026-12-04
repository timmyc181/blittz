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
                    Label("Google Account", systemImage: "person.crop.circle")
                        .fontWeight(.semibold)
                        .foregroundStyle(.primary)
                        .tint(.primary)
                }
                NavigationLink {
                    RosterSettingsView()
                } label: {
                    Label("Bigs and Littles", systemImage: "person.2")
                        .fontWeight(.semibold)
                        .foregroundStyle(.primary)
                        .tint(.primary)
                }
                NavigationLink {
                    WeightSettingsView()
                } label: {
                    Label("Weights", systemImage: "slider.horizontal.3")
                        .fontWeight(.semibold)
                        .foregroundStyle(.primary)
                        .tint(.primary)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                Button(role: .close) { dismiss() }
            }
        }
    }
}

private struct WeightSettingsView: View {
    @State private var weights = MatchWeights.load()
    @GestureState private var drag: DividerDrag?
    @ScaledMetric(relativeTo: .subheadline) private var labelHeight = 32.0
    private let categories = MatchWeight.allCases

    private struct DividerDrag {
        let index: Int
        let distance: CGFloat
    }

    var body: some View {
        GeometryReader { bounds in
            let height = max(bounds.size.height, labelHeight * CGFloat(categories.count) + 140)
            let available = height - labelHeight * CGFloat(categories.count)
            let current = drag.map { adjusted(at: $0.index, distance: $0.distance, available: available) } ?? weights
            let unit = available / max(current.total, 1)
            let heights = categories.map {
                labelHeight + (current.total == 0 ? available / CGFloat(categories.count) : current[$0] * unit)
            }

            ScrollView {
                ZStack(alignment: .top) {
                    VStack(spacing: 0) {
                        ForEach(categories.indices, id: \.self) { index in
                            let category = categories[index]
                            HStack {
                                Text(category.rawValue)
                                Spacer()
                                Text(current[category].formatted())
                                    .monospacedDigit()
                            }
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 20)
                            .frame(height: heights[index])
                            .background(category.color)
                            .accessibilityElement(children: .combine)
                        }
                    }

                    ForEach(0..<(categories.count - 1), id: \.self) { index in
                        let boundary = heights.prefix(index + 1).reduce(0, +)
                        let hitHeight = min(44, heights[index], heights[index + 1])
                        Capsule()
                            .fill(.black.opacity(0.5))
                            .frame(width: 32, height: 4)
                            .frame(maxWidth: .infinity)
                            .frame(height: hitHeight)
                            .contentShape(Rectangle())
                            .gesture(
                                DragGesture(minimumDistance: 0, coordinateSpace: .named("weightEditor"))
                                    .updating($drag) { value, state, _ in
                                        state = DividerDrag(index: index, distance: value.translation.height)
                                    }
                                    .onEnded { value in
                                        commit(at: index, distance: value.translation.height, available: available)
                                    }
                            )
                            .accessibilityElement()
                            .accessibilityLabel("Divider between \(categories[index].rawValue) and \(categories[index + 1].rawValue)")
                            .accessibilityValue(current[categories[index]].formatted())
                            .accessibilityAdjustableAction { direction in
                                let step = available / editingWeights.total
                                switch direction {
                                case .increment: commit(at: index, distance: step, available: available)
                                case .decrement: commit(at: index, distance: -step, available: available)
                                @unknown default: break
                                }
                            }
                            .offset(y: boundary - hitHeight / 2)
                    }
                }
                .coordinateSpace(name: "weightEditor")
                .clipShape(RoundedRectangle(cornerRadius: 24))
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .padding(16)
        .navigationTitle("Weights")
    }

    private var editingWeights: MatchWeights {
        weights.total == 0 ? MatchWeights() : weights
    }

    private func adjusted(at index: Int, distance: CGFloat, available: CGFloat) -> MatchWeights {
        var result = editingWeights
        let upper = categories[index]
        let lower = categories[index + 1]
        let maximum = MatchWeights.range.upperBound
        let delta = (distance * result.total / available).rounded()
        let transfer = min(max(delta, -result[upper], result[lower] - maximum),
                           result[lower], maximum - result[upper])
        guard transfer != 0 else { return weights }
        result[upper] += transfer
        result[lower] -= transfer
        return result
    }

    private func commit(at index: Int, distance: CGFloat, available: CGFloat) {
        weights = adjusted(at: index, distance: distance, available: available)
        weights.save()
    }
}

private extension MatchWeight {
    var color: Color {
        switch self {
        case .requests: Color(red: 1, green: 0.46, blue: 0.57)
        case .personality: Color(red: 1, green: 0.65, blue: 0.36)
        case .year: Color(red: 1, green: 0.84, blue: 0.32)
        case .interests: Color(red: 0.65, green: 0.91, blue: 0.40)
        case .activities: Color(red: 0.27, green: 0.85, blue: 0.74)
        case .major: Color(red: 0.40, green: 0.74, blue: 1)
        case .hometown: Color(red: 0.76, green: 0.60, blue: 1)
        }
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
                    .padding(.vertical, 2)
                Text("Littles").tag(PersonType.little)
                    .padding(.vertical, 2)
            }
            .pickerStyle(.segmented)
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets())

            Section {
                if roster.isEmpty {
                    Text(selection == .big ? "No Bigs yet" : "No Littles yet")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(roster) { person in
                        PersonListItem(person: person, description: person.year)
                    }
                }
            }
        }
        .navigationTitle("Bigs and Littles")
    }
}
