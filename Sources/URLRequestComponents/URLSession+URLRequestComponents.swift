import Foundation

public extension URLSession {
    func data(request: URLRequestComponents) async throws -> (Data, HTTPURLResponse) {
        let request = try request.asURLRequest()
        let (data, response) = try await data(for: request)

        guard let http = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }

        return (data, http)
    }

    func upload(request: URLRequestComponents) async throws -> (Data, HTTPURLResponse) {
        var request = try request.asURLRequest()
        let bodyData = request.httpBody
        request.httpBody = nil

        let (data, response) = try await upload(for: request, from: bodyData ?? Data())

        guard let http = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }

        return (data, http)
    }

    @available(iOS 15, macOS 12, tvOS 15, watchOS 8, visionOS 1, *)
    func download(request: URLRequestComponents) async throws -> (URL, HTTPURLResponse) {
        let request = try request.asURLRequest()
        let (url, response) = try await download(for: request)

        guard let http = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }

        return (url, http)
    }
}
