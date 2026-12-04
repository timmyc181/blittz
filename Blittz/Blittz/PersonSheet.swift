import SwiftUI
import SmoothGradient

struct PersonSheet: View {
    @Environment(\.dismiss) private var dismiss

    let person: Person

    @State private var imageColor: Color = .clear

    var body: some View {
        NavigationStack {
            sheetContent
                .containerBackground(.clear, for: .navigation)
                .toolbar {
                    Button(role: .close) {
                        dismiss()
                    }
                }
        }
        .presentationBackground(alignment: .top) {
            SmoothLinearGradient(
                from: imageColor.opacity(0.3),
                to: imageColor.opacity(0),
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 300)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .task(id: person.imageName) {
            imageColor = .clear
            let dominant = await PaletteExtractor.shared.dominant(from: person.imageName)
            guard !Task.isCancelled else { return }
            
            withAnimation {
                imageColor = dominant?.color ?? .clear
            }
        }
    }

    private var sheetContent: some View {
        List {
            Section {
                PersonSheetHeader(person: person)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }

            Section("Pairings") {
                PersonListItem(
                    person: Person(name: "Chloe Shaw", year: "Freshman", imageName: "SampleProfile2"),
                    description: "Round 1"
                )

                PersonListItem(
                    person: Person(name: "Chloe Shaw", year: "Freshman", imageName: "SampleProfile3"),
                    description: "Round 2"
                )
            }

            Section("Requests") {
                PrefListItem(
                    person: Person(name: "Chloe Shaw", year: "Freshman", imageName: "SampleProfile2"),
                    rank: 1
                )

                PrefListItem(
                    person: Person(name: "Ava Fields", year: "Junior", imageName: "SampleProfile4"),
                    rank: 2
                )

                PrefListItem(
                    person: Person(name: "Lily Bloom", year: "Sophomore", imageName: "SampleProfile6"),
                    rank: 3
                )
            }
        }
        .contentMargins(.top, 0)
    }
}

private struct PersonSheetHeader: View {
    let person: Person

    var body: some View {
        VStack {
            PersonImage(person: person)
                .frame(width: 200, height: 200)
                .clipShape(Circle())
                .accessibilityHidden(true)

            Text(person.name)
                .titleText()
                .padding(.top, 24)

            Text([person.year, person.role].filter { !$0.isEmpty }.joined(separator: " "))
                .font(.title3)
                .fontWeight(.medium)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.bottom, 24)
    }
}

extension Color {
    init(hex: UInt, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xff) / 255,
            green: Double((hex >> 08) & 0xff) / 255,
            blue: Double((hex >> 00) & 0xff) / 255,
            opacity: alpha
        )
    }
}

extension Comparable {
    func clamped(to limits: ClosedRange<Self>) -> Self {
        min(max(self, limits.lowerBound), limits.upperBound)
    }
}

#Preview {
    @Previewable @State var isPresented = true
    
    Text("Hi")
        .onTapGesture {
            isPresented = true
        }
        .sheet(isPresented: $isPresented) {
            PersonSheet(
                person: Person(name: "Piper Kennedy", year: "Sophomore", imageName: "SampleProfile6")
            )
    }

}
