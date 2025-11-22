//
//  APIClient.swift
//  CompanyCamProjectManagement
//
//  Main API client for handling all network requests
//

import Foundation

/// Main API client for handling all network requests with async/await
actor APIClient {

    // MARK: - Properties

    static let shared = APIClient()

    private let baseURL: URL
    private let session: URLSession
    private let retryPolicy: RetryPolicy

    // MARK: - Configuration

    struct Configuration {
        let baseURL: String
        let webSocketURL: String
        let timeout: TimeInterval
        let maxRetries: Int

        static let production = Configuration(
            baseURL: "https://k480ftwid8.execute-api.us-east-1.amazonaws.com/prod",
            webSocketURL: "wss://your-websocket-id.execute-api.us-east-1.amazonaws.com/prod",
            timeout: 30,
            maxRetries: 3
        )

        static let staging = Configuration(
            baseURL: "https://staging-api.companycam.com/v1",
            webSocketURL: "wss://staging-ws.companycam.com/v1",
            timeout: 30,
            maxRetries: 3
        )
    }

    // Get WebSocket URL for real-time voice
    func getWebSocketURL(endpoint: APIEndpoint) -> String {
        let wsBaseURL = baseURL.absoluteString.replacingOccurrences(of: "https://", with: "wss://")
        return wsBaseURL + endpoint.path
    }

    // MARK: - Initialization

    private init(config: Configuration = .production) {
        guard let url = URL(string: config.baseURL) else {
            fatalError("Invalid base URL: \(config.baseURL)")
        }

        self.baseURL = url
        self.retryPolicy = RetryPolicy(maxRetries: config.maxRetries)

        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = config.timeout
        configuration.timeoutIntervalForResource = config.timeout * 2
        configuration.waitsForConnectivity = true
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData

        self.session = URLSession(configuration: configuration)
    }

    // MARK: - Request Methods

    /// Perform a generic API request with automatic retry and error handling
    func request<T: Decodable>(
        _ endpoint: APIEndpoint,
        method: HTTPMethod = .get,
        body: Encodable? = nil,
        headers: [String: String] = [:],
        isRetryAfterRefresh: Bool = false
    ) async throws -> T {
        print("🚀 APIClient.request called:")
        print("   Method: \(method.rawValue)")
        print("   Endpoint: \(endpoint)")

        var lastError: Error?

        for attempt in 0..<retryPolicy.maxRetries {
            print("   Attempt \(attempt + 1) of \(retryPolicy.maxRetries)")
            do {
                let request = try await buildRequest(
                    endpoint: endpoint,
                    method: method,
                    body: body,
                    headers: headers
                )

                let (data, response) = try await session.data(for: request)

                guard let httpResponse = response as? HTTPURLResponse else {
                    throw APIError.invalidResponse
                }

                // Log response details for debugging
                print("📡 Response status: \(httpResponse.statusCode)")
                if let responseString = String(data: data, encoding: .utf8) {
                    print("📡 Response body (full): \(responseString)")
                }

                // Handle response status codes
                try handleResponseStatus(httpResponse)

                // Decode response
                let decoder = JSONDecoder()
                decoder.keyDecodingStrategy = .convertFromSnakeCase
                decoder.dateDecodingStrategy = .iso8601

                // Try to decode the wrapped response format first (backend returns {success: true, data: {...}})
                do {
                    let wrappedResponse = try decoder.decode(APIResponseWrapper<T>.self, from: data)
                    if wrappedResponse.success {
                        return wrappedResponse.data
                    } else {
                        throw APIError.serverError(httpResponse.statusCode)
                    }
                } catch {
                    // If wrapped format fails, try direct decoding (for backwards compatibility)
                    print("⚠️ Wrapped decode failed: \(error)")
                    print("⚠️ Attempting direct decode...")
                    return try decoder.decode(T.self, from: data)
                }

            } catch APIError.unauthorized {
                // If we get 401 and haven't tried refreshing yet, attempt token refresh
                if !isRetryAfterRefresh {
                    print("🔄 Token expired, attempting refresh...")
                    do {
                        try await AuthenticationService.shared.refreshToken()
                        print("✅ Token refreshed successfully, retrying request...")
                        // Retry the request with the new token (only once)
                        return try await request(endpoint, method: method, body: body, headers: headers, isRetryAfterRefresh: true)
                    } catch {
                        print("❌ Token refresh failed: \(error)")
                        // If refresh fails, sign out the user
                        await AuthenticationService.shared.signOut()
                        throw APIError.unauthorized
                    }
                } else {
                    // Already tried refreshing, give up
                    throw APIError.unauthorized
                }

            } catch {
                lastError = error

                // Check if we should retry
                if !retryPolicy.shouldRetry(error: error, attempt: attempt) {
                    throw error
                }

                // Wait before retry with exponential backoff
                let delay = retryPolicy.delayForAttempt(attempt)
                try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            }
        }

        throw lastError ?? APIError.unknown
    }

    /// Upload data (used for photos/videos)
    func upload(
        _ endpoint: APIEndpoint,
        data: Data,
        mimeType: String,
        fileName: String,
        additionalFields: [String: String] = [:]
    ) async throws -> UploadResponse {
        let request = try await buildMultipartRequest(
            endpoint: endpoint,
            data: data,
            mimeType: mimeType,
            fileName: fileName,
            additionalFields: additionalFields
        )

        let (responseData, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        try handleResponseStatus(httpResponse)

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase

        return try decoder.decode(UploadResponse.self, from: responseData)
    }

    // MARK: - Request Building

    private func buildRequest(
        endpoint: APIEndpoint,
        method: HTTPMethod,
        body: Encodable?,
        headers: [String: String]
    ) async throws -> URLRequest {
        let url = baseURL.appendingPathComponent(endpoint.path)
        var urlComponents = URLComponents(url: url, resolvingAgainstBaseURL: false)

        print("🌐 Building request:")
        print("   Base URL: \(baseURL.absoluteString)")
        print("   Endpoint path: \(endpoint.path)")
        print("   Combined URL: \(url.absoluteString)")
        print("   Method: \(method.rawValue)")

        // Add query parameters for GET requests
        if method == .get, let parameters = endpoint.parameters {
            urlComponents?.queryItems = parameters.map {
                URLQueryItem(name: $0.key, value: "\($0.value)")
            }
        }

        guard let finalURL = urlComponents?.url else {
            print("❌ Failed to create final URL from components")
            throw APIError.invalidURL
        }

        print("   Final URL: \(finalURL.absoluteString)")

        var request = URLRequest(url: finalURL)
        request.httpMethod = method.rawValue

        // Add default headers
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("iOS", forHTTPHeaderField: "X-Platform")
        request.setValue(Bundle.main.appVersion, forHTTPHeaderField: "X-App-Version")

        // Add custom headers
        headers.forEach { request.setValue($0.value, forHTTPHeaderField: $0.key) }

        // Add authentication - use Cognito token from AuthenticationService
        // Note: This is called from within an actor, so we need to be careful about thread safety
        if let token = await getAccessTokenForRequest() {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            print("🔑 APIClient: Sending request to \(finalURL.absoluteString)")
            print("🔑 Token (first 30 chars): \(String(token.prefix(30)))...")
            print("🔑 Token length: \(token.count)")
        } else {
            print("⚠️ APIClient: No access token available for request to \(finalURL.absoluteString)")
        }

        // Add body for non-GET requests
        if method != .get, let body = body {
            let encoder = JSONEncoder()
            encoder.keyEncodingStrategy = .convertToSnakeCase
            encoder.dateEncodingStrategy = .iso8601
            request.httpBody = try encoder.encode(body)
        }

        return request
    }

    /// Get access token for API requests, handling actor thread safety
    private func getAccessTokenForRequest() async -> String? {
        // Since we're in an actor, we need to be careful about calling AuthenticationService
        // The AuthenticationService.getAccessToken() is synchronous, so we can call it directly
        // but we need to ensure we're not blocking the actor's executor
        return await Task.detached {
            return AuthenticationService.shared.getAccessToken()
        }.value
    }

    private func buildMultipartRequest(
        endpoint: APIEndpoint,
        data: Data,
        mimeType: String,
        fileName: String,
        additionalFields: [String: String]
    ) async throws -> URLRequest {
        let url = baseURL.appendingPathComponent(endpoint.path)
        var request = URLRequest(url: url)
        request.httpMethod = HTTPMethod.post.rawValue

        let boundary = "Boundary-\(UUID().uuidString)"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        // Add authentication - use Cognito token from AuthenticationService
        if let token = await getAccessTokenForRequest() {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        // Build multipart body
        var body = Data()

        // Add additional fields
        for (key, value) in additionalFields {
            body.append("--\(boundary)\r\n".data(using: .utf8)!)
            body.append("Content-Disposition: form-data; name=\"\(key)\"\r\n\r\n".data(using: .utf8)!)
            body.append("\(value)\r\n".data(using: .utf8)!)
        }

        // Add file data
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"\(fileName)\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: \(mimeType)\r\n\r\n".data(using: .utf8)!)
        body.append(data)
        body.append("\r\n".data(using: .utf8)!)
        body.append("--\(boundary)--\r\n".data(using: .utf8)!)

        request.httpBody = body

        return request
    }

    // MARK: - Response Handling

    private func handleResponseStatus(_ response: HTTPURLResponse) throws {
        switch response.statusCode {
        case 200...299:
            return
        case 401:
            throw APIError.unauthorized
        case 403:
            throw APIError.forbidden
        case 404:
            throw APIError.notFound
        case 429:
            throw APIError.rateLimited
        case 500...599:
            throw APIError.serverError(response.statusCode)
        default:
            throw APIError.httpError(response.statusCode)
        }
    }
}

// MARK: - Supporting Types

/// Wrapper for API responses that follow the {success: bool, data: T} format
struct APIResponseWrapper<T: Decodable>: Decodable {
    let success: Bool
    let data: T
}

enum HTTPMethod: String {
    case get = "GET"
    case post = "POST"
    case put = "PUT"
    case patch = "PATCH"
    case delete = "DELETE"
}

struct RetryPolicy {
    let maxRetries: Int
    let retryableStatusCodes: Set<Int> = [408, 429, 500, 502, 503, 504]

    func shouldRetry(error: Error, attempt: Int) -> Bool {
        guard attempt < maxRetries else { return false }

        if let apiError = error as? APIError {
            switch apiError {
            case .rateLimited, .serverError, .networkError:
                return true
            default:
                return false
            }
        }

        if let urlError = error as? URLError {
            switch urlError.code {
            case .timedOut, .networkConnectionLost, .notConnectedToInternet:
                return true
            default:
                return false
            }
        }

        return false
    }

    func delayForAttempt(_ attempt: Int) -> TimeInterval {
        // Exponential backoff: 1s, 2s, 4s, 8s...
        return pow(2.0, Double(attempt))
    }
}

// MARK: - Extensions

extension Bundle {
    var appVersion: String {
        infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    }
}
