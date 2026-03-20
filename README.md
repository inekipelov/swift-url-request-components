# URLRequestComponents

`URLRequestComponents` exposes a lightweight, typed way to build `URLRequest`.

<p align="center">
  <a href="https://swift.org"><img src="https://img.shields.io/badge/Swift-6.0+-F05138?logo=swift&logoColor=white" alt="Swift 6.0+"></a>
  <a href="https://developer.apple.com"><img src="https://img.shields.io/badge/iOS-13.0+-000000?logo=apple" alt="iOS 13.0+"></a>
  <a href="https://developer.apple.com"><img src="https://img.shields.io/badge/macOS-10.15+-000000?logo=apple" alt="macOS 10.15+"></a>
  <a href="https://developer.apple.com"><img src="https://img.shields.io/badge/tvOS-13.0+-000000?logo=apple" alt="tvOS 13.0+"></a>
  <a href="https://developer.apple.com"><img src="https://img.shields.io/badge/watchOS-6.0+-000000?logo=apple" alt="watchOS 6.0+"></a>
  <a href="https://developer.apple.com/visionos/"><img src="https://img.shields.io/badge/visionOS-1.0+-000000?logo=apple" alt="visionOS 1.0+"></a>
</p>

## Usage

```swift
import Foundation
import URLRequestComponents

let components = URLRequestComponents(
    method: .post,
    scheme: .https,
    host: "api.example.com",
    port: 8443,
    path: "v1/messages",
    fragment: "details",
    queryItems: [
        URLQueryItem(name: "locale", value: "en")
    ],
    headers: [
        .accept(.json),
        .authorization("Bearer token")
    ],
    body: try HTTPBody.json(Payload(
        title: "Hello",
        body: "World"
    ))
)

let request = try components.asURLRequest()
print(request.url?.absoluteString ?? "")
// https://api.example.com:8443/v1/messages?locale=en#details

struct Payload: Encodable, Sendable {
    let title: String
    let body: String
}
```

## Query Helpers

```swift
import Foundation
import URLRequestComponents

let deepLink = URL(string: "https://example.com/hello world?tag=swift")!
let item = URLQueryItem(name: "redirect", url: deepLink)

print(item.value ?? "")
// https://example.com/hello%20world?tag=swift
```

## Body Helpers

```swift
import Foundation
import URLRequestComponents

let formBody = HTTPBody.formURLEncoded(
    items: URLQueryItem(name: "query", value: "Taylor Swift"),
    URLQueryItem(name: "limit", value: "10")
)

let request = try URLRequestComponents(
    method: .post,
    scheme: .https,
    host: "api.example.com",
    path: "search",
    body: formBody
).asURLRequest()

print(request.value(forHTTPHeaderField: "Content-Type") ?? "")
// application/x-www-form-urlencoded
```

## Multipart Body

```swift
import Foundation
import URLRequestComponents

let body = HTTPBody.multipart(
    [
        .formField(name: "title", value: "Track Finder"),
        .file(
            name: "cover",
            filename: "cover.png",
            contentType: .custom("image/png"),
            data: imageData
        )
    ]
)

let request = try URLRequestComponents(
    method: .post,
    scheme: .https,
    host: "api.example.com",
    path: "upload",
    body: body
).asURLRequest()

print(request.value(forHTTPHeaderField: "Content-Type") ?? "")
// multipart/form-data; boundary=...
```

## URLSession Convenience

```swift
import Foundation
import URLRequestComponents

let components = URLRequestComponents(
    method: .get,
    scheme: .https,
    host: "api.example.com",
    path: "v1/tracks"
)

let (data, response) = try await URLSession.shared.data(request: components)
print(response.statusCode)
print(data.count)
```
## Installation

Add the package to your `Package.swift` dependencies:

```swift
.package(url: "https://github.com/inekipelov/swift-url-request-components.git", from: "0.1.0")
```
