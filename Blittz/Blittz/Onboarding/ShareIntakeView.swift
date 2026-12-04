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
        VStack(alignment: .leading, spacing: 20) {
            Image(systemName: "list.clipboard")
                .font(.largeTitle)
                .foregroundStyle(Color.accentColor)
                .accessibilityHidden(true)
            Text("Intake form")
                .font(.largeTitle.bold())
                .accessibilityAddTraits(.isHeader)
            Text("Send this form to your Bigs and Littles. When their responses are in, import them to build your roster.")
                .foregroundStyle(.secondary)

            
            if let files {
                List {
                    Section() {
                        HStack(spacing: 16) {
                            rosterCount("Bigs", count: counts?.bigs)
                            Divider()
                            rosterCount("Littles", count: counts?.littles)
                        }
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.vertical, 4)
                    }
                }
                .scrollContentBackground(.hidden)
                .refreshable { await importResponses(from: files) }
                Spacer()
                ShareLink(item: files.url) {
                    Label("Share intake form", systemImage: "square.and.arrow.up")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            } else if isPreparing {
                
                ProgressView("Preparing form...")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

            } else {
                Button("Try again") { Task { await prepareForm() } }
            }
            if let message {
                Text(message).font(.callout).foregroundStyle(.secondary)
            }
            
            if let files {
                Button(isImporting ? "Importing responses…" : "Import responses") {
                    Task { await importResponses(from: files) }
                }
                .buttonStyle(.bordered)
                .buttonSizing(.flexible)
                .disabled(isImporting)
            }
            if let counts, counts.bigs + counts.littles > 0 {
                Button("Continue", action: onImportComplete)    
                    .buttonStyle(.borderedProminent)
                    .buttonSizing(.flexible)
                    .disabled(isImporting)
            }
        }
        .controlSize(.large)
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color(UIColor.systemGroupedBackground).ignoresSafeArea())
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
            message = "No responses yet. Import again after someone submits the form."
        } catch {
            message = error.localizedDescription
        }
    }
}
