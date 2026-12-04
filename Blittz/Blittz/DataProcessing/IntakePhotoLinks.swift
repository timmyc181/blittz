import Foundation

enum IntakePhotoLinks {
    static func imageURLs(in cell: String) -> [URL] {
        // Forms separates multiple uploaded files with commas. A comma can also
        // be part of a direct image URL, so split only before another link.
        let links = cell.replacingOccurrences(
            of: #"(?:,\s*|\s+)(?=https://)"#,
            with: "\n",
            options: [.regularExpression, .caseInsensitive]
        )
        return links.split(whereSeparator: \.isNewline).flatMap { link -> [URL] in
            guard let components = URLComponents(string: link.trimmingCharacters(in: .whitespacesAndNewlines)),
                  components.scheme?.lowercased() == "https",
                  let host = components.host, !host.isEmpty,
                  let url = components.url else { return [] }
            guard host.lowercased() == "drive.google.com" else { return [url] }

            let query = components.queryItems ?? []
            let parts = components.path.split(separator: "/")
            let pathID = parts.firstIndex(of: "d").flatMap { parts.dropFirst($0 + 1).first }
            guard let id = query.first(where: { $0.name == "id" })?.value ?? pathID.map(String.init),
                  !id.isEmpty else { return [] }

            var items = [URLQueryItem(name: "id", value: id)]
            if let key = query.first(where: { $0.name.lowercased() == "resourcekey" }) {
                items.append(URLQueryItem(name: "resourcekey", value: key.value))
            }
            var target = URLComponents()
            target.scheme = "https"
            target.host = "drive.google.com"
            target.path = "/thumbnail"
            target.queryItems = items + [URLQueryItem(name: "sz", value: "w800")]
            let thumbnail = target.url
            target.path = "/uc"
            target.queryItems = items + [URLQueryItem(name: "export", value: "download")]
            return [thumbnail, target.url].compactMap { $0 }
        }
    }
}
