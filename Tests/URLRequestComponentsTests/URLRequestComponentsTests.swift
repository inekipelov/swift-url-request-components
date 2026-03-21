import Foundation
import Testing
@testable import URLRequestComponents

struct URLRequestComponentsBehaviorTests {
    @Test
    func urlNormalizesMissingLeadingSlashAndDropsNilQueryValues() throws {
        let components = URLRequestComponents(
            method: .get,
            scheme: .https,
            host: "api.example.com",
            path: "search",
            queryItems: [
                URLQueryItem(name: "q", value: "swift package"),
                URLQueryItem(name: "page", value: nil)
            ]
        )

        let request = try components.asURLRequest()

        #expect(request.url?.absoluteString == "https://api.example.com/search?q=swift%20package")
    }

    @Test
    func requestUsesProvidedTimeoutAndCachePolicy() throws {
        let components = URLRequestComponents(
            method: .get,
            scheme: .https,
            host: "api.example.com",
            path: "/items",
            timeout: 12,
            cachePolicy: .reloadIgnoringLocalCacheData
        )

        let request = try components.asURLRequest()

        #expect(request.timeoutInterval == 12)
        #expect(request.cachePolicy == .reloadIgnoringLocalCacheData)
    }

    @Test
    func requestAddsBodyAndContentTypeForPost() throws {
        let components = URLRequestComponents(
            method: .post,
            scheme: .https,
            host: "api.example.com",
            path: "/messages",
            body: .plain("hello")
        )

        let request = try components.asURLRequest()

        #expect(request.httpMethod == "POST")
        #expect(String(data: try #require(request.httpBody), encoding: .utf8) == "hello")
        #expect(request.value(forHTTPHeaderField: "Content-Type") == "text/plain")
    }

    @Test
    func requestDoesNotInjectContentTypeWhenHeaderAlreadyExists() throws {
        let components = URLRequestComponents(
            method: .post,
            scheme: .https,
            host: "api.example.com",
            path: "/messages",
            headers: [.contentType(.xml)],
            body: .plain("hello")
        )

        let request = try components.asURLRequest()

        #expect(request.value(forHTTPHeaderField: "Content-Type") == "application/xml")
    }

    @Test
    func requestPreservesBodyForGet() throws {
        let components = URLRequestComponents(
            method: .get,
            scheme: .https,
            host: "api.example.com",
            path: "/messages",
            body: .plain("ignored")
        )

        let request = try components.asURLRequest()

        #expect(String(data: try #require(request.httpBody), encoding: .utf8) == "ignored")
        #expect(request.value(forHTTPHeaderField: "Content-Type") == "text/plain")
    }

    @Test
    func requestPreservesBodyForDelete() throws {
        let components = URLRequestComponents(
            method: .delete,
            scheme: .https,
            host: "api.example.com",
            path: "/messages",
            body: .plain("delete-payload")
        )

        let request = try components.asURLRequest()

        #expect(String(data: try #require(request.httpBody), encoding: .utf8) == "delete-payload")
        #expect(request.value(forHTTPHeaderField: "Content-Type") == "text/plain")
    }

    @Test
    func invalidComponentsThrowBadURL() {
        let components = URLRequestComponents(
            method: .get,
            scheme: .https,
            host: "bad host",
            path: "/broken"
        )

        #expect(throws: URLError.self) {
            _ = try components.asURLRequest()
        }
    }

    @Test
    func curlDescriptionIncludesHeadersAndBody() {
        let components = URLRequestComponents(
            method: .post,
            scheme: .https,
            host: "api.example.com",
            path: "messages",
            headers: [.accept(.json)],
            body: .plain("hello")
        )

        let curl = components.curlDescription

        #expect(curl.contains("curl -X POST 'https://api.example.com/messages'"))
        #expect(curl.contains("-H 'Accept: application/json'"))
        #expect(curl.contains("-d 'hello'"))
        #expect(components.debugDescription == curl)
    }

    @Test(arguments: [
        HTTPMethod.get,
        HTTPMethod.post,
        .delete,
        .put,
        .patch,
        .options,
        .head
    ])
    func requestPreservesExplicitHTTPMethod(_ method: HTTPMethod) throws {
        let components = URLRequestComponents(
            method: method,
            scheme: .https,
            host: "api.example.com",
            path: "/method"
        )

        let request = try components.asURLRequest()

        #expect(request.httpMethod == method.rawValue)
    }

    @Test
    func urlSupportsPortAndFragment() {
        let components = URLRequestComponents(
            method: .get,
            scheme: .https,
            host: "api.example.com",
            port: 8443,
            path: "/items",
            fragment: "details"
        )

        #expect(components.url?.absoluteString == "https://api.example.com:8443/items#details")
    }

    @Test
    func urlSupportsPathQueryPortAndFragmentTogether() {
        let components = URLRequestComponents(
            method: .get,
            scheme: .https,
            host: "api.example.com",
            port: 8080,
            path: "search",
            fragment: "top",
            queryItems: [
                URLQueryItem(name: "q", value: "swift")
            ]
        )

        #expect(components.url?.absoluteString == "https://api.example.com:8080/search?q=swift#top")
    }
}

