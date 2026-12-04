import SwiftUI

struct PersonListItem: View {
    let person: Person
    let description: String?

    let imageSize: CGFloat

    init(person: Person, description: String? = nil, imageSize: CGFloat = 44) {
        self.person = person
        self.description = description
        self.imageSize = imageSize
    }

    var body: some View {
        HStack(spacing: 16) {
            PersonImage(person: person)
                .frame(width: imageSize, height: imageSize)
                .clipShape(RoundedRectangle(cornerRadius: 30))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(person.name)
                    .font(.headline.weight(.semibold))

                if let description {
                    Text(description)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
//                        .blendMode(.plusLighter)


                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    PersonListItem(
        person: Person(name: "Chloe Shaw", year: "Freshman", imageName: "SampleProfile2"),
        description: "Round 1"
    )
    .padding()
}
