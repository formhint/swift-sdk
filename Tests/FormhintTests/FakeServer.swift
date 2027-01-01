import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
@testable import Formhint

/// Answers a session's requests with recorded JSON and remembers what was asked.
final class FakeServer: URLProtocol {
    static var status = 200
    static var body = Data()
    static var headers: [String: String] = [:]
    /// Never answers, so a test can cancel the call.
    static var silent = false
    static var asked: URLRequest?

    static func client(_ body: String, status: Int = 200, headers: [String: String] = [:]) -> Formhint {
        self.status = status
        self.body = Data(body.utf8)
        self.headers = headers
        silent = false
        asked = nil
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [FakeServer.self]
        return Formhint(apiKey: "pk_test", session: URLSession(configuration: configuration))
    }

    static func recorded(_ fixture: String, status: Int = 200, headers: [String: String] = [:]) throws -> Formhint {
        let file = URL(fileURLWithPath: #file).deletingLastPathComponent()
            .appendingPathComponent("Fixtures/\(fixture).json")
        return client(try String(contentsOf: file, encoding: .utf8), status: status, headers: headers)
    }

    /// The body of the last request; the session hands it over as a stream.
    static var sent: Data {
        guard let stream = asked?.httpBodyStream else { return asked?.httpBody ?? Data() }
        stream.open()
        defer { stream.close() }
        var data = Data()
        var buffer = [UInt8](repeating: 0, count: 4096)
        while case let count = stream.read(&buffer, maxLength: buffer.count), count > 0 {
            data.append(buffer, count: count)
        }
        return data
    }

    static var url: String { return asked?.url?.absoluteString ?? "" }

    override class func canInit(with request: URLRequest) -> Bool { return true }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest { return request }

    override func startLoading() {
        FakeServer.asked = request
        if FakeServer.silent { return }
        let response = HTTPURLResponse(
            url: request.url!, statusCode: FakeServer.status, httpVersion: "HTTP/1.1",
            headerFields: FakeServer.headers
        )!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: FakeServer.body)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