struct HTTPBodyTests {
    @Test
    func jsonBodyEncodesEncodableValue() throws {
        struct Payload: Encodable, Sendable {
            let id: Int
            let title: String
        }

        let body = try HTTPBody.json(Payload(id: 7, title: "Track"))
        let encoded = body.asData()
        let data = try #require(encoded)
        let json = try #require(
            JSONSerialization.jsonObject(with: data) as? [String: Any]
        )

        #expect(json["id"] as? Int == 7)
        #expect(json["title"] as? String == "Track")
        #expect(body.contentType == .contentType(.json))
    }

    @Test
    func formUrlEncodedBodyUsesPercentEncodedQuery() throws {
        let body = HTTPBody.formURLEncoded(
            items: URLQueryItem(name: "title", value: "Taylor Swift"),
            URLQueryItem(name: "city", value: "A+B")
        )

        let encoded = body.asData()
        let data = try #require(encoded)

        #expect(String(data: data, encoding: .utf8) == "title=Taylor%20Swift&city=A+B")
        #expect(body.contentType == .contentType(.formURLEncoded))
    }

    @Test
    func plainBodyMatchesExpectedPayload() {
        #expect(HTTPBody.plain("hello").asData() == "hello".data(using: .utf8))
    }

    @Test
    func binaryBodyMatchesExpectedPayload() {
        #expect(HTTPBody.data(Data([0x01, 0x02])).asData() == Data([0x01, 0x02]))
    }

    @Test
    func emptyBodyProducesNoPayload() {
        #expect(HTTPBody.empty.asData() == nil)
    }

    @Test
    func stringLiteralCreatesPlainBody() {
        let body: HTTPBody = "hello"

        #expect(body.asData() == "hello".data(using: .utf8))
        #expect(body.contentType == .contentType(.plain))
    }

    @Test
    func dataBodyPreservesCustomContentType() {
        let body = HTTPBody.data(
            Data([0xAA, 0xBB]),
            contentType: .custom("application/octet-stream+custom")
        )

        #expect(body.asData() == Data([0xAA, 0xBB]))
        #expect(body.contentType == .contentType(.custom("application/octet-stream+custom")))
    }

    @Test
    func invalidJSONFailsDuringBodyCreation() {
        struct InvalidValue: Encodable, Sendable {
            func encode(to encoder: Encoder) throws {
                var container = encoder.singleValueContainer()
                try container.encode(Double.infinity)
            }
        }

        #expect(throws: Error.self) {
            _ = try HTTPBody.json(InvalidValue())
        }
    }

    @Test
    func multipartBodyEncodesSingleFormField() throws {
        let boundary = "boundary-123"
        let body = HTTPBody.multipart(
            [
                .formField(name: "title", value: "Track Finder")
            ],
            boundary: boundary
        )

        let data = try #require(body.asData())
        let string = try #require(String(data: data, encoding: .utf8))

        #expect(body.contentType == .contentType(.multipart(boundary: boundary)))
        #expect(string == "--boundary-123\r\nContent-Disposition: form-data; name=\"title\"\r\n\r\nTrack Finder\r\n--boundary-123--\r\n")
    }

    @Test
    func multipartBodyEncodesFormFieldAndFile() throws {
        let boundary = "boundary-456"
        let body = HTTPBody.multipart(
            [
                .formField(name: "title", value: "Track Finder"),
                .file(
                    name: "file",
                    filename: "cover.png",
                    contentType: .custom("image/png"),
                    data: Data([0x89, 0x50, 0x4E, 0x47])
                )
            ],
            boundary: boundary
        )

        let data = try #require(body.asData())
        let expectedPrefix = Data("--boundary-456\r\nContent-Disposition: form-data; name=\"title\"\r\n\r\nTrack Finder\r\n--boundary-456\r\nContent-Disposition: form-data; name=\"file\"; filename=\"cover.png\"\r\nContent-Type: image/png\r\n\r\n".utf8)
        let expectedSuffix = Data("\r\n--boundary-456--\r\n".utf8)

        #expect(data.starts(with: expectedPrefix))
        #expect(Data(data.suffix(expectedSuffix.count)) == expectedSuffix)
        #expect(body.contentType == .contentType(.multipart(boundary: boundary)))
    }

    @Test
    func multipartBodyUsesProvidedBoundary() {
        let body = HTTPBody.multipart([], boundary: "custom-boundary")

        #expect(body.contentType == .contentType(.multipart(boundary: "custom-boundary")))
    }

    @Test
    func multipartFilePartReadsDataAndUsesFilenameFromURL() throws {
        let fileURL = try makeTemporaryFile(
            named: "cover.png",
            data: Data([0x89, 0x50, 0x4E, 0x47])
        )
        defer { try? FileManager.default.removeItem(at: fileURL) }

        let part = try HTTPBody.MultipartPart.file(name: "cover", fileURL: fileURL)

        #expect(part.name == "cover")
        #expect(part.filename == "cover.png")
        #expect(part.data == Data([0x89, 0x50, 0x4E, 0x47]))
        #expect(part.contentType == .custom("image/png"))
    }

    @Test
    func multipartFilePartAllowsExplicitFilenameOverride() throws {
        let fileURL = try makeTemporaryFile(
            named: "track.json",
            data: Data("{\"ok\":true}".utf8)
        )
        defer { try? FileManager.default.removeItem(at: fileURL) }

        let part = try HTTPBody.MultipartPart.file(
            name: "payload",
            fileURL: fileURL,
            filename: "renamed.json"
        )

        #expect(part.filename == "renamed.json")
        #expect(part.contentType == .custom("application/json"))
    }

    @Test
    func multipartFilePartPrefersExplicitContentTypeOverInferredType() throws {
        let fileURL = try makeTemporaryFile(
            named: "cover.png",
            data: Data([0x89, 0x50, 0x4E, 0x47])
        )
        defer { try? FileManager.default.removeItem(at: fileURL) }

        let part = try HTTPBody.MultipartPart.file(
            name: "cover",
            fileURL: fileURL,
            contentType: .custom("application/x-custom-image")
        )

        #expect(part.contentType == .custom("application/x-custom-image"))
    }

    @Test
    func multipartFilePartLeavesUnknownExtensionUntyped() throws {
        let fileURL = try makeTemporaryFile(
            named: "blob.unknownext",
            data: Data([0x01, 0x02, 0x03])
        )
        defer { try? FileManager.default.removeItem(at: fileURL) }

        let part = try HTTPBody.MultipartPart.file(name: "blob", fileURL: fileURL)

        #expect(part.contentType == nil)
    }

    @Test
    func multipartFilePartThrowsForMissingFileURL() {
        let missingURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)

        #expect(throws: Error.self) {
            _ = try HTTPBody.MultipartPart.file(name: "missing", fileURL: missingURL)
        }
    }

    @Test
    func multipartFileURLPartProducesSameWirePayloadAsRawDataPart() throws {
        let boundary = "boundary-file-url"
        let fileData = Data([0x89, 0x50, 0x4E, 0x47])
        let fileURL = try makeTemporaryFile(named: "cover.png", data: fileData)
        defer { try? FileManager.default.removeItem(at: fileURL) }

        let rawDataBody = HTTPBody.multipart(
            [
                .file(
                    name: "cover",
                    filename: "cover.png",
                    contentType: .custom("image/png"),
                    data: fileData
                )
            ],
            boundary: boundary
        )

        let fileURLBody = HTTPBody.multipart(
            [
                try .file(
                    name: "cover",
                    fileURL: fileURL,
                    contentType: .custom("image/png")
                )
            ],
            boundary: boundary
        )

        #expect(rawDataBody.asData() == fileURLBody.asData())
    }

    @Test
    func publicAPIIsSendableAcrossAsyncBoundary() async throws {
        struct Payload: Encodable, Sendable {
            let value: Int
        }

        let body = try HTTPBody.json(Payload(value: 1))
        let components = URLRequestComponents(
            method: .post,
            scheme: .https,
            host: "api.example.com",
            path: "/sendable",
            headers: [.accept(.json)],
            body: body
        )

        let copied = await Task { components }.value

        #expect(copied.body == body)
        #expect(copied.method == .post)
    }
}

