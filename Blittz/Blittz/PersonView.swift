import SwiftUI

enum PersonType {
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

struct PersonView: View {
    @State private var isShowingPersonSheet = false

    let person: Person
    let type: PersonType
    
    @Namespace private var animation
    
    private var displayName: String {
        let parts = person.name.split(whereSeparator: { $0.isWhitespace })
        guard parts.count > 1, let lastInitial = parts.last?.first else {
            return person.name
        }
        return "\(parts.dropLast().joined(separator: " ")) \(lastInitial)."
    }

    private var profileImage: some View {
        Image(person.imageName)
            .resizable()
            .scaledToFill()
            .frame(width: 44, height: 44)
            .clipShape(RoundedRectangle(cornerRadius: 30))
            .shadow(color: .black.opacity(0.15), radius: 8, y: 3)
            .matchedTransitionSource(id: "PERSON", in: animation)

    }

    var body: some View {
        Button {
            isShowingPersonSheet = true
        } label: {
            HStack(spacing: 12) {
                if type == .big {
                    profileImage
                }

                VStack(alignment: type.horizontalAlignment, spacing: 0) {
                    Text(displayName)
                        .accessibilityLabel(person.name)
                        .font(.headline.weight(.semibold))
                        .padding(.bottom, 4)
        
//                    Text(person.year)
//                        .font(.subheadline)
//                        .foregroundStyle(.secondary)
                }

                if type == .little {
                    profileImage
                }
            }
            .multilineTextAlignment(type.textAlignment)
            .frame(maxWidth: .infinity, alignment: type.alignment)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .fullscreenSheet(isPresented: $isShowingPersonSheet) {
            PersonSheet(person: person)
                .navigationTransition(.zoom(sourceID: "PERSON", in: animation))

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
