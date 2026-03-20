import Foundation

public enum HTTPBody {
    case json(Encodable)
    case formURLEncoded([URLQueryItem])
    case plain(String)
    case data(Data)
    case empty

    public static func formURLEncoded(items: URLQueryItem...) -> Self {
        .formURLEncoded(items)
    }

    public func asData() throws -> Data? {
        switch self {
        case .json(let value):
            let encoder = JSONEncoder()
            return try encoder.encode(AnyEncodable(value))
        case .formURLEncoded(let params):
            var urlComponents = URLComponents()
            urlComponents.queryItems = params
            let query = urlComponents.percentEncodedQuery ?? ""
            return query.data(using: .utf8)
        case .plain(let string):
            return string.data(using: .utf8)
        case .data(let data):
            return data
        case .empty:
            return nil
        }
    }

    public var contentType: HTTPHeader? {
        switch self {
        case .json:
            return .contentType(.json)
        case .formURLEncoded:
            return .contentType(.formURLEncoded)
        case .plain:
            return .contentType(.plain)
        case .data, .empty:
            return nil
        }
    }
}

private struct AnyEncodable: Encodable {
    private let encodeClosure: (Encoder) throws -> Void

    init<T: Encodable>(_ wrapped: T) {
        encodeClosure = wrapped.encode
    }

    func encode(to encoder: Encoder) throws {
        try encodeClosure(encoder)
    }
}

extension HTTPBody: ExpressibleByStringLiteral {
    public init(stringLiteral value: String) {
        self = .plain(value)
    }
}