private func makeTemporaryFile(named fileName: String, data: Data) throws -> URL {
    let directory = FileManager.default.temporaryDirectory
        .appendingPathComponent(UUID().uuidString, isDirectory: true)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

    let fileURL = directory.appendingPathComponent(fileName)
    try data.write(to: fileURL)
    return fileURL
}

struct HTTPHeaderTests {
    @Test
    func equalityIgnoresHeaderKeyCase() {
        #expect(HTTPHeader.key("x-token", value: "abc") == HTTPHeader.key("X-Token", value: "abc"))
        #expect(HTTPHeader.key("x-token", value: "abc") != HTTPHeader.key("x-token", value: "xyz"))
    }

    @Test
    func rawValueRoundTripsKnownHeaders() throws {
        let accept = try #require(HTTPHeader(rawValue: ("Accept", "application/json")))
        let contentType = try #require(HTTPHeader(rawValue: ("Content-Type", "text/plain")))
        let custom = try #require(HTTPHeader(rawValue: ("X-Trace", "123")))

        #expect(accept == .accept(.json))
        #expect(contentType == .contentType(.plain))
        #expect(custom == .key("X-Trace", value: "123"))
        #expect(custom.rawValue.key == "X-Trace")
        #expect(custom.rawValue.value == "123")
    }

