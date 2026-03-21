import Foundation

/// A strongly typed model for constructing an HTTP ``URLRequest``.
public struct URLRequestComponents: Hashable, Sendable {
    /// The HTTP method to apply to the request.
    public let method: HTTPMethod
    /// The URL scheme used to build the request URL.
    public let scheme: URLScheme
    /// The host portion of the request URL.
    public let host: String
    /// The port used to build the request URL, if any.
    public let port: Int?
    /// The path portion of the request URL.
    public let path: String
    /// The URL fragment, if any.
    public let fragment: String?
    /// The query items used to build the request URL.
    public let queryItems: [URLQueryItem]
    /// The HTTP headers applied to the request.
    public let headers: [HTTPHeader]
    /// The request body payload.
    public let body: HTTPBody
    /// The timeout interval applied to the request.
    public let timeout: TimeInterval
    /// The cache policy applied to the request.
    public let cachePolicy: URLRequest.CachePolicy

    /// Creates a request component model from explicit collections of query items and headers.
    public init(
        method: HTTPMethod,
        scheme: URLScheme,
        host: String,
        port: Int? = nil,
        path: String,
        fragment: String? = nil,
        queryItems: [URLQueryItem] = [],
        headers: [HTTPHeader] = [],
        body: HTTPBody = .empty,
        timeout: TimeInterval = 60.0,
        cachePolicy: URLRequest.CachePolicy = .useProtocolCachePolicy
    ) {
        self.scheme = scheme
        self.host = host
        self.port = port
        self.path = path
        self.fragment = fragment
        self.method = method
        self.queryItems = queryItems
        self.headers = headers
        self.body = body
        self.timeout = timeout
        self.cachePolicy = cachePolicy
    }

    /// Creates a request component model from variadic query items and headers.
    public init(
        method: HTTPMethod,
        scheme: URLScheme,
        host: String,
        port: Int? = nil,
        path: String,
        fragment: String? = nil,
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
            port: port,
            path: path,
            fragment: fragment,
            queryItems: queryItems,
            headers: headers,
            body: body,
            timeout: timeout,
            cachePolicy: cachePolicy
        )
    }

    /// Hashes the URL-derived request identity and method.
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
        urlComponents.port = port
        urlComponents.path = path.hasPrefix("/") ? path : "/" + path
        urlComponents.fragment = fragment
        if queryItems.isEmpty == false {
            urlComponents.queryItems = queryItems.filter { $0.value != nil }
        }
        return urlComponents
    }

    /// The URL generated from the current request components.
    var url: URL? {
        urlComponents.url
    }

    /// Materializes the typed components into a Foundation ``URLRequest``.
    func asURLRequest() throws -> URLRequest {
        guard let endpointURL = urlComponents.url else {
            throw URLError(.badURL)
        }

        var request = URLRequest(url: endpointURL, cachePolicy: cachePolicy, timeoutInterval: timeout)
        request.httpMethod = method.rawValue

        headers.forEach { header in
            request.setValue(header.value, forHTTPHeaderField: header.key)
        }

        if let body = body.asData() {
            request.httpBody = body
        }

        if let contentType = body.contentType, headers.allSatisfy({ $0.key != contentType.key }) {
            request.setValue(contentType.value, forHTTPHeaderField: contentType.key)
        }

        return request
    }
}

extension URLRequestComponents: CustomDebugStringConvertible {
    /// A `curl`-like debug representation of the request.
    public var debugDescription: String {
        curlDescription
    }
}

public extension URLRequestComponents {
    /// A `curl` command approximation useful for logging and debugging.
    var curlDescription: String {
        var components = ["curl -X \(method.rawValue) '\(url?.absoluteString ?? "<invalid URL>")'"]
        for header in headers {
            components.append("-H '\(header.key): \(header.value)'")
        }
        if let bodyData = body.asData(),
           let bodyString = String(data: bodyData, encoding: .utf8) {
            components.append("-d '\(bodyString)'")
        }
        return components.joined(separator: " \\\n  ")
    }
}
