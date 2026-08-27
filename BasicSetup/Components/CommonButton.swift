import SwiftUI
import UIKit

struct CommonButton: View {
    let title: String
    var isLoading: Bool = false
    var isDisabled: Bool = false
    var style: Style = .primary
    let action: () -> Void

    enum Style {
        case primary
        case destructive
        case secondary
    }

    var body: some View {
        Button(action: action) {
            ZStack {
                Text(title)
                    .font(.headline)
                    .opacity(isLoading ? 0 : 1)

                if isLoading {
                    ProgressView()
                        .tint(foregroundColor)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 50)
        }
        .background(backgroundColor, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .foregroundStyle(foregroundColor)
        .disabled(isDisabled || isLoading)
        .opacity((isDisabled || isLoading) ? 0.6 : 1)
    }

    // MARK: - Styling

    private var backgroundColor: Color {
        switch style {
        case .primary: return .accentColor
        case .destructive: return .red
        case .secondary: return Color(.secondarySystemBackground)
        }
    }

    private var foregroundColor: Color {
        switch style {
        case .primary, .destructive: return .white
        case .secondary: return .primary
        }
    }
}

#Preview {
    VStack(spacing: 16) {
        CommonButton(title: "Sign In", action: {})
        CommonButton(title: "Loading", isLoading: true, action: {})
        CommonButton(title: "Disabled", isDisabled: true, action: {})
        CommonButton(title: "Delete Account", style: .destructive, action: {})
    }
    .padding()
}
