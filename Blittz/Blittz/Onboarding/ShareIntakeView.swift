import SwiftData
import SwiftUI

struct ShareIntakeView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("onboarding.googleSheetsLink") private var responseSheetLink = ""
    @State private var roster: IntakeForm.Roster?
    @State private var files: GoogleFormsScript.Files?
    @State private var isPreparing = true
    @State private var isRefreshing = false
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
                if roster != nil || isPreparing || isRefreshing {
                    rosterRow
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
        .listSectionSpacing(.compact)
        .scrollContentBackground(.hidden)
        .background(Color(uiColor: .systemBackground))
        .contentMargins(.horizontal, 28, for: .scrollContent)
        .refreshable {
            if let files { await refreshRoster(from: files) }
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

                    if let roster, !roster.entries.isEmpty {
                        Button("Continue") { importRoster(roster, from: files) }
                            .fontWeight(.bold)
                            .buttonStyle(.glass)
                            .buttonSizing(.flexible)
                            .disabled(isRefreshing)
                    }
                }
                .padding(.horizontal, 28)
                .padding(.bottom, 12)
            }
        }
        .controlSize(.large)
        .task { if files == nil { await prepareForm() } }
    }

    private var rosterRow: some View {
        ZStack {
            if let roster {
                HStack(spacing: 16) {
                    rosterCount(roster.bigs == 1 ? "Big" : "Bigs", count: roster.bigs)
                    Divider()
                    rosterCount(roster.littles == 1 ? "Little" : "Littles", count: roster.littles)
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.vertical, 4)
                .transition(.opacity)
            } else {
                ProgressView()
                    .controlSize(.small)
                    .padding()
                    .accessibilityLabel("Loading roster")
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity)
        .animation(reduceMotion ? nil : .snappy, value: roster != nil)
        .listRowBackground(Color(uiColor: .secondarySystemBackground))
    }

    private func rosterCount(_ label: LocalizedStringKey, count: Int) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(count.formatted())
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
            await refreshRoster(from: result)
        } catch {
            if !Task.isCancelled { message = error.localizedDescription }
        }
    }

    private func refreshRoster(from files: GoogleFormsScript.Files) async {
        guard !isRefreshing else { return }
        isRefreshing = true
        message = nil
        defer { isRefreshing = false }
        do {
            let entries = try await IntakeSheetImport.responses(from: files.sheetID)
            try Task.checkCancellation()
            roster = IntakeForm.Roster(entries)
        } catch IntakeForm.ImportError.empty {
            if !Task.isCancelled { roster = IntakeForm.Roster([]) }
        } catch {
            if !Task.isCancelled { message = error.localizedDescription }
        }
    }

    private func importRoster(_ roster: IntakeForm.Roster, from files: GoogleFormsScript.Files) {
        let link = "https://docs.google.com/spreadsheets/d/\(files.sheetID)"
        do {
            let source = try IntakeForm.Source(link: link)
            try IntakeForm.save(roster, source: source, in: context.container)
            responseSheetLink = link
            onImportComplete()
        } catch {
            message = error.localizedDescription
        }
    }
}
