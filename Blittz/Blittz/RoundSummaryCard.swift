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
                    accessibilityCount: "\(received) of \(total) responses",
                    url: url,
                    showResponses: { showingResponses = true }
                )
            } else {
                NewRoundRequestView(isCreating: form.isCreating, share: createAndShare) {
                    if form.isCreating {
                        HStack {
                            ProgressView()
                                .controlSize(.small)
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
    let accessibilityCount: String
    let url: URL
    let showResponses: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: showResponses) {
                HStack(spacing: 12) {
                    Image(systemName: "list.clipboard")
                        .resizable()
                        .scaledToFit()
                        .symbolRenderingMode(.monochrome)
                        .fontWeight(.semibold)
                        .frame(width: 24, height: 24)
                        .foregroundStyle(Color(uiColor: .secondaryLabel))
                        .frame(width: 44, height: 44)
                        .background(Color(uiColor: .quaternarySystemFill), in: RoundedRectangle(cornerRadius: 10))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Match request form")
                            .font(.headline)
                        Text("\(count) responses")
                            .font(.subheadline)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Match request form")
            .accessibilityValue(accessibilityCount)
            .accessibilityHint("Shows form responses")

            ShareLink(item: url) {
                Label("Share match request form", systemImage: "square.and.arrow.up")
                    .labelStyle(.iconOnly)
                    .fontWeight(.semibold)
                    .foregroundStyle(Color(uiColor: .secondaryLabel))
                    .frame(width: 32, height: 32)
                    .background(Color(uiColor: .quaternarySystemFill), in: Circle())
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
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
