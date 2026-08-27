import Foundation
import Alamofire

extension Encodable {

    // Casts straight to `Parameters` ([String: any Sendable] in current Alamofire) — every JSON leaf value JSONSerialization produces is Sendable at runtime.
    func asParameters() throws -> Parameters {
        let data = try JSONEncoder.apiEncoder.encode(self)
        guard let parameters = try JSONSerialization.jsonObject(with: data) as? Parameters else {
            throw APIError.encodingFailed
        }
        return parameters
    }
}

extension JSONEncoder {
    // nonisolated(unsafe): safe because this instance is immutable after init and only read concurrently.
    nonisolated(unsafe) static let apiEncoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        return encoder
    }()
}

extension JSONDecoder {
    nonisolated(unsafe) static let apiDecoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return decoder
    }()
}
