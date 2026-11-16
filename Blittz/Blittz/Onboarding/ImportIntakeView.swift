import SwiftUI

struct ImportIntakeView: View {
    @Binding var googleSheetsLink: String
    @FocusState private var isLinkFocused: Bool

    var body: some View {
//        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Image(systemName: "list.clipboard")
                    .font(.system(size: 48, weight: .medium))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(Color.accentColor)
                    .shadow(color: Color.accentColor.opacity(0.4), radius: 20, x: 0, y: 0)
                    .shadow(color: Color.accentColor, radius: 70, x: 0, y: 0)
                    .shadow(color: Color.accentColor, radius: 70, x: 0, y: 0)
                    .accessibilityHidden(true)

//                VStack(alignment: .leading, spacing: 8) {
                    Text("Intake form")
    //                    .titleText()
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .accessibilityAddTraits(.isHeader)

                    Text("Paste the Google Sheets link for your intake responses.")
                        .font(.body)
                        .foregroundStyle(.secondary)

//                }
               
                TextField("Google Sheets link", text: $googleSheetsLink)
                    .focused($isLinkFocused)
                    .keyboardType(.URL)
                    .textContentType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.done)
                    .padding(16)
                    .background(.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 30))
                    .accessibilityLabel("Google Sheets link")
                
                Spacer()
                
                Button {
                    
                } label: {
                    Text("Import")
                        .fontWeight(.semibold)
                        .padding(8)
                }
                .buttonStyle(.glassProminent)
                .buttonSizing(.flexible)
                .disabled(googleSheetsLink.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(28)
//        }
        .scrollDismissesKeyboard(.interactively)
//        .background { OnboardingBackground() }
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            isLinkFocused = true
        }
    }
}

#Preview {
    @Previewable @State var link = ""

    NavigationStack {
        ImportIntakeView(googleSheetsLink: $link)
    }
}
