import Foundation
import ImageIO

enum IntakePhotoLink: Hashable {
    case web(URL)
    case drive(fileID: String, resourceKey: String?)

    static let driveReadScope = "https://www.googleapis.com/auth/drive.readonly"

    static func links(in cell: String) -> [Self] {
        // A comma can be part of a URL. Split only when another link follows.
        let links = cell.replacingOccurrences(
            of: #"(?:,\s*|\s+)(?=https://)"#,
            with: "\n",
            options: [.regularExpression, .caseInsensitive]
        )
        return links.split(whereSeparator: \.isNewline).compactMap { link in
            guard let components = URLComponents(string: link.trimmingCharacters(in: .whitespacesAndNewlines)),
                  components.scheme?.lowercased() == "https",
                  let host = components.host, !host.isEmpty,
                  let url = components.url else { return nil }
            guard host.lowercased() == "drive.google.com" else { return .web(url) }

            let query = components.queryItems ?? []
            let parts = components.path.split(separator: "/")
            let pathID = parts.firstIndex(of: "d").flatMap { parts.dropFirst($0 + 1).first }
            guard let id = query.first(where: { $0.name == "id" })?.value ?? pathID.map(String.init),
                  isDriveIdentifier(id) else { return nil }
            let key = query.first { $0.name.lowercased() == "resourcekey" }?.value
            return .drive(fileID: id, resourceKey: key.flatMap { isDriveIdentifier($0) ? $0 : nil })
        }
    }

    private static func isDriveIdentifier(_ value: String) -> Bool {
        !value.isEmpty && value.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-" || $0 == "_") }
    }

    private func request() async throws -> URLRequest {
        switch self {
        case .web(let url):
            return URLRequest(url: url)
        case .drive(let id, let key):
            let url = URL(string: "https://www.googleapis.com/drive/v3/files")!
                .appendingPathComponent(id)
                .appending(queryItems: [URLQueryItem(name: "alt", value: "media"),
                                        URLQueryItem(name: "supportsAllDrives", value: "true")])
            var request = URLRequest(url: url)
            let token = try await GoogleSession.accessToken(for: [Self.driveReadScope])
            request.setValue("Bearer " + token, forHTTPHeaderField: "Authorization")
            if let key {
                request.setValue("\(id)/\(key)", forHTTPHeaderField: "X-Goog-Drive-Resource-Keys")
            }
            return request
        }
    }

    func portrait() async throws -> CGImage {
        let request = try await request()
        let (file, response) = try await URLSession.shared.download(for: request)
        defer { try? FileManager.default.removeItem(at: file) }
        try Task.checkCancellation()
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return try await Self.decodePortrait(at: file)
    }

    @concurrent private static func decodePortrait(at file: URL) async throws -> CGImage {
        // A form upload can be a full-resolution phone photo. Decode it at portrait size.
        let options: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true,
                                        kCGImageSourceCreateThumbnailWithTransform: true,
                                        kCGImageSourceThumbnailMaxPixelSize: 800,
                                        kCGImageSourceShouldCacheImmediately: true]
        guard let source = CGImageSourceCreateWithURL(file as CFURL, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            throw URLError(.cannotDecodeContentData)
        }
        return image
    }
}
