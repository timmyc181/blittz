import SwiftUI

struct PrefListItem: View {
    let person: Person
//    let description: String? = nil
    let rank: Int

    var body: some View {
        HStack {
            PersonListItem(person: person)
            Spacer()
            Text(rank, format: .number)
                .font(.headline)
                .foregroundStyle(.tertiary)
//                .blendMode(.plusLighter)

        }
    }
}

#Preview {
    PrefListItem(
        person: Person(name: "Chloe Shaw", year: "Freshman", imageName: "SampleProfile2"),
        rank: 1
    )
    .padding()
}
