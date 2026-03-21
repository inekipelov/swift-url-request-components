import Foundation
import Testing
@testable import URLRequestComponents

@Suite(.serialized)
struct URLSessionURLRequestComponentsTests {
    @Test
    func dataRequestReturnsHTTPResponseAndCapturedRequest() async throws {
        let session = await makeSession()
        let expectedData = Data("response".utf8)

        await MockURLProtocol.store.configure { request in
            .http(
                statusCode: 200,
                headers: ["X-Trace": "abc"],
                data: expectedData
            )
        }

        let components = URLRequestComponents(
            method: .get,
            scheme: .https,
            host: "api.example.com",
            path: "/items"
        )

        let (data, response) = try await session.data(request: components)
        let observedRequest = await MockURLProtocol.store.lastRequest

        #expect(data == expectedData)
        #expect(response.statusCode == 200)
        #expect(observedRequest?.httpMethod == "GET")
        #expect(observedRequest?.httpBody == nil)
    }

    @Test
    func uploadRequestMovesBodyIntoUploadPayload() async throws {
        let session = await makeSession()
        let payload = Data("payload".utf8)

        await MockURLProtocol.store.configure { _ in
            .http(statusCode: 201, headers: nil, data: payload)
        }

        let components = URLRequestComponents(
            method: .post,
            scheme: .https,
            host: "api.example.com",
            path: "/upload",
            body: .data(payload)
        )

        let (data, response) = try await session.upload(request: components)
        let observedRequest = await MockURLProtocol.store.lastRequest
        let observedBody = await MockURLProtocol.store.lastBody

        #expect(data == payload)
        #expect(response.statusCode == 201)
        #expect(observedRequest?.httpMethod == "POST")
        #expect(observedRequest?.httpBody == nil)
        #expect(observedBody == payload)
        #expect(observedRequest?.value(forHTTPHeaderField: "Content-Type") == nil)
    }

    @Test
    func downloadRequestReturnsFileURLAndHTTPResponse() async throws {
        let session = await makeSession()
        let expectedData = Data("download".utf8)

        await MockURLProtocol.store.configure { _ in
            .http(statusCode: 202, headers: nil, data: expectedData)
        }

        let components = URLRequestComponents(
            method: .get,
            scheme: .https,
            host: "api.example.com",
            path: "/download"
        )

        let (url, response) = try await session.download(request: components)
        let data = try Data(contentsOf: url)
        let observedRequest = await MockURLProtocol.store.lastRequest

        #expect(data == expectedData)
        #expect(response.statusCode == 202)
        #expect(observedRequest?.httpMethod == "GET")
    }

    @Test(arguments: [
        "data",
        "upload",
        "download"
    ])
    func nonHTTPResponsesThrowBadServerResponse(_ call: String) async throws {
        let session = await makeSession()

        await MockURLProtocol.store.configure { _ in
            .nonHTTP(data: Data())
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

    @Test
    func cancellingDownloadCancelsUnderlyingURLSessionTask() async throws {
        let session = await makeSession()

        await MockURLProtocol.store.configure { _ in
            .hanging
        }

        let components = URLRequestComponents(
            method: .get,
            scheme: .https,
            host: "api.example.com",
            path: "/cancel-download"
        )

        let task = Task {
            try await session.download(request: components)
        }

        try await Task.sleep(for: .milliseconds(50))
        task.cancel()

        await #expect(throws: URLError.self) {
            _ = try await task.value
        }

        let stopLoadingCallCount = await MockURLProtocol.store.stopLoadingCallCount
        #expect(stopLoadingCallCount == 1)
    }

    private func makeSession() async -> URLSession {
        await MockURLProtocol.store.reset()
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [MockURLProtocol.self]
        return URLSession(configuration: configuration)
    }
}

private final class MockURLProtocol: URLProtocol, @unchecked Sendable {
    static let store = Store()

    private var loadingTask: Task<Void, Never>?

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        let request = request
        let client = client

        loadingTask = Task {
            do {
                let body = try readBody(from: request)
                await Self.store.record(request: request, body: body)

                let response = try await Self.store.response(for: request)
                try Task.checkCancellation()

                switch response {
                case .http(let statusCode, let headers, let data):
                    let httpResponse = try httpResponse(
                        for: request,
                        statusCode: statusCode,
                        headers: headers
                    )
                    client?.urlProtocol(self, didReceive: httpResponse, cacheStoragePolicy: .notAllowed)
                    client?.urlProtocol(self, didLoad: data)
                    client?.urlProtocolDidFinishLoading(self)
                case .nonHTTP(let data):
                    guard let url = request.url else {
                        throw URLError(.badURL)
                    }
                    let response = URLResponse(
                        url: url,
                        mimeType: "text/plain",
                        expectedContentLength: data.count,
                        textEncodingName: nil
                    )
                    client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
                    client?.urlProtocol(self, didLoad: data)
                    client?.urlProtocolDidFinishLoading(self)
                case .error(let error):
                    throw error
                case .hanging:
                    break
                }
            } catch is CancellationError {
                client?.urlProtocol(self, didFailWithError: URLError(.cancelled))
            } catch {
                client?.urlProtocol(self, didFailWithError: error)
            }
        }
    }

    override func stopLoading() {
        loadingTask?.cancel()
        let store = Self.store
        Task {
            await store.recordStopLoading()
        }
    }
}

private extension MockURLProtocol {
    actor Store {
        typealias Handler = @Sendable (URLRequest) async throws -> Response

        private var handler: Handler = { _ in
            .http(statusCode: 200, headers: nil, data: Data())
        }

        private(set) var lastRequest: URLRequest?
        private(set) var lastBody: Data?
        private(set) var stopLoadingCallCount = 0

        func configure(_ handler: @escaping Handler) {
            self.handler = handler
            lastRequest = nil
            lastBody = nil
            stopLoadingCallCount = 0
        }

        func response(for request: URLRequest) async throws -> Response {
            try await handler(request)
        }

        func record(request: URLRequest, body: Data?) {
            lastRequest = request
            lastBody = body
        }

        func recordStopLoading() {
            stopLoadingCallCount += 1
        }

        func reset() {
            handler = { _ in
                .http(statusCode: 200, headers: nil, data: Data())
            }
            lastRequest = nil
            lastBody = nil
            stopLoadingCallCount = 0
        }
    }

    enum Response: Sendable {
        case http(statusCode: Int, headers: [String: String]?, data: Data)
        case nonHTTP(data: Data)
        case error(URLError)
        case hanging
    }
}

private func readBody(from request: URLRequest) throws -> Data? {
    if let body = request.httpBody {
        return body
    }

    guard let stream = request.httpBodyStream else {
        return nil
    }

    return try Data(reading: stream)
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
