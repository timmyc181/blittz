import SwiftData
import SwiftUI

struct ShareIntakeView: View {
    @Environment(\.modelContext) private var context
    @AppStorage("onboarding.googleSheetsLink") private var responseSheetLink = ""
    @State private var counts: (bigs: Int, littles: Int)?
    @State private var files: GoogleFormsScript.Files?
    @State private var isPreparing = true
    @State private var isImporting = false
    @State private var message: String?
    let onImportComplete: () -> Void

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Image(systemName: "list.clipboard")
                        .font(.system(size: 58, weight: .light))
                        .foregroundStyle(.tint)
                        .fontWeight(.medium)
                        .symbolRenderingMode(.hierarchical)
                        .frame(maxWidth: .infinity)
                        .padding(.bottom, 28)
                        .accessibilityHidden(true)
                    Text("Intake form")
                        .font(.title.bold())
                        .accessibilityAddTraits(.isHeader)
                    Text("Send this form to your Bigs and Littles.")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
                .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 10, trailing: 0))
                .contentMargins(.top, 0)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            }

            Section {
                if files != nil {
                    HStack(spacing: 16) {
                        rosterCount("Bigs", count: counts?.bigs)
                        Divider()
                        rosterCount("Littles", count: counts?.littles)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.vertical, 4)
                    .listRowBackground(Color(uiColor: .secondarySystemBackground))
                } else if isPreparing {
                    ProgressView("Preparing form…")
                        .frame(maxWidth: .infinity)
                        .listRowBackground(Color.clear)
                } else {
                    Button("Try again") { Task { await prepareForm() } }
                        .fontWeight(.bold)
                        .buttonStyle(.glass)
                        .listRowBackground(Color.clear)
                }
            } footer: {
                if let message {
                    Text(message).font(.callout).foregroundStyle(.secondary)
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Color(uiColor: .systemBackground))
        .contentMargins(.horizontal, 28, for: .scrollContent)
        .refreshable {
            if let files { await importResponses(from: files) }
        }
        .safeAreaInset(edge: .bottom) {
            if let files {
                VStack(spacing: 12) {
                    ShareLink(item: files.url) {
                        Label("Share intake form", systemImage: "square.and.arrow.up")
                            .fontWeight(.bold)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glassProminent)

                    if let counts, counts.bigs + counts.littles > 0 {
                        Button("Continue", action: onImportComplete)
                            .fontWeight(.bold)
                            .buttonStyle(.glass)
                            .buttonSizing(.flexible)
                            .disabled(isImporting)
                    }
                }
                .padding(.horizontal, 28)
                .padding(.bottom, 12)
            }
        }
        .controlSize(.large)
        .task { if files == nil { await prepareForm() } }
    }

    private func rosterCount(_ label: LocalizedStringKey, count: Int?) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(count?.formatted() ?? "—")
                .font(.system(.largeTitle, design: .rounded, weight: .bold))
                .monospacedDigit()
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func prepareForm() async {
        isPreparing = true
        message = nil
        defer { isPreparing = false }
        do {
            let result: GoogleFormsScript.Files = try await GoogleFormsScript.run("createIntakeForm", parameters: [])
            guard result.url.scheme == "https", result.url.host == "docs.google.com",
                  !result.formID.isEmpty, !result.sheetID.isEmpty else {
                throw IntakeForm.ImportError.invalidLink
            }
            files = result
            await importResponses(from: result)
        } catch {
            if !Task.isCancelled { message = error.localizedDescription }
        }
    }

    private func importResponses(from files: GoogleFormsScript.Files) async {
        guard !isImporting else { return }
        isImporting = true
        message = nil
        defer { isImporting = false }
        do {
            let link = "https://docs.google.com/spreadsheets/d/\(files.sheetID)"
            let source = try IntakeForm.Source(link: link)
            let rows: [[String]] = try await GoogleFormsScript.run("readIntakeResponses", parameters: [])
            let entries = try IntakeForm.parse(rows: rows)
            try Task.checkCancellation()
            let result = try IntakeForm.save(entries, source: source, in: context.container)
            counts = (result.bigs, result.littles)
            responseSheetLink = link
        } catch IntakeForm.ImportError.empty {
            counts = (0, 0)
            message = "No responses yet. Pull down to refresh after someone submits the form."
        } catch {
            message = error.localizedDescription
        }
    }
}
