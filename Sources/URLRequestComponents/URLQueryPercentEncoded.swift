import Foundation

public extension URLQueryItem {
    init(name: String, url: URL?) {
        self.init(name: name, value: url?.urlQueryPercentEncoded)
    }
}

public extension URL {
    var urlQueryPercentEncoded: String? {
        absoluteString.urlQueryPercentEncoded
    }
}

public extension String {
    var urlQueryPercentEncoded: String? {
        addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed)
    }
}
