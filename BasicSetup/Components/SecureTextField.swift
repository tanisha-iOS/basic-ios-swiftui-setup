import SwiftUI
import UIKit

// Separate from CustomTextField because SecureField/TextField share no common SwiftUI type to switch between in place.
struct SecureTextField: View {
    let title: String
    @Binding var text: String
    var placeholder: String = ""
    var errorMessage: String? = nil

    @State private var isRevealed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)

            HStack {
                Group {
                    if isRevealed {
                        TextField(placeholder, text: $text)
                    } else {
                        SecureField(placeholder, text: $text)
                    }
                }
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)

                Button {
                    isRevealed.toggle()
                } label: {
                    Image(systemName: isRevealed ? "eye.slash" : "eye")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 14)
            .frame(height: 48)
            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay {
                if errorMessage != nil {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(Color.red, lineWidth: 1)
                }
            }

            if let errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        }
    }
}

#Preview {
    @Previewable @State var text = ""
    SecureTextField(title: "Password", text: $text, placeholder: "••••••••")
        .padding()
}
