import Foundation

public struct HTTPBody: Hashable, Sendable {
    private let payload: Data?
    public let contentType: HTTPHeader?

    private init(payload: Data?, contentType: HTTPHeader?) {
        self.payload = payload
        self.contentType = contentType
    }

    public static let empty = HTTPBody(payload: nil, contentType: nil)

    public static func json<Value: Encodable & Sendable>(
        _ value: Value,
        encoder: JSONEncoder = JSONEncoder()
    ) throws -> HTTPBody {
        try HTTPBody(
            payload: encoder.encode(value),
            contentType: .contentType(.json)
        )
    }

    public static func formURLEncoded(_ items: [URLQueryItem]) -> HTTPBody {
        var urlComponents = URLComponents()
        urlComponents.queryItems = items
        let query = urlComponents.percentEncodedQuery ?? ""
        return HTTPBody(
            payload: query.data(using: .utf8),
            contentType: .contentType(.formURLEncoded)
        )
    }

    public static func formURLEncoded(items: URLQueryItem...) -> HTTPBody {
        formURLEncoded(items)
    }

    public static func plain(_ string: String) -> HTTPBody {
        HTTPBody(
            payload: string.data(using: .utf8),
            contentType: .contentType(.plain)
        )
    }

    public static func data(
        _ data: Data,
        contentType: HTTPHeader.ContentType? = nil
    ) -> HTTPBody {
        HTTPBody(
            payload: data,
            contentType: contentType.map(HTTPHeader.contentType)
        )
    }

    public func asData() -> Data? {
        payload
    }
}

extension HTTPBody: ExpressibleByStringLiteral {
    public init(stringLiteral value: String) {
        self = .plain(value)
    }
}
