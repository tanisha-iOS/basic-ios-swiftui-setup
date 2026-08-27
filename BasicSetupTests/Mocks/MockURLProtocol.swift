import Foundation

// Intercepts every request on a URLSession configured with it, so APIManagerTests exercises the real APIManager pipeline without touching the network.
final class MockURLProtocol: URLProtocol, @unchecked Sendable {

    // nonisolated(unsafe): URLProtocol's class-side hooks run off the main thread, but tests only ever mutate this serially (set up, call, tear down).
    nonisolated(unsafe) static var stubHandler: ((URLRequest) -> (HTTPURLResponse, Data))?

    override class func canInit(with request: URLRequest) -> Bool { true }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let handler = Self.stubHandler else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }
        let (response, data) = handler(request)
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
