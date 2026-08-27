import Foundation
import UIKit
import UniformTypeIdentifiers

// Type-agnostic on purpose — APIManager doesn't care whether this is an image, video, or document.
// `name` defaults to "file" but can be set per-call; pass the same name on multiple files (e.g. "images[]") to upload them under one array field.
struct MultipartFile: Sendable, Equatable {
    let data: Data
    let name: String
    let fileName: String
    let mimeType: String

    init(data: Data, name: String = APIConstants.MultipartFieldName.file, fileName: String, mimeType: String) {
        self.data = data
        self.name = name
        self.fileName = fileName
        self.mimeType = mimeType
    }
}

// MARK: - Convenience factories

extension MultipartFile {

    static func image(
        _ image: UIImage,
        name: String = "image",
        fileName: String = "image.jpg",
        compressionQuality: CGFloat = 0.8
    ) -> MultipartFile? {
        guard let data = image.jpegData(compressionQuality: compressionQuality) else { return nil }
        return MultipartFile(data: data, name: name, fileName: fileName, mimeType: "image/jpeg")
    }

    static func data(
        _ data: Data,
        name: String,
        fileName: String,
        mimeType: String
    ) -> MultipartFile {
        MultipartFile(data: data, name: name, fileName: fileName, mimeType: mimeType)
    }

    // Reads the file synchronously — call from a background context for large files.
    static func url(
        _ url: URL,
        name: String,
        fileName: String? = nil,
        mimeType: String? = nil
    ) throws -> MultipartFile {
        let data = try Data(contentsOf: url)
        return MultipartFile(
            data: data,
            name: name,
            fileName: fileName ?? url.lastPathComponent,
            mimeType: mimeType ?? url.mimeType
        )
    }
}
