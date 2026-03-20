import Foundation

/// A typed HTTP body payload that can be attached to a ``URLRequestComponents`` value.
public struct HTTPBody: Hashable, Sendable {
    private let payload: Data?
    /// The content type associated with the body payload, if any.
    public let contentType: HTTPHeader?

    private init(payload: Data?, contentType: HTTPHeader?) {
        self.payload = payload
        self.contentType = contentType
    }

    /// Returns the encoded body payload as raw data.
    public func asData() -> Data? {
        payload
    }
}

public extension HTTPBody {
    /// An empty body payload.
    static let empty = HTTPBody(payload: nil, contentType: nil)

    /// Encodes a `Sendable` `Encodable` value as JSON.
    static func json<Value: Encodable & Sendable>(
        _ value: Value,
        encoder: JSONEncoder = JSONEncoder()
    ) throws -> HTTPBody {
        try HTTPBody(
            payload: encoder.encode(value),
            contentType: .contentType(.json)
        )
    }

    /// Encodes query items as an `application/x-www-form-urlencoded` payload.
    static func formURLEncoded(_ items: [URLQueryItem]) -> HTTPBody {
        var urlComponents = URLComponents()
        urlComponents.queryItems = items
        let query = urlComponents.percentEncodedQuery ?? ""
        return HTTPBody(
            payload: query.data(using: .utf8),
            contentType: .contentType(.formURLEncoded)
        )
    }

    /// Encodes variadic query items as an `application/x-www-form-urlencoded` payload.
    static func formURLEncoded(items: URLQueryItem...) -> HTTPBody {
        formURLEncoded(items)
    }

    /// Encodes a plain UTF-8 string payload.
    static func plain(_ string: String) -> HTTPBody {
        HTTPBody(
            payload: string.data(using: .utf8),
            contentType: .contentType(.plain)
        )
    }

    /// Wraps raw body data with an optional content type.
    static func data(
        _ data: Data,
        contentType: HTTPHeader.ContentType? = nil
    ) -> HTTPBody {
        HTTPBody(
            payload: data,
            contentType: contentType.map(HTTPHeader.contentType)
        )
    }

    /// Encodes multipart form data using the provided parts and boundary.
    static func multipart(
        _ parts: [MultipartPart],
        boundary: String = UUID().uuidString
    ) -> HTTPBody {
        let encoded = parts.reduce(into: Data()) { data, part in
            data.append("--\(boundary)\r\n".utf8Data)
            data.append("Content-Disposition: form-data; name=\"\(part.name)\"".utf8Data)

            if let filename = part.filename {
                data.append("; filename=\"\(filename)\"".utf8Data)
            }

            data.append("\r\n".utf8Data)

            if let contentType = part.contentType {
                data.append("Content-Type: \(contentType.rawValue)\r\n".utf8Data)
            }

            data.append("\r\n".utf8Data)
            data.append(part.data)
            data.append("\r\n".utf8Data)
        }

        var payload = encoded
        payload.append("--\(boundary)--\r\n".utf8Data)

        return HTTPBody(
            payload: payload,
            contentType: .contentType(.multipart(boundary: boundary))
        )
    }
}

extension HTTPBody: ExpressibleByStringLiteral {
    /// Creates a plain text body from a string literal.
    public init(stringLiteral value: String) {
        self = .plain(value)
    }
}

public extension HTTPBody {
    /// A single part inside a multipart form body.
    struct MultipartPart: Hashable, Sendable {
        /// The multipart field name.
        public let name: String
        /// The file name reported in the part metadata, if any.
        public let filename: String?
        /// The content type associated with the part payload, if any.
        public let contentType: HTTPHeader.ContentType?
        /// The raw bytes for this multipart part.
        public let data: Data

        /// Creates a multipart part from raw data.
        public init(
            name: String,
            filename: String? = nil,
            contentType: HTTPHeader.ContentType? = nil,
            data: Data
        ) {
            self.name = name
            self.filename = filename
            self.contentType = contentType
            self.data = data
        }

        /// Creates a plain text multipart form field.
        public static func formField(name: String, value: String) -> MultipartPart {
            MultipartPart(
                name: name,
                data: value.utf8Data
            )
        }

        /// Creates a multipart file part.
        public static func file(
            name: String,
            filename: String,
            contentType: HTTPHeader.ContentType,
            data: Data
        ) -> MultipartPart {
            MultipartPart(
                name: name,
                filename: filename,
                contentType: contentType,
                data: data
            )
        }
    }
}

private extension String {
    var utf8Data: Data {
        Data(utf8)
    }
}
