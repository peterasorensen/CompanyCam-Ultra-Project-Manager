//
//  APIError.swift
//  CompanyCamProjectManagement
//
//  API error definitions and handling
//

import Foundation

/// Comprehensive API error types
enum APIError: LocalizedError {
    case invalidURL
    case invalidResponse
    case unauthorized
    case forbidden
    case notFound
    case rateLimited
    case serverError(Int)
    case httpError(Int)
    case networkError(Error)
    case decodingError(Error)
    case encodingError(Error)
    case tokenExpired
    case tokenRefreshFailed
    case unknown

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "The URL is invalid."
        case .invalidResponse:
            return "The server response was invalid."
        case .unauthorized:
            return "You are not authorized. Please log in again."
        case .forbidden:
            return "You don't have permission to access this resource."
        case .notFound:
            return "The requested resource was not found."
        case .rateLimited:
            return "Too many requests. Please try again later."
        case .serverError(let code):
            return "Server error occurred (code: \(code)). Please try again."
        case .httpError(let code):
            return "HTTP error occurred (code: \(code))."
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        case .decodingError(let error):
            return "Failed to decode response: \(error.localizedDescription)"
        case .encodingError(let error):
            return "Failed to encode request: \(error.localizedDescription)"
        case .tokenExpired:
            return "Your session has expired. Please log in again."
        case .tokenRefreshFailed:
            return "Failed to refresh authentication token."
        case .unknown:
            return "An unknown error occurred."
        }
    }

    var recoverySuggestion: String? {
        switch self {
        case .unauthorized, .tokenExpired:
            return "Please log in again to continue."
        case .forbidden:
            return "Contact your administrator for access."
        case .notFound:
            return "The resource may have been deleted or moved."
        case .rateLimited:
            return "Wait a few moments before trying again."
        case .serverError:
            return "The server is experiencing issues. Please try again later."
        case .networkError:
            return "Check your internet connection and try again."
        default:
            return "Please try again or contact support if the problem persists."
        }
    }

    var isRetryable: Bool {
        switch self {
        case .rateLimited, .serverError, .networkError:
            return true
        case .unauthorized, .tokenExpired:
            return true // Can retry after token refresh
        default:
            return false
        }
    }

    var requiresReauthentication: Bool {
        switch self {
        case .unauthorized, .tokenExpired, .tokenRefreshFailed:
            return true
        default:
            return false
        }
    }
}
