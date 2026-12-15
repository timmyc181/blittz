import Foundation

enum RoundRequestSheet {
    static func rows(sheetID: String, formID: String?) async throws -> [[String]] {
        do {
            return try await GoogleResponseSheet.rows(from: sheetID, formatted: false)
        } catch {
            try Task.checkCancellation()
            guard let formID else { throw error }
            // The script can identify a renamed response tab from its link to the form.
            let sheetError = error
            do {
                return try await GoogleFormsScript.run("readRoundRequestRows", parameters: [formID])
            } catch {
                try Task.checkCancellation()
                throw sheetError
            }
        }
    }

    static func submissions(from rows: [[String]], roster: [Person]) throws -> [RequestSubmission] {
        func key(_ value: String) -> String {
            value.split(whereSeparator: \.isWhitespace).joined(separator: " ").lowercased()
        }
        let headers = (rows.first ?? []).map(key)
        let columns = try ["Name", "Choice 1", "Choice 2", "Choice 3"].map { title in
            let matches = headers.indices.filter { headers[$0] == key(title) }
            guard matches.count == 1, let column = matches.first else {
                throw RequestDataError("The round response tab needs exactly one “\(title)” column.")
            }
            return column
        }
        let timestampColumn = headers.firstIndex(of: "timestamp")
        let participants = roster.filter(\.isRoundParticipant)
        let byLabel = Dictionary(grouping: participants) { key($0.requestLabel) }
        let byName = Dictionary(grouping: participants) { key($0.name) }
        func rosterLabel(_ cell: String) -> String {
            let lookup = key(cell)
            let candidates = byLabel[lookup] ?? byName[lookup] ?? []
            // Leave unknown or ambiguous entries for the ballot validator to reject.
            return candidates.count == 1 ? candidates[0].requestLabel : cell
        }

        var entries: [(timestamp: Double, row: Int, submission: RequestSubmission)] = []
        for (index, row) in rows.dropFirst().enumerated() {
            guard row.contains(where: { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) else { continue }
            func cell(_ column: Int) -> String {
                column < row.count ? row[column].trimmingCharacters(in: .whitespacesAndNewlines) : ""
            }
            let name = rosterLabel(cell(columns[0]))
            let choices = columns.dropFirst().map { rosterLabel(cell($0)) }
            let time = timestampColumn.flatMap { Double(cell($0)) }
            let timestamp = time.flatMap { $0.isFinite ? $0 : nil } ?? .infinity
            entries.append((timestamp, index, RequestSubmission(name: name, choices: choices)))
        }
        // Dated responses are chronological. Undated manual entries follow in sheet order.
        return entries.sorted { ($0.timestamp, $0.row) < ($1.timestamp, $1.row) }.map(\.submission)
    }
}
