import SwiftUI

struct AppButton: View {
    let text: LocalizedStringKey
    let icon: String?
    let action: () -> Void

    init(_ text: LocalizedStringKey, icon: String? = nil, action: @escaping () -> Void) {
        self.text = text
        self.icon = icon
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack {
                if let icon {
                    Image(systemName: icon)
                        .accessibilityHidden(true)
                        .fontWeight(.semibold)
                        .opacity(0.6)

                }
                Text(text)
                    .fontWeight(.semibold)
            }
            .foregroundStyle(Color.primaryButton)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(Color.primaryButtonBackground, in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    AppButton("Button", icon: "plus") {
    }
}
