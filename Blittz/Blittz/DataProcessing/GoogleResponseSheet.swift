import Foundation

@MainActor
enum GoogleResponseSheet {
    static func rows(from spreadsheetID: String, formatted: Bool = true) async throws -> [[String]] {
        let token = try await GoogleSession.accessToken(for: ["https://www.googleapis.com/auth/spreadsheets"])
        var url = URLComponents()
        url.scheme = "https"
        url.host = "sheets.googleapis.com"
        url.path = "/v4/spreadsheets/\(spreadsheetID)"
        url.queryItems = [URLQueryItem(name: "fields", value: "sheets(properties(sheetId,title))")]
        let metadata: Spreadsheet = try await request(url.url!, token: token)
        let tab = try responseTab(in: metadata)
        url.path += "/values:batchGetByDataFilter"
        url.queryItems = nil
        let body = try JSONSerialization.data(withJSONObject: [
            "dataFilters": [["gridRange": ["sheetId": tab]]],
            "valueRenderOption": formatted ? "FORMATTED_VALUE" : "UNFORMATTED_VALUE"
        ])
        let result: SheetValues = try await request(url.url!, token: token, body: body)
        return result.valueRanges?.first?.valueRange.values?.map { $0.map(\.text) } ?? []
    }

    private static func responseTab(in spreadsheet: Spreadsheet) throws -> Int {
        let tabs = spreadsheet.sheets.map(\.properties).filter { sheet in
            sheet.title.range(of: #"^Form Responses(?: [0-9]+)?$"#, options: [.regularExpression, .caseInsensitive]) != nil
        }
        guard tabs.count == 1, let tab = tabs.first else {
            throw SheetError(tabs.isEmpty
                ? "The spreadsheet created for this form has no Form Responses tab."
                : "The spreadsheet has multiple Form Responses tabs. Blittz couldn't verify which one belongs to this form.")
        }
        return tab.sheetId
    }

    private static func request<T: Decodable>(_ url: URL, token: String, body: Data? = nil) async throws -> T {
        var request = URLRequest(url: url, timeoutInterval: 30)
        request.setValue("Bearer " + token, forHTTPHeaderField: "Authorization")
        if let body {
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = body
        }
        let (data, response) = try await URLSession.shared.data(for: request)
        try Task.checkCancellation()
        guard let http = response as? HTTPURLResponse else {
            throw SheetError("Google Sheets didn't return a readable response.")
        }
        guard (200..<300).contains(http.statusCode) else {
            let detail = (try? JSONDecoder().decode(APIError.self, from: data))?.error.message
            throw SheetError(detail ?? "Google Sheets returned error \(http.statusCode).")
        }
        guard data.count <= 15_000_000 else { throw IntakeForm.ImportError.tooLarge }
        return try JSONDecoder().decode(T.self, from: data)
    }

    private struct Spreadsheet: Decodable {
        struct Sheet: Decodable {
            struct Properties: Decodable {
                let sheetId: Int
                let title: String
            }
            let properties: Properties
        }
        let sheets: [Sheet]
    }

    private struct SheetValues: Decodable {
        struct Range: Decodable {
            struct Values: Decodable { let values: [[Cell]]? }
            let valueRange: Values
        }
        let valueRanges: [Range]?
    }

    // Unformatted reads keep Google Sheets dates as numeric serials in any locale.
    private struct Cell: Decodable {
        let text: String

        init(from decoder: Decoder) throws {
            let value = try decoder.singleValueContainer()
            if let string = try? value.decode(String.self) {
                text = string
            } else if let number = try? value.decode(Double.self) {
                text = String(number)
            } else {
                text = String(try value.decode(Bool.self))
            }
        }
    }

    private struct APIError: Decodable {
        struct Detail: Decodable { let message: String }
        let error: Detail
    }

    private struct SheetError: LocalizedError {
        let errorDescription: String?
        init(_ message: String) { errorDescription = message }
    }
}
