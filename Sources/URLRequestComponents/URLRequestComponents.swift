import Foundation

public struct URLRequestComponents: Hashable, Sendable {
    public let method: HTTPMethod
    public let scheme: URLScheme
    public let host: String
    public let path: String
    public let queryItems: [URLQueryItem]
    public let headers: [HTTPHeader]
    public let body: HTTPBody
    public let timeout: TimeInterval
    public let cachePolicy: URLRequest.CachePolicy

    public init(
        method: HTTPMethod,
        scheme: URLScheme,
        host: String,
        path: String,
        queryItems: [URLQueryItem] = [],
        headers: [HTTPHeader] = [],
        body: HTTPBody = .empty,
        timeout: TimeInterval = 60.0,
        cachePolicy: URLRequest.CachePolicy = .useProtocolCachePolicy
    ) {
        self.scheme = scheme
        self.host = host
        self.path = path
        self.method = method
        self.queryItems = queryItems
        self.headers = headers
        self.body = body
        self.timeout = timeout
        self.cachePolicy = cachePolicy
    }

    public init(
        method: HTTPMethod,
        scheme: URLScheme,
        host: String,
        path: String,
        queryItems: URLQueryItem...,
        headers: HTTPHeader...,
        body: HTTPBody = .empty,
        timeout: TimeInterval = 60.0,
        cachePolicy: URLRequest.CachePolicy = .useProtocolCachePolicy
    ) {
        self.init(
            method: method,
            scheme: scheme,
            host: host,
            path: path,
            queryItems: queryItems,
            headers: headers,
            body: body,
            timeout: timeout,
            cachePolicy: cachePolicy
        )
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(url)
        hasher.combine(method)
    }

    public static func == (lhs: URLRequestComponents, rhs: URLRequestComponents) -> Bool {
        lhs.url == rhs.url &&
        lhs.method == rhs.method &&
        lhs.headers == rhs.headers
    }
}

public extension URLRequestComponents {
    internal var urlComponents: URLComponents {
        var urlComponents = URLComponents()
        urlComponents.scheme = scheme.rawValue
        urlComponents.host = host
        urlComponents.path = path.hasPrefix("/") ? path : "/" + path
        if queryItems.isEmpty == false {
            urlComponents.queryItems = queryItems.filter { $0.value != nil }
        }
        return urlComponents
    }

    var url: URL? {
        urlComponents.url
    }

    func asURLRequest() throws -> URLRequest {
        guard let endpointURL = urlComponents.url else {
            throw URLError(.badURL)
        }

        var request = URLRequest(url: endpointURL, cachePolicy: cachePolicy, timeoutInterval: timeout)
        request.httpMethod = method.rawValue

        headers.forEach { header in
            request.setValue(header.value, forHTTPHeaderField: header.key)
        }

        if method.allowsBody {
            if let body = body.asData() {
                request.httpBody = body
            }

            if let contentType = body.contentType, headers.allSatisfy({ $0.key != contentType.key }) {
                request.setValue(contentType.value, forHTTPHeaderField: contentType.key)
            }
        }

        return request
    }
}

extension URLRequestComponents: CustomDebugStringConvertible {
    public var debugDescription: String {
        curlDescription
    }
}

public extension URLRequestComponents {
    var curlDescription: String {
        var components = ["curl -X \(method.rawValue) '\(url?.absoluteString ?? "<invalid URL>")'"]
        for header in headers {
            components.append("-H '\(header.key): \(header.value)'")
        }
        if method.allowsBody,
           let bodyData = body.asData(),
           let bodyString = String(data: bodyData, encoding: .utf8) {
            components.append("-d '\(bodyString)'")
        }
        return components.joined(separator: " \\\n  ")
    }
}