    @Test
    func sequenceProjectionUsesLatestValuePerKey() {
        let headers: [HTTPHeader] = [
            .accept(.json),
            .key("X-Trace", value: "first"),
            .key("X-Trace", value: "second")
        ]

        let dictionary = headers.asDictionary

        #expect(dictionary["Accept"] == "application/json")
        #expect(dictionary["X-Trace"] == "second")
    }

    @Test
    func contentTypeRoundTripsMultipartAndCustomValues() throws {
        let multipart = try #require(HTTPHeader.ContentType(rawValue: "multipart/form-data; boundary=abc123"))
        let custom = try #require(HTTPHeader.ContentType(rawValue: "application/vnd.api+json"))

        #expect(multipart == .multipart(boundary: "abc123"))
        #expect(custom == .custom("application/vnd.api+json"))
        #expect(custom.rawValue == "application/vnd.api+json")
    }

    @Test
    func acceptTypeSupportsStringLiteralFallback() {
        let type: HTTPHeader.AcceptType = "application/problem+json"

        #expect(type == .custom("application/problem+json"))
        #expect(type.description == "application/problem+json")
    }
}

struct URLQueryPercentEncodedTests {
    @Test
    func stringAndUrlValuesExposePercentEncodedRepresentation() {
        let string = "https://example.com/a path?q=hello world&tag=swift"
        let url = URL(string: string)

        #expect(string.urlQueryPercentEncoded == "https://example.com/a%20path?q=hello%20world&tag=swift")
        #expect(url?.urlQueryPercentEncoded == "https://example.com/a%2520path?q=hello%2520world&tag=swift")
    }

    @Test
    func queryItemInitializerUsesEncodedUrlString() {
        let item = URLQueryItem(name: "url", url: URL(string: "https://example.com/hello world"))

        #expect(item.name == "url")
        #expect(item.value == "https://example.com/hello%2520world")
    }
}

struct URLSchemeTests {
    @Test
    func rawValueRoundTripSupportsBuiltInAndCustomSchemes() throws {
        #expect(try #require(URLScheme(rawValue: "http")).rawValue == "http")
        #expect(try #require(URLScheme(rawValue: "https")).rawValue == "https")
        #expect(try #require(URLScheme(rawValue: "my-app")).rawValue == "my-app")
    }
}
