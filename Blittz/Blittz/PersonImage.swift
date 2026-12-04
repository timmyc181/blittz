import SwiftUI

struct PersonImage: View {
    let person: Person
    var portraitDiameter: CGFloat? = nil
    var shadowOffsetY: CGFloat = 0

    var body: some View {
        let urls = IntakePhotoLinks.imageURLs(in: person.photoURL)
        if !urls.isEmpty {
            ImportedPortrait(urls: urls, placeholder: styled(placeholder)) { image in
                styled(image.resizable().scaledToFill())
            }
                .id(urls)
        } else if !person.imageName.isEmpty {
            styled(Image(person.imageName).resizable().scaledToFill())
        } else {
            styled(placeholder)
        }
    }

    @ViewBuilder
    private func styled<Content: View>(_ content: Content) -> some View {
        if let diameter = portraitDiameter {
            let portrait = content.frame(width: diameter, height: diameter).clipShape(Circle())
            portrait.background {
                portrait
                    .blur(radius: diameter * 0.05)
                    .opacity(0.45)
                    .offset(y: shadowOffsetY)
                    .accessibilityHidden(true)
            }
        } else {
            content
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

private struct ImportedPortrait<Placeholder: View, Content: View>: View {
    let urls: [URL]
    let placeholder: Placeholder
    let content: (Image) -> Content
    @State private var index = 0

    var body: some View {
        AsyncImage(url: urls[index]) { phase in
            switch phase {
            case .success(let image):
                content(image)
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
