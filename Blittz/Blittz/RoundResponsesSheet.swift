import SwiftUI

struct RoundResponsesSheet: View {
    @Environment(\.dismiss) private var dismiss
    let pending: [Person]
    let completed: [Person]

    var body: some View {
        NavigationStack {
            List {
                responseSection("Awaiting response", people: pending)
                responseSection("Completed", people: completed, opacity: 0.6)
            }
            .environment(\.defaultMinListRowHeight, 52)
            .navigationTitle("Form responses")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                Button(role: .close) { dismiss() }
            }
        }
    }

    @ViewBuilder
    private func responseSection(_ title: String, people: [Person], opacity: Double = 1) -> some View {
        if !people.isEmpty {
            Section {
                ForEach(people) { person in
                    PersonListItem(person: person, imageSize: 30)
                        .opacity(opacity)
                        .listRowInsets(.vertical, 5)
                }
            } header: {
                HStack {
                    Text(title)
                    Spacer()
                    Text(people.count, format: .number)
                        .monospacedDigit()
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}
