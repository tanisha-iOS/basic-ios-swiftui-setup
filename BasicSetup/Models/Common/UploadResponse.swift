import Foundation

struct UploadResponse: Decodable, Sendable {
    let success: Bool
    let message: String?
    let fileURL: String?

    enum CodingKeys: String, CodingKey {
        case success, message
        case fileURL = "file_url"
    }
}
