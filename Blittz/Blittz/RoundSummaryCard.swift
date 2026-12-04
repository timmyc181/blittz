import SwiftUI
import SwiftData
import UIKit

struct RoundSummaryCard: View {
    @Environment(\.modelContext) private var context
    let form: RoundRequestForm
    @State private var showingResponses = false
    @State private var newlyCreatedForm: FormShare?
    @Query(sort: \Person.name) private var people: [Person]
    let round: Round
    let refreshResponses: () async -> Void

    var body: some View {
        let progress = round.responseProgress(for: people)
        let total = progress.pending.count + progress.completed.count
        Group {
            if let url = round.requestFormURL {
                let received = progress.completed.count
                RoundRequestProgressView(
                    count: "\(received)/\(total)",
                    fraction: total > 0 ? CGFloat(received) / CGFloat(total) : 0,
                    accessibilityCount: "\(received) of \(total) responses",
                    url: url,
                    showResponses: { showingResponses = true }
                )
            } else {
                NewRoundRequestView(isCreating: form.isCreating, share: createAndShare) {
                    if form.isCreating {
                        HStack {
                            ProgressView()
                            Text("Creating form…")
                        }
                    } else {
                        Label("Share", systemImage: "square.and.arrow.up")
                    }
                } status: {
                    if let message = form.message {
                        Text(message).font(.callout).foregroundStyle(.secondary)
                    }
                }
            }
        }
        .sheet(item: $newlyCreatedForm) { form in
            FormShareSheet(url: form.url)
        }
        .sheet(isPresented: $showingResponses) {
            RoundResponsesSheet(pending: progress.pending, completed: progress.completed)
                .task { await refreshResponses() }
                .refreshable { await refreshResponses() }
        }
        .padding()
        .background(Color("CardBackground"), in: RoundedRectangle(cornerRadius: 26))

    }

    private func createAndShare() {
        Task {
            await form.create(for: round, in: context)
            guard round.modelContext === context, !round.isDeleted,
                  let url = round.requestFormURL else { return }
            newlyCreatedForm = FormShare(url: url)
        }
    }
}

private struct NewRoundRequestView<ShareLabel: View, Status: View>: View {
    let isCreating: Bool
    let share: () -> Void
    @ViewBuilder let shareLabel: () -> ShareLabel
    @ViewBuilder let status: () -> Status

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Match request form").font(.headline)
            Button(action: share) {
                shareLabel()
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
            }
            .controlSize(.large)
            .buttonStyle(.borderedProminent)
            .tint(.accentColor)
            .disabled(isCreating)
            status()
        }
    }
}

private struct RoundRequestProgressView: View {
    let count: String
    let fraction: CGFloat
    let accessibilityCount: String
    let url: URL
    let showResponses: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: showResponses) {
                HStack(spacing: 12) {
                    ZStack {
                        Circle().strokeBorder(Color.accentColor.opacity(0.18), lineWidth: 6)
                        Circle()
                            .inset(by: 3)
                            .trim(from: 0, to: fraction)
                            .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                    }
                    .frame(width: 36, height: 36)
                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Text(count)
                            .font(.system(.largeTitle, design: .rounded, weight: .bold))
                            .monospacedDigit()
                        Text("responses").font(.subheadline).foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(accessibilityCount)
            ShareLink(item: url) {
                
                Label("Share match request form", systemImage: "square.and.arrow.up").labelStyle(.iconOnly)
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(Color.accent.opacity(0.1)))
            }
        }
    }
}

private struct FormShare: Identifiable {
    let url: URL
    var id: URL { url }
}

// Present sharing as soon as the first form creation returns its participant URL.
private struct FormShareSheet: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

#Preview("Form not created") {
    PreviewView(requestsComplete: false, formCreated: false) { round in
        RoundSummaryCard(form: RoundRequestForm(), round: round, refreshResponses: {}).padding()
    }
}

#Preview("Collecting responses") {
    PreviewView(requestsComplete: false) { round in
        RoundSummaryCard(form: RoundRequestForm(), round: round, refreshResponses: {})
            .padding()
    }
}
