/// A URL scheme used to build a request URL.
public enum URLScheme: Sendable {
    /// `http`
    case http
    /// `https`
    case https
    /// A custom scheme value.
    case custom(String)
}

extension URLScheme: RawRepresentable {
    /// Creates a scheme from its raw string value.
    public init?(rawValue: String) {
        switch rawValue {
        case "http":
            self = .http
        case "https":
            self = .https
        default:
            self = .custom(rawValue)
        }
    }

    /// The raw string value of the scheme.
    public var rawValue: String {
        switch self {
        case .http:
            return "http"
        case .https:
            return "https"
        case .custom(let value):
            return value
        }
    }
}
