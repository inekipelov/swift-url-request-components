import Foundation

public extension URLQueryItem {
    /// Creates a query item by percent-encoding a URL as the value.
    init(name: String, url: URL?) {
        self.init(name: name, value: url?.urlQueryPercentEncoded)
    }
}

public extension URL {
    /// A percent-encoded representation suitable for use as a query value.
    var urlQueryPercentEncoded: String? {
        absoluteString.urlQueryPercentEncoded
    }
}

public extension String {
    /// A percent-encoded representation suitable for use as a query value.
    var urlQueryPercentEncoded: String? {
        addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed)
    }
}
