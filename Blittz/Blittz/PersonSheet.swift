import SwiftUI
import SmoothGradient
import VariableBlur

struct PersonSheet: View {
    @Environment(\.dismiss) private var dismiss

    let person: Person
    @State private var backgroundColor: Color?
    @State private var colorScheme: ColorScheme?
    @State private var scrollOffset: CGFloat = 0
    

    var progress: CGFloat {
        ((scrollOffset - 200) / 300).clamped(to: 0...1)
    }
    
    var visibility: CGFloat {
        easeInOut(1 - progress)
    }
    var blur: CGFloat {
        easeInOut(progress) * 30
    }
    
    func easeOut(_ progress: Double) -> Double {
        let x = max(0, min(1, progress))
        return 1 - (1 - x) * (1 - x)
    }
    
    func easeInOut(_ t: Double) -> Double {
        // Clamp the input to ensure it stays between 0.0 and 1.0
        let t = max(0.0, min(1.0, t))
        
        if t < 0.5 {
            return 4 * t * t * t
        } else {
            return 1 - pow(-2 * t + 2, 3) / 2
        }
    }
    

    var body: some View {
        ZStack(alignment: .topLeading) {
            sheetContent

            Button("Back", systemImage: "chevron.backward") {
                dismiss()
            }
            .labelStyle(.iconOnly)
            .font(.body.weight(.semibold))
            .controlSize(.large)
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .tint(.primary)
            .padding(.horizontal, 16)
            .padding(.top, 8)
        }
    }

    private var sheetContent: some View {
        ScrollView {
            VStack(spacing: 60) {
                VStack {
                    
                    Text(person.name)
                        .titleText()
                        .padding(.top, 24)

                    Text(person.year + " Big")
                        .font(.title3)
                        .fontWeight(.medium)
                        .foregroundStyle(.secondary)
                        .blendMode(.plusLighter)
                }

                VStack(alignment: .leading, spacing: 20) {
                    Text("Pairings")
                        .font(.appTitle2)
                        .accessibilityAddTraits(.isHeader)

                    PersonListItem(
                        person: Person(name: "Chloe Shaw", year: "Freshman", imageName: "SampleProfile2"),
                        description: "Week 1"
                    )

                    PersonListItem(
                        person: Person(name: "Chloe Shaw", year: "Freshman", imageName: "SampleProfile3"),
                        description: "Week 2"
                    )
                }
                .padding(.horizontal, 36)
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: .leading, spacing: 20) {
                    Text("Requests")
                        .font(.appTitle2)
                        .accessibilityAddTraits(.isHeader)
                    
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
                .padding(.horizontal, 36)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.top, 300)
            .padding(.bottom, 60)

        }
        .onScrollGeometryChange(for: CGFloat.self) { geometry in
            // Normalize the offset so zero is the top of the content.
            geometry.contentOffset.y + geometry.contentInsets.top
        } action: { _, newOffset in
            scrollOffset = newOffset
        }
        .ignoresSafeArea(edges: .all)
        .presentationDragIndicator(.hidden)
        .dominantColor($backgroundColor, colorScheme: $colorScheme, from: person.imageName)
        .preferredColorScheme(colorScheme)
        .fullscreenSheetBackground {
            ZStack(alignment: .top) {
                if let backgroundColor {
                    backgroundColor
                        .overlay(Color.black.opacity(0.2))
                }
                
//                MusicBackgroundView(imageName: person.imageName)
                    

                
                VStack(spacing: 0) {
                    Image(person.imageName)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: .infinity, alignment: .top)

                    
                    Spacer()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(alignment: .top) {
                            Image(person.imageName)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(maxWidth: .infinity, alignment: .top)
                                .scaleEffect(y: -1)
    //                            .clipped()

                        }
                        .frame(height: 150)
                        .clipped()

                    
                }
                .overlay(alignment: .bottom) {
                    VariableBlurView(maxBlurRadius: 30, direction: .blurredBottomClearTop)
                        .frame(height: 250)
                }
                .mask {
                    VStack(spacing: 0) {
                        Color.white
                        SmoothLinearGradient(from: Color.white, to: Color.white.opacity(0), startPoint: .top, endPoint: .bottom)
                            

                    }
                }
                .offset(y: min(-scrollOffset / 3, 0))
                .blur(radius: blur)
                .opacity(visibility)
                .scaleEffect(max((600 - scrollOffset)/600, 1), anchor: .top)
            }
            .frame(maxHeight: .infinity, alignment: .top)
        }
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
        .fullscreenSheet(isPresented: $isPresented) {
            PersonSheet(
                person: Person(name: "Piper Kennedy", year: "Sophomore", imageName: "SampleProfile6")
            )
    }

}
