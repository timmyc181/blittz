import Foundation
import Observation
import SwiftData

@MainActor @Observable
final class RoundRequestForm {
    private(set) var isCreating = false
    private(set) var message: String?

    func create(for round: Round, in context: ModelContext) async {
        guard !isCreating, round.requestFormURL == nil else { return }
        isCreating = true
        message = nil
        defer { isCreating = false }
        do {
            let people = try context.fetch(FetchDescriptor<Person>(sortBy: [SortDescriptor(\Person.name)]))
            let roster = people.filter(\.isRoundParticipant)
            guard Set(roster.map { $0.role.lowercased() }).count == 2 else {
                throw FormError("Import at least one Big and one Little to create the request form.")
            }
            let names = roster.map(\.requestLabel)
            guard Set(names).count == names.count else {
                throw FormError("Two participants have the same name and role. Give them distinct roster names before creating the form.")
            }
            let key = round.requestCreationKey ?? UUID()
            round.requestCreationKey = key
            try context.save()
            let files: GoogleFormsScript.Files = try await GoogleFormsScript.run("createRoundRequestForm", parameters: [key.uuidString, round.roundNumber, names])
            guard round.modelContext === context, !round.isDeleted else { return }
            guard files.url.scheme == "https", files.url.host == "docs.google.com",
                  !files.formID.isEmpty, !files.sheetID.isEmpty else {
                throw FormError("Google didn’t return a usable round form.")
            }
            round.requestFormID = files.formID
            round.requestSheetID = files.sheetID
            round.requestFormURL = files.url
            do { try context.save() } catch {
                round.requestFormID = nil
                round.requestSheetID = nil
                round.requestFormURL = nil
                throw error
            }
        } catch {
            message = error.localizedDescription
        }
    }

    private(set) var isImporting = false

    func importResponses(for round: Round, in context: ModelContext) async {
        guard !isImporting, round.matches.isEmpty, let sheetID = round.requestSheetID else { return }
        isImporting = true
        message = nil
        defer { isImporting = false }
        do {
            let rows = try await RoundRequestSheet.rows(sheetID: sheetID, formID: round.requestFormID)
            try Task.checkCancellation()
            guard round.modelContext === context, !round.isDeleted, round.matches.isEmpty,
                  round.requestSheetID == sheetID else { return }
            let people = try context.fetch(FetchDescriptor<Person>())
            let responses: [RequestSubmission]
            do {
                responses = try RoundRequestSheet.submissions(from: rows, roster: people)
            } catch {
                // An unreadable header in a fetched sheet invalidates its previous ballots.
                try round.recordResponses([], roster: people, in: context)
                throw error
            }
            let ballots = try round.recordResponses(responses, roster: people, in: context).get()
            message = "Imported requests from all \(ballots.count) participants."
        } catch {
            message = error.localizedDescription
        }
    }

    private struct FormError: LocalizedError {
        let errorDescription: String?
        init(_ message: String) { errorDescription = message }
    }
}
