import SwiftUI

struct PersonListItem: View {
    let person: Person
    let description: String?

    init(person: Person, description: String? = nil) {
        self.person = person
        self.description = description
    }

    var body: some View {
        HStack(spacing: 16) {
            Image(person.imageName)
                .resizable()
                .scaledToFill()
                .frame(width: 52, height: 52)
                .clipShape(RoundedRectangle(cornerRadius: 30))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(person.name)
                    .font(.headline.weight(.semibold))

                if let description {
                    Text(description)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .blendMode(.plusLighter)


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
        description: "Week 1"
    )
    .padding()
}
