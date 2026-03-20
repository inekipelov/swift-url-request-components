/// An HTTP request method.
public enum HTTPMethod: String, Sendable {
    /// `GET`
    case get = "GET"
    /// `POST`
    case post = "POST"
    /// `PUT`
    case put = "PUT"
    /// `DELETE`
    case delete = "DELETE"
    /// `PATCH`
    case patch = "PATCH"
    /// `OPTIONS`
    case options = "OPTIONS"
    /// `HEAD`
    case head = "HEAD"
}
