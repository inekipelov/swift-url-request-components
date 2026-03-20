public enum URLScheme: Sendable {
    case http
    case https
    case custom(String)
}

extension URLScheme: RawRepresentable {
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
