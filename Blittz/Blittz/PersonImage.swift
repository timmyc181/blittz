import SwiftUI

struct PersonImage: View {
    let person: Person

    var body: some View {
        let urls = IntakePhotoLinks.imageURLs(in: person.photoURL)
        if !urls.isEmpty {
            ImportedPortrait(urls: urls, placeholder: placeholder)
                .id(urls)
        } else if !person.imageName.isEmpty {
            Image(person.imageName)
                .resizable()
                .scaledToFill()
        } else {
            placeholder
        }
    }

    private var placeholder: some View {
        Rectangle()
            .fill(.quaternary)
            .overlay {
                Image(systemName: "person.fill")
                    .resizable()
                    .scaledToFit()
                    .padding(12)
                    .foregroundStyle(.secondary)
            }
    }

}

private struct ImportedPortrait<Placeholder: View>: View {
    let urls: [URL]
    let placeholder: Placeholder
    @State private var index = 0

    var body: some View {
        AsyncImage(url: urls[index]) { phase in
            switch phase {
            case .success(let image):
                image.resizable().scaledToFill()
            case .failure:
                placeholder.task(id: index) {
                    guard !Task.isCancelled, index + 1 < urls.count else { return }
                    index += 1
                }
            default:
                placeholder
            }
        }
        .id(index)
    }
}
