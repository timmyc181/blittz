import SwiftUI

enum PersonType: String {
    case big
    case little

    var horizontalAlignment: HorizontalAlignment {
        self == .big ? .leading : .trailing
    }

    var alignment: Alignment {
        self == .big ? .leading : .trailing
    }

    var textAlignment: TextAlignment {
        self == .big ? .leading : .trailing
    }
}

struct MatchPersonLabel: View {
    let person: Person
    let role: PersonType

    var body: some View {
        let year = person.year.trimmingCharacters(in: .whitespacesAndNewlines)
        VStack(spacing: 3) {
            Text(person.name)
                .bold()
                .foregroundStyle(.primary)
            Text([year, role.rawValue.capitalized].filter { !$0.isEmpty }.joined(separator: " "))
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }
}

struct PersonView: View {
    @State private var isShowingPersonSheet = false

    let person: Person
    let type: PersonType
    
    @Namespace private var animation
    
    private var profileImage: some View {
        PersonImage(person: person, portraitDiameter: 40, shadowOffsetY: 3)
            .matchedTransitionSource(id: "PERSON", in: animation)

    }

    var body: some View {
        Button {
            isShowingPersonSheet = true
        } label: {
            VStack(alignment: type.horizontalAlignment, spacing: 12) {
                profileImage

                Text(person.name)
                    .font(.subheadline.bold())
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .multilineTextAlignment(type.textAlignment)
            .padding(16)
            .frame(maxWidth: .infinity, alignment: type.alignment)
            .background(Color.cardBackground, in: RoundedRectangle(cornerRadius: 20))
            .contentShape(RoundedRectangle(cornerRadius: 20))
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $isShowingPersonSheet) {
            PersonSheet(person: person)
                .presentationSizing(.form)
//                .navigationTransition(.zoom(sourceID: "PERSON", in: animation))

        }
    }
}

extension View {
    func glow(radius: CGFloat = 20) -> some View {
//        let edges = self.mask {
//            RoundedRectangle(cornerRadius: 12)
//                .strokeBorder(.white, lineWidth: 12)
//        }
        let edges = self
            .saturation(1.5)
            .brightness(0.5)
            .mask {
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(.white, lineWidth: 12)
        }
        
        return self
            .background(
                edges
                    .blur(radius: 2)
                    .offset(y: 1)
            )
            .background(
                edges
                    .blur(radius: 8)
                    .offset(y: 4)
            )
    }
}


#Preview {
    HStack {
        PersonView(person: Person(name: "Piper Kennedy", year: "Sophomore", imageName: "SampleProfile1"), type: .big)
        PersonView(person: Person(name: "Chloe Shaw", year: "Freshman", imageName: "SampleProfile2"), type: .little)
    }
    .padding()
}
