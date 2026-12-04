import Foundation
import SwiftData

enum IntakeForm {
    struct Source: Sendable {
        let spreadsheetID: String
        let sheetID: String?

        var id: String { "\(spreadsheetID)/\(sheetID ?? "Form Responses")" }

        func exportURL() throws -> URL {
            var components = URLComponents()
            components.scheme = "https"
            components.host = "docs.google.com"
            if let sheetID {
                components.path = "/spreadsheets/d/\(spreadsheetID)/export"
                components.queryItems = [
                    URLQueryItem(name: "format", value: "csv"),
                    URLQueryItem(name: "gid", value: sheetID)
                ]
            } else {
                components.path = "/spreadsheets/d/\(spreadsheetID)/gviz/tq"
                components.queryItems = [
                    URLQueryItem(name: "tqx", value: "out:csv"),
                    URLQueryItem(name: "sheet", value: "Form Responses"),
                    URLQueryItem(name: "headers", value: "1")
                ]
            }
            guard let url = components.url else { throw ImportError.invalidLink }
            return url
        }

        init(link: String) throws {
            guard let components = URLComponents(string: link.trimmingCharacters(in: .whitespacesAndNewlines)),
                  components.scheme == "https",
                  components.host?.lowercased() == "docs.google.com" else {
                throw ImportError.invalidLink
            }
            let parts = components.path.split(separator: "/")
            guard parts.count >= 3, parts[0] == "spreadsheets", parts[1] == "d",
                  parts[2].allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-" || $0 == "_") }) else {
                throw ImportError.invalidLink
            }
            spreadsheetID = String(parts[2])
            let fragmentItems = URLComponents(string: "https://example.com/?" + (components.fragment ?? ""))?.queryItems
            sheetID = components.queryItems?.first(where: { $0.name == "gid" })?.value
                ?? fragmentItems?.first(where: { $0.name == "gid" })?.value
            if let sheetID {
                guard !sheetID.isEmpty, sheetID.allSatisfy({ $0.isASCII && $0.isNumber }) else {
                    throw ImportError.invalidLink
                }
            }
        }
    }

    struct Entry: Sendable {
        let timestamp: String
        let role: String
        let name: String
        let year: String
        let hometown: String
        let major: String
        let extracurriculars: String
        let interests: String
        let personalityTraits: [String]
        let desiredTraits: [String]
        let photoURL: String

        // The form has no email or respondent ID. Name + role is its best available identity.
        var identity: String { "\(role.lowercased())|\(IntakeForm.normalized(name))" }
    }

    struct Result {
        let inserted: Int
        let updated: Int
        let bigs: Int
        let littles: Int
        let duplicateResponses: Int

        var message: String {
            var message = "Added \(inserted) people and updated \(updated)."
            if duplicateResponses > 0 {
                message += " Used the last response for \(duplicateResponses) repeated entries."
            }
            return message
        }
    }

    enum ImportError: LocalizedError {
        case invalidLink
        case inaccessible
        case httpStatus(Int)
        case invalidCSV
        case missingColumns([String])
        case invalidRow(Int, String)
        case empty
        case tooLarge

        var errorDescription: String? {
            switch self {
            case .invalidLink:
                "Enter a Google Sheets link starting with https://docs.google.com/spreadsheets/d/."
            case .inaccessible:
                "This sheet couldn't be read. Check that the link allows viewing without signing in, then try again."
            case .httpStatus(let code):
                "Google Sheets returned an error (\(code)). Please try again."
            case .invalidCSV:
                "The sheet returned an unreadable CSV file."
            case .missingColumns(let names):
                "The selected tab is missing these intake columns: \(names.joined(separator: ", "))."
            case .invalidRow(let row, let reason):
                "Row \(row): \(reason) No people were imported."
            case .empty:
                "This tab has no intake responses."
            case .tooLarge:
                "This sheet is too large to import."
            }
        }
    }

    static func download(from source: Source) async throws -> [Entry] {
        var request = URLRequest(url: try source.exportURL())
        request.timeoutInterval = 30
        let (data, response) = try await URLSession.shared.data(for: request)
        try Task.checkCancellation()
        guard let response = response as? HTTPURLResponse else { throw ImportError.inaccessible }
        if [401, 403, 404].contains(response.statusCode) { throw ImportError.inaccessible }
        guard (200..<300).contains(response.statusCode) else {
            throw ImportError.httpStatus(response.statusCode)
        }
        guard data.count <= 15_000_000 else { throw ImportError.tooLarge }
        guard response.mimeType != "text/html",
              let csv = String(data: data, encoding: .utf8),
              !csv.trimmingCharacters(in: .whitespacesAndNewlines).hasPrefix("<") else {
            throw ImportError.inaccessible
        }
        return try parse(csv: csv)
    }

    static func parse(csv: String) throws -> [Entry] {
        try parse(rows: CSV.rows(csv))
    }

    static func parse(rows: [[String]]) throws -> [Entry] {
        guard let headers = rows.first else { throw ImportError.empty }
        let expected = [
            "Timestamp", "Role", "Name", "Grade", "Hometown", "Major/Intended Major",
            "Extracurriculars/Campus Involvements Outside of Chi O", "Hobbies/Interests",
            "Which personality traits describe you best? Pick up to 5!",
            "Select the traits you are most looking for in a Big/Little! Pick up to 5",
            "Please include a solo photo of yourself!"
        ]
        let normalizedHeaders = headers.map(normalized)
        let missing = expected.filter { !normalizedHeaders.contains(normalized($0)) }
        guard missing.isEmpty else { throw ImportError.missingColumns(missing) }
        let indices = expected.compactMap { normalizedHeaders.firstIndex(of: normalized($0)) }
        var entries: [Entry] = []
        for (offset, row) in rows.dropFirst().enumerated() {
            if row.allSatisfy({ $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) { continue }
            let values = indices.map { index in
                index < row.count ? row[index].trimmingCharacters(in: .whitespacesAndNewlines) : ""
            }
            guard !values[2].isEmpty else { throw ImportError.invalidRow(offset + 2, "Name is required.") }
            guard ["big", "little"].contains(values[1].lowercased()) else {
                throw ImportError.invalidRow(offset + 2, "Role must be Big or Little.")
            }
            guard !values[3].isEmpty else { throw ImportError.invalidRow(offset + 2, "Grade is required.") }
            entries.append(Entry(
                timestamp: values[0], role: values[1].lowercased() == "big" ? "Big" : "Little",
                name: values[2], year: values[3], hometown: values[4], major: values[5],
                extracurriculars: values[6], interests: values[7],
                personalityTraits: traits(values[8]), desiredTraits: traits(values[9]), photoURL: values[10]
            ))
        }
        guard !entries.isEmpty else { throw ImportError.empty }
        return entries
    }

    @MainActor
    static func save(_ entries: [Entry], source: Source, in container: ModelContainer) throws -> Result {
        // A separate context keeps a failed import from rolling back unrelated UI edits.
        let context = ModelContext(container)
        context.autosaveEnabled = false
        let people = try context.fetch(FetchDescriptor<Person>())
        var existing: [String: Person] = [:]
        for person in people where person.intakeSourceID == source.id {
            existing[person.intakeIdentity] = person
        }
        var unique: [String: Entry] = [:]
        for entry in entries { unique[entry.identity] = entry }
        var inserted = 0
        var updated = 0
        do {
            for entry in unique.values {
                let person: Person
                if let stored = existing[entry.identity] {
                    person = stored
                    updated += 1
                } else {
                    person = Person(name: entry.name, year: entry.year, imageName: "")
                    context.insert(person)
                    inserted += 1
                }
                person.name = entry.name
                person.year = entry.year
                person.role = entry.role
                person.hometown = entry.hometown
                person.major = entry.major
                person.extracurriculars = entry.extracurriculars
                person.interests = entry.interests
                person.personalityTraits = entry.personalityTraits
                person.desiredTraits = entry.desiredTraits
                person.photoURL = entry.photoURL
                person.intakeTimestamp = entry.timestamp
                person.intakeSourceID = source.id
                person.intakeIdentity = entry.identity
            }
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
        let bigs = unique.values.filter { $0.role == "Big" }.count
        return Result(inserted: inserted, updated: updated, bigs: bigs, littles: unique.count - bigs,
                      duplicateResponses: entries.count - unique.count)
    }

    private static func normalized(_ value: String) -> String {
        value.replacingOccurrences(of: "\u{FEFF}", with: "")
            .split(whereSeparator: \.isWhitespace).joined(separator: " ").lowercased()
    }

    private static func traits(_ value: String) -> [String] {
        value.split(separator: ",").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
    }

    enum CSV {
        static func rows(_ text: String) throws -> [[String]] {
            // Normalize line endings before iterating Characters (CRLF is a single grapheme).
            let characters = Array(text.replacingOccurrences(of: "\u{FEFF}", with: "").replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n"))
            var rows: [[String]] = []
            var row: [String] = []
            var field = ""
            var quoted = false
            var closedQuote = false
            var index = 0
            while index < characters.count {
                let character = characters[index]
                if quoted {
                    if character == "\"" {
                        if index + 1 < characters.count, characters[index + 1] == "\"" {
                            field.append("\"")
                            index += 1
                        } else {
                            quoted = false
                            closedQuote = true
                        }
                    } else {
                        field.append(character)
                    }
                } else if character == "," || character == "\n" {
                    row.append(field)
                    field = ""
                    closedQuote = false
                    if character == "\n" {
                        rows.append(row)
                        row = []
                    }
                } else if character == "\"", field.isEmpty, !closedQuote {
                    quoted = true
                } else {
                    guard !closedQuote, character != "\"" else { throw ImportError.invalidCSV }
                    field.append(character)
                }
                index += 1
            }
            guard !quoted else { throw ImportError.invalidCSV }
            if !field.isEmpty || !row.isEmpty || closedQuote {
                row.append(field)
                rows.append(row)
            }
            return rows
        }
    }
}
