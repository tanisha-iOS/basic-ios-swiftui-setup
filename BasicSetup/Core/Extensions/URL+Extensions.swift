import Foundation
import UniformTypeIdentifiers

extension URL {

    /// Best-effort MIME type lookup for a file URL, used when building `MultipartFile`s
    /// from picker results where the caller didn't supply one explicitly.
    var mimeType: String {
        guard
            let type = UTType(filenameExtension: pathExtension),
            let mime = type.preferredMIMEType
        else {
            return "application/octet-stream"
        }
        return mime
    }

    var fileSizeInBytes: Int64 {
        (try? resourceValues(forKeys: [.fileSizeKey]))?.fileSize.map(Int64.init) ?? 0
    }
}
