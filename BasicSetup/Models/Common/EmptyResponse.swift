import Foundation

// Decode target for endpoints with an empty body (e.g. DELETE /account) — APIManager special-cases empty data so this always decodes.
struct EmptyResponse: Decodable, Sendable {}
