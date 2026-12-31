import Foundation

/// Why a call failed.
public enum FormhintError: Error, Equatable {
    /// 401: the API key does not exist, or it was deleted.
    case authentication(message: String)
    /// 403: the key is limited to web pages of its sites, or its account is blocked. Apps and servers need a key
    /// with no sites.
    case accessDenied(message: String)
    /// 404: there is nothing for this country code.
    case notFound(message: String)
    /// 400, 413, 414 or 422: a parameter is missing, malformed or too long. The message names it.
    case invalidRequest(message: String)
    /// 429: the key's daily quota is used up, or too many calls came within a minute. The message says which.
    /// retryAfter: seconds until calls are answered again, up to a minute, or until midnight UTC for the quota.
    case rateLimit(message: String, retryAfter: Int?)
    /// Any other status, or an answer that is not the JSON the API sends.
    case server(message: String, status: Int)
    /// No answer came: the name did not resolve, the connection failed, the time ran out.
    case connection(message: String)
    /// The call was cancelled.
    case cancelled

    static func answer(status: Int, message: String, retryAfter: Int?) -> FormhintError {
        switch status {
        case 401: return .authentication(message: message)
        case 403: return .accessDenied(message: message)
        case 404: return .notFound(message: message)
        case 400, 413, 414, 422: return .invalidRequest(message: message)
        case 429: return .rateLimit(message: message, retryAfter: retryAfter)
        default: return .server(message: message, status: status)
        }
    }
}

extension FormhintError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .authentication(let message), .accessDenied(let message), .notFound(let message),
             .invalidRequest(let message), .rateLimit(let message, _), .server(let message, _),
             .connection(let message):
            return message
        case .cancelled:
            return "The call was cancelled"
        }
    }
}
