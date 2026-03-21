import Foundation

/// A strongly typed HTTP header field and value pair.
public enum HTTPHeader: Hashable, Sendable {
    /// The `Accept` header.
    case accept(AcceptType)
    /// The `Authorization` header.
    case authorization(String)
    /// The `Content-Type` header.
    case contentType(ContentType)
    /// The `User-Agent` header.
    case userAgent(String)
    /// A custom header field.
    case key(String, value: String)

    public static func == (lhs: HTTPHeader, rhs: HTTPHeader) -> Bool {
        lhs.key.caseInsensitiveCompare(rhs.key) == .orderedSame &&
        lhs.value == rhs.value
    }
}

extension HTTPHeader {
    /// The header field name.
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

    /// The header field value.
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
    /// Creates a typed header from a raw key/value pair.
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

    /// The raw key/value representation of the header.
    public var rawValue: (key: String, value: String) {
        (key: key, value: value)
    }
}

extension HTTPHeader: CustomStringConvertible {
    /// A `Key: Value` string representation of the header.
    public var description: String {
        "\(key): \(value)"
    }
}

public extension HTTPHeader {
    /// Common HTTP content type values.
    enum ContentType: Hashable, Sendable {
        /// `application/json`
        case json
        /// `application/x-www-form-urlencoded`
        case formURLEncoded
        /// `multipart/form-data` with an explicit boundary.
        case multipart(boundary: String)
        /// `application/xml`
        case xml
        /// `text/plain`
        case plain
        /// A custom content type value.
        case custom(String)
    }
}

extension HTTPHeader.ContentType: RawRepresentable {
    /// Creates a content type from its raw header value.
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

    /// The raw header value for the content type.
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
    /// The raw header value for the content type.
    public var description: String {
        rawValue
    }
}

public extension HTTPHeader {
    /// Common `Accept` header values.
    enum AcceptType: Hashable, Sendable {
        /// `application/json`
        case json
        /// `text/html`
        case html
        /// `text/plain`
        case plain
        /// `*/*`
        case any
        /// A custom accept value.
        case custom(String)
    }
}

extension HTTPHeader.AcceptType: RawRepresentable {
    /// Creates an accept type from its raw header value.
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

    /// The raw header value for the accept type.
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
    /// The raw header value for the accept type.
    public var description: String {
        rawValue
    }
}

extension HTTPHeader.AcceptType: ExpressibleByStringLiteral {
    public typealias StringLiteralType = String
    public typealias UnicodeScalarLiteralType = String
    public typealias ExtendedGraphemeClusterLiteralType = String

    /// Creates an accept type from a string literal.
    public init(stringLiteral value: String) {
        self = Self(rawValue: value) ?? .custom(value)
    }

    /// Creates an accept type from a Unicode scalar literal.
    public init(unicodeScalarLiteral value: String) {
        self = Self(rawValue: value) ?? .custom(value)
    }

    /// Creates an accept type from an extended grapheme cluster literal.
    public init(extendedGraphemeClusterLiteral value: String) {
        self = Self(rawValue: value) ?? .custom(value)
    }
}

public extension Sequence where Element == HTTPHeader {
    /// A dictionary projection of the header sequence keyed by header name.
    ///
    /// When duplicate keys exist, the last value wins.
    var asDictionary: [String: String] {
        Dictionary(map { ($0.key, $0.value) }, uniquingKeysWith: { $1 })
    }
}
