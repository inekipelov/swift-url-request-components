import Foundation
import Testing
@testable import URLRequestComponents

@Suite(.serialized)
struct URLSessionURLRequestComponentsTests {
    @Test
    func dataRequestReturnsHTTPResponseAndCapturedRequest() async throws {
        let session = makeSession()
        let expectedData = Data("response".utf8)

        MockURLProtocol.handler = { request in
            MockURLProtocol.lastRequest = request
            let response = try httpResponse(for: request, statusCode: 200, headers: ["X-Trace": "abc"])
            return .data(expectedData, response)
        }

        let components = URLRequestComponents(
            method: .get,
            scheme: .https,
            host: "api.example.com",
            path: "/items"
        )

        let (data, response) = try await session.data(request: components)

        #expect(data == expectedData)
        #expect(response.statusCode == 200)
        #expect(MockURLProtocol.lastRequest?.httpMethod == "GET")
        #expect(MockURLProtocol.lastRequest?.httpBody == nil)
    }

    @Test
    func uploadRequestMovesBodyIntoUploadPayload() async throws {
        let session = makeSession()
        let payload = Data("payload".utf8)

        MockURLProtocol.handler = { request in
            MockURLProtocol.lastRequest = request
            let response = try httpResponse(for: request, statusCode: 201)
            return .data(payload, response)
        }

        let components = URLRequestComponents(
            method: .post,
            scheme: .https,
            host: "api.example.com",
            path: "/upload",
            body: .data(payload)
        )

        let (data, response) = try await session.upload(request: components)

        #expect(data == payload)
        #expect(response.statusCode == 201)
        #expect(MockURLProtocol.lastRequest?.httpMethod == "POST")
        #expect(MockURLProtocol.lastRequest?.httpBody == nil)
        #expect(MockURLProtocol.lastBody == payload)
        #expect(MockURLProtocol.lastRequest?.value(forHTTPHeaderField: "Content-Type") == nil)
    }

    @Test
    func downloadRequestReturnsFileURLAndHTTPResponse() async throws {
        let session = makeSession()
        let expectedData = Data("download".utf8)

        MockURLProtocol.handler = { request in
            MockURLProtocol.lastRequest = request
            let response = try httpResponse(for: request, statusCode: 202)
            return .download(expectedData, response)
        }

        let components = URLRequestComponents(
            method: .get,
            scheme: .https,
            host: "api.example.com",
            path: "/download"
        )

        let (url, response) = try await session.download(request: components)
        let data = try Data(contentsOf: url)

        #expect(data == expectedData)
        #expect(response.statusCode == 202)
        #expect(MockURLProtocol.lastRequest?.httpMethod == "GET")
    }

    @Test(arguments: [
        "data",
        "upload",
        "download"
    ])
    func nonHTTPResponsesThrowBadServerResponse(_ call: String) async throws {
        let session = makeSession()

        MockURLProtocol.handler = { request in
            MockURLProtocol.lastRequest = request
            guard let url = request.url else {
                throw URLError(.badURL)
            }
            let response = URLResponse(url: url, mimeType: "text/plain", expectedContentLength: 0, textEncodingName: nil)
            return .data(Data(), response)
        }

        let components = URLRequestComponents(
            method: .post,
            scheme: .https,
            host: "api.example.com",
            path: "/non-http",
            body: .plain("ignored")
        )

        await #expect(throws: URLError.self) {
            switch call {
            case "data":
                _ = try await session.data(request: components)
            case "upload":
                _ = try await session.upload(request: components)
            case "download":
                _ = try await session.download(request: components)
            default:
                Issue.record("Unexpected session call: \(call)")
            }
        }
    }

    private func makeSession() -> URLSession {
        MockURLProtocol.reset()
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [MockURLProtocol.self]
        return URLSession(configuration: configuration)
    }
}

private final class MockURLProtocol: URLProtocol, @unchecked Sendable {
    nonisolated(unsafe) static var handler: (@Sendable (URLRequest) throws -> Response)?
    nonisolated(unsafe) static var lastRequest: URLRequest?
    nonisolated(unsafe) static var lastBody: Data?

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        do {
            if let stream = request.httpBodyStream {
                Self.lastBody = try Data(reading: stream)
            } else {
                Self.lastBody = request.httpBody
            }

            let response = try Self.handler?(request) ?? .data(
                Data(),
                try httpResponse(for: request, statusCode: 200)
            )

            client?.urlProtocol(self, didReceive: response.urlResponse, cacheStoragePolicy: .notAllowed)

            switch response {
            case .data(let data, _):
                client?.urlProtocol(self, didLoad: data)
                client?.urlProtocolDidFinishLoading(self)
            case .download(let data, _):
                let fileURL = FileManager.default.temporaryDirectory
                    .appendingPathComponent(UUID().uuidString)
                try data.write(to: fileURL)
                client?.urlProtocol(self, didLoad: data)
                client?.urlProtocolDidFinishLoading(self)
            }
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}

    static func reset() {
        handler = nil
        lastRequest = nil
        lastBody = nil
    }
}

private extension MockURLProtocol {
    enum Response {
        case data(Data, URLResponse)
        case download(Data, URLResponse)

        var urlResponse: URLResponse {
            switch self {
            case .data(_, let response), .download(_, let response):
                response
            }
        }
    }
}

private extension Data {
    init(reading inputStream: InputStream) throws {
        inputStream.open()
        defer { inputStream.close() }

        var data = Data()
        let bufferSize = 1024
        let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: bufferSize)
        defer { buffer.deallocate() }

        while inputStream.hasBytesAvailable {
            let count = inputStream.read(buffer, maxLength: bufferSize)
            if count < 0 {
                throw inputStream.streamError ?? URLError(.cannotOpenFile)
            }
            if count == 0 {
                break
            }
            data.append(buffer, count: count)
        }

        self = data
    }
}

private func httpResponse(
    for request: URLRequest,
    statusCode: Int,
    headers: [String: String]? = nil
) throws -> HTTPURLResponse {
    guard let url = request.url else {
        throw URLError(.badURL)
    }

    guard let response = HTTPURLResponse(
        url: url,
        statusCode: statusCode,
        httpVersion: nil,
        headerFields: headers
    ) else {
        throw URLError(.badServerResponse)
    }

    return response
}
