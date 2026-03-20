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

    func download(request: URLRequestComponents) async throws -> (URL, HTTPURLResponse) {
        let request = try request.asURLRequest()
        let (url, response) = try await withCheckedThrowingContinuation {
            (continuation: CheckedContinuation<(URL, URLResponse), Error>) in
            let task = downloadTask(with: request) { url, response, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }

                guard let url, let response else {
                    continuation.resume(throwing: URLError(.unknown))
                    return
                }

                continuation.resume(returning: (url, response))
            }

            task.resume()
        }

        guard let http = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }

        return (url, http)
    }
}
