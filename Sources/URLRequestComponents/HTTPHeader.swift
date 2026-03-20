import Foundation

public enum HTTPHeader: Hashable, Sendable {
    case accept(AcceptType)
    case authorization(String)
    case contentType(ContentType)
    case userAgent(String)
    case key(String, value: String)

    public static func == (lhs: HTTPHeader, rhs: HTTPHeader) -> Bool {
        lhs.key.caseInsensitiveCompare(rhs.key) == .orderedSame &&
        lhs.value == rhs.value
    }
}

extension HTTPHeader {
    public var key: String {
        switch self {
        case .accept:
            return "Accept"
        case .contentType:
            return "Content-Type"
        case .authorization:
            return "Authorization"
        case .userAgent:
            return "User-Agent"
        case .key(let key, _):
            return key
        }
    }

    public var value: String {
        switch self {
        case .accept(let type):
            type.description
        case .authorization(let value):
            value
        case .contentType(let type):
            type.description
        case .userAgent(let value):
            value
        case .key(_, let value):
            value
        }
    }
}

extension HTTPHeader: RawRepresentable {
    public init?(rawValue: (key: String, value: String)) {
        switch rawValue.key.lowercased() {
        case "accept":
            guard let value = AcceptType(rawValue: rawValue.value) else {
                return nil
            }
            self = .accept(value)
        case "authorization":
            self = .authorization(rawValue.value)
        case "content-type":
            guard let value = ContentType(rawValue: rawValue.value) else {
                return nil
            }
            self = .contentType(value)
        case "user-agent":
            self = .userAgent(rawValue.value)
        default:
            self = .key(rawValue.key, value: rawValue.value)
        }
    }

    public var rawValue: (key: String, value: String) {
        (key: key, value: value)
    }
}

extension HTTPHeader: CustomStringConvertible {
    public var description: String {
        "\(key): \(value)"
    }
}

public extension HTTPHeader {
    enum ContentType: Hashable, Sendable {
        case json
        case formURLEncoded
        case multipart(boundary: String)
        case xml
        case plain
        case custom(String)
    }
}

extension HTTPHeader.ContentType: RawRepresentable {
    public init?(rawValue: String) {
        let lower = rawValue.lowercased()
        switch lower {
        case "application/json":
            self = .json
        case "application/x-www-form-urlencoded":
            self = .formURLEncoded
        case let string where string.hasPrefix("multipart/form-data; boundary="):
            guard let boundary = lower.components(separatedBy: "boundary=").last?
                .trimmingCharacters(in: .whitespaces)
            else {
                return nil
            }
            self = .multipart(boundary: boundary)
        case "application/xml":
            self = .xml
        case "text/plain":
            self = .plain
        default:
            self = .custom(rawValue)
        }
    }

    public var rawValue: String {
        switch self {
        case .json:
            return "application/json"
        case .formURLEncoded:
            return "application/x-www-form-urlencoded"
        case .multipart(let boundary):
            return "multipart/form-data; boundary=\(boundary)"
        case .xml:
            return "application/xml"
        case .plain:
            return "text/plain"
        case .custom(let value):
            return value
        }
    }
}

extension HTTPHeader.ContentType: CustomStringConvertible {
    public var description: String {
        rawValue
    }
}

public extension HTTPHeader {
    enum AcceptType: Hashable, Sendable {
        case json
        case html
        case plain
        case any
        case custom(String)
    }
}

extension HTTPHeader.AcceptType: RawRepresentable {
    public init?(rawValue: String) {
        switch rawValue.lowercased() {
        case "application/json":
            self = .json
        case "text/html":
            self = .html
        case "text/plain":
            self = .plain
        case "*/*":
            self = .any
        default:
            self = .custom(rawValue)
        }
    }

    public var rawValue: String {
        switch self {
        case .json:
            return "application/json"
        case .html:
            return "text/html"
        case .plain:
            return "text/plain"
        case .any:
            return "*/*"
        case .custom(let value):
            return value
        }
    }
}

extension HTTPHeader.AcceptType: CustomStringConvertible {
    public var description: String {
        rawValue
    }
}

extension HTTPHeader.AcceptType: ExpressibleByStringLiteral {
    public typealias StringLiteralType = String
    public typealias UnicodeScalarLiteralType = String
    public typealias ExtendedGraphemeClusterLiteralType = String

    public init(stringLiteral value: String) {
        self = Self(rawValue: value) ?? .custom(value)
    }

    public init(unicodeScalarLiteral value: String) {
        self = Self(rawValue: value) ?? .custom(value)
    }

    public init(extendedGraphemeClusterLiteral value: String) {
        self = Self(rawValue: value) ?? .custom(value)
    }
}

public extension Sequence where Element == HTTPHeader {
    var asDictionary: [String: String] {
        Dictionary(map { ($0.key, $0.value) }, uniquingKeysWith: { $1 })
    }
}
