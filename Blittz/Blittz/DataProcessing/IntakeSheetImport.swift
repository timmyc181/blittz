import Foundation

@MainActor
enum IntakeSheetImport {
    static func responses(from spreadsheetID: String) async throws -> [IntakeForm.Entry] {
        let rows: [[String]]
        do {
            rows = try await GoogleFormsScript.run("readIntakeResponses", parameters: [])
        } catch {
            try Task.checkCancellation()
            rows = try await GoogleResponseSheet.rows(from: spreadsheetID)
        }
        return try parse(rows: rows)
    }

    static func parse(rows: [[String]]) throws -> [IntakeForm.Entry] {
        guard let header = rows.first else { throw IntakeForm.ImportError.empty }
        let aliases = [
            "Residency": "Hometown",
            "Favorite Hobbies/Interests (Pick up to 8!)": "Hobbies/Interests"
        ]
        return try IntakeForm.parse(rows: [header.map { aliases[$0] ?? $0 }] + rows.dropFirst())
    }
}
