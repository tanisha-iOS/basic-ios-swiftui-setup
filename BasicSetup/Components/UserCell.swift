import SwiftUI
import UIKit

struct UserCell: View {
    let user: UserModel

    var body: some View {
        HStack(spacing: 12) {
            AsyncImage(url: user.avatarURL.flatMap(URL.init(string:))) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().scaledToFill()
                default:
                    Circle().fill(Color(.secondarySystemBackground))
                        .overlay {
                            Image(systemName: "person.fill")
                                .foregroundStyle(.secondary)
                        }
                }
            }
            .frame(width: 44, height: 44)
            .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(user.name)
                    .font(.body.weight(.medium))
                Text(user.email)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    UserCell(user: UserModel(id: 1, name: "Jane Doe", email: "jane@example.com", avatarURL: nil, phone: nil, bio: nil))
        .padding()
}
