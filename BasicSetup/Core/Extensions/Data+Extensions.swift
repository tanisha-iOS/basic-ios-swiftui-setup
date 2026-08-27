import Foundation

extension Data {

    /// Best-effort pretty-printed JSON string, used only for DEBUG request/response logging.
    var prettyPrintedJSON: String {
        guard
            let object = try? JSONSerialization.jsonObject(with: self),
            let pretty = try? JSONSerialization.data(withJSONObject: object, options: [.prettyPrinted]),
            let string = String(data: pretty, encoding: .utf8)
        else {
            return String(data: self, encoding: .utf8) ?? "<\(count) bytes>"
        }
        return string
    }

    var humanReadableSize: String {
        ByteCountFormatter.string(fromByteCount: Int64(count), countStyle: .file)
    }
}
