import SwiftUI
import SwiftData
import UIKit

struct RoundSummaryCard: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Person.name) private var people: [Person]
    @State private var sheet: RequestSheet?
    @State private var showingShareError = false

    let form: RoundRequestForm
    let round: Round
    let refreshResponses: () async -> Void

    var body: some View {
        let progress = round.responseProgress(for: people)
        let received = progress.completed.count
        let total = received + progress.pending.count

        VStack(spacing: 24) {
            RosterIllustration(people: portraits)

            VStack(spacing: 0) {
                Text("Match requests")
                    .font(.title3.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                Button {
                    sheet = .responses
                } label: {
                    HStack(spacing: 4) {
                        Text("\(received)/\(total) complete").monospacedDigit()
                        Image(systemName: "chevron.right").font(.caption.weight(.semibold))
                    }
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(minHeight: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("View form responses")
                .accessibilityValue("\(received) of \(total) responses")
            }

            Button(action: shareForm) {
                HStack(spacing: 7) {
                    if form.isCreating {
                        ProgressView().controlSize(.small)
                    } else {
                        Image(systemName: "square.and.arrow.up")
                    }
                    Text("Share form")
                }
                .font(.headline)
            }
            .controlSize(.large)
            .buttonStyle(.glassProminent)
        }
        .multilineTextAlignment(.center)
        .disabled(form.isCreating)
        .frame(maxWidth: .infinity)
        .sheet(item: $sheet) { destination in
            switch destination {
            case .responses:
                RoundResponsesSheet(pending: progress.pending, completed: progress.completed)
                    .task { await refreshResponses() }
                    .refreshable { await refreshResponses() }
            case .share(let url):
                FormShareSheet(url: url)
            }
        }
        .alert("Couldn’t share the match request form", isPresented: $showingShareError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(form.message ?? "Please try again.")
        }
    }

    private var portraits: [Person] {
        let pictured = people.filter { !$0.imageName.isEmpty || !IntakePhotoLink.links(in: $0.photoURL).isEmpty }
        let participants = pictured.filter(\.isRoundParticipant)
        let others = pictured.filter { !$0.isRoundParticipant }
        return Array((participants + others).prefix(3))
    }

    private func shareForm() {
        Task {
            await form.create(for: round, in: context)
            guard round.modelContext === context, !round.isDeleted else { return }
            if let url = round.requestFormURL {
                sheet = .share(url)
            } else {
                showingShareError = true
            }
        }
    }

    private enum RequestSheet: Hashable, Identifiable {
        case responses
        case share(URL)

        var id: Self { self }
    }
}

private struct RosterIllustration: View {
    let people: [Person]

    private let bars: [(width: CGFloat, fill: CGFloat)] = [(55, 36), (38, 24), (46, 30)]

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(Array(zip(people, bars)), id: \.0.persistentModelID) { person, bar in
                HStack(spacing: 9) {
                    PersonImage(person: person)
                        .frame(width: 22, height: 22)
                        .clipShape(.rect(cornerRadius: 5))
                    Capsule()
                        .fill(.quaternary)
                        .frame(width: bar.width, height: 7)
                        .overlay(alignment: .leading) {
                            Capsule().fill(.tertiary).frame(width: bar.fill)
                        }
                        .opacity(0.4)
                }
            }
        }
        .rotationEffect(.degrees(-3))
        .accessibilityHidden(true)
    }
}

private struct FormShareSheet: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

#Preview("Match request form") {
    PreviewView(requestsComplete: false) { round in
        RoundSummaryCard(form: RoundRequestForm(), round: round, refreshResponses: {})
            .padding()
            .frame(maxHeight: .infinity)
            .background(Color(uiColor: .systemGroupedBackground))
    }
}
