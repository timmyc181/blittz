import SwiftUI

struct PersonImage: View {
    let person: Person
    var portraitDiameter: CGFloat? = nil
    var shadowOffsetY: CGFloat = 0

    var body: some View {
        let links = IntakePhotoLink.links(in: person.photoURL)
        if !links.isEmpty {
            ImportedPortrait(links: links, placeholder: styled(placeholder)) { image in
                styled(image.resizable().scaledToFill())
            }
            .id(links)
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
    let links: [IntakePhotoLink]
    let placeholder: Placeholder
    let content: (Image) -> Content
    @State private var portrait: CGImage?

    var body: some View {
        Group {
            if let portrait {
                content(Image(decorative: portrait, scale: 1))
            } else {
                placeholder
            }
        }
        .task {
            guard portrait == nil else { return }
            for link in links {
                let image = try? await link.portrait()
                guard !Task.isCancelled else { return }
                if let image {
                    portrait = image
                    return
                }
            }
        }
    }
}
