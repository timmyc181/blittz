import Foundation

@MainActor
enum GoogleFormsScript {
    static let requiredScopes = [
        "https://www.googleapis.com/auth/forms",
        "https://www.googleapis.com/auth/spreadsheets"
    ]

    static func run<Result: Decodable>(_ function: String, parameters: [Any]) async throws -> Result {
        guard let deployment = Bundle.main.object(forInfoDictionaryKey: "RoundRequestDeploymentID") as? String,
              !deployment.isEmpty, deployment.allSatisfy({ $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" }) else {
            throw FormError("Form access needs an Apps Script deployment ID in Blittz’s configuration.")
        }
        let token = try await GoogleSession.accessToken(for: requiredScopes)
        let url = URL(string: "https://script.googleapis.com/v1/scripts/\(deployment):run")!
        var request = URLRequest(url: url, timeoutInterval: 390)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer " + token, forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONSerialization.data(withJSONObject: [
            "function": function, "parameters": parameters
        ])
        let (data, response) = try await URLSession.shared.data(for: request)
        let operation = try JSONDecoder().decode(Operation<Result>.self, from: data)
        if let error = operation.error {
            throw FormError(error.details?.compactMap(\.errorMessage).first ?? error.message)
        }
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode),
              let result = operation.response?.result else {
            throw FormError("Google didn’t return a result. Please try again.")
        }
        return result
    }

    struct Files: Decodable {
        let formID: String
        let sheetID: String
        let url: URL
    }

    private struct Operation<Result: Decodable>: Decodable {
        struct Response: Decodable { let result: Result }
        struct Failure: Decodable {
            struct Detail: Decodable { let errorMessage: String? }
            let message: String
            let details: [Detail]?
        }
        let response: Response?
        let error: Failure?
    }

    private struct FormError: LocalizedError {
        let errorDescription: String?
        init(_ message: String) { errorDescription = message }
    }
}
