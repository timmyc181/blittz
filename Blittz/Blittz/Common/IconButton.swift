import SwiftUI

struct IconButton: View {
    let systemName: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .foregroundStyle(.primary)
                .font(.body.weight(.semibold))
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
                .background {
                    Circle()
                        .fill(.fillPrimary)
                }
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    IconButton(systemName: "plus") {
    }
    .padding()
}
