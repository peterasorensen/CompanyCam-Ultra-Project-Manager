//
//  AuthManager.swift
//  CompanyCamProjectManagement
//
//  Authentication and authorization manager with JWT support
//

import Foundation
import Security

/// Manages authentication tokens and user sessions
actor AuthManager {

    // MARK: - Properties

    static let shared = AuthManager()

    private var accessToken: String?
    private var refreshToken: String?
    private var tokenExpirationDate: Date?

    private let keychainService = "com.companycam.auth"
    private let accessTokenKey = "accessToken"
    private let refreshTokenKey = "refreshToken"
    private let expirationDateKey = "token_expiration"

    // MARK: - Initialization

    private init() {
        Task {
            await loadTokensFromKeychain()
        }
    }

    // MARK: - Public Methods

    /// Get current access token, refreshing if needed
    func getAccessToken() async -> String? {
        // Check if token exists
        guard let token = accessToken else {
            return nil
        }

        // Check if token is expired or about to expire (within 5 minutes)
        if let expirationDate = tokenExpirationDate,
           Date().addingTimeInterval(300) >= expirationDate {
            // Token is expired or about to expire, try to refresh
            do {
                try await refreshAccessToken()
                return accessToken
            } catch {
                print("Failed to refresh token: \(error)")
                return nil
            }
        }

        return token
    }

    /// Save authentication tokens
    func saveTokens(accessToken: String, refreshToken: String, expiresIn: TimeInterval) async throws {
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        self.tokenExpirationDate = Date().addingTimeInterval(expiresIn)

        // Save to keychain
        try await saveToKeychain(accessToken, forKey: accessTokenKey)
        try await saveToKeychain(refreshToken, forKey: refreshTokenKey)

        // Save expiration date to UserDefaults (not sensitive)
        UserDefaults.standard.set(tokenExpirationDate, forKey: expirationDateKey)
    }

    /// Clear all authentication data
    func clearTokens() async {
        accessToken = nil
        refreshToken = nil
        tokenExpirationDate = nil

        // Clear from keychain
        await deleteFromKeychain(key: accessTokenKey)
        await deleteFromKeychain(key: refreshTokenKey)

        UserDefaults.standard.removeObject(forKey: expirationDateKey)
    }

    /// Check if user is authenticated
    func isAuthenticated() -> Bool {
        return accessToken != nil && tokenExpirationDate ?? Date() > Date()
    }

    /// Decode JWT token to extract claims
    func decodeJWT(_ token: String) -> [String: Any]? {
        let segments = token.components(separatedBy: ".")
        guard segments.count == 3 else { return nil }

        let base64String = segments[1]
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")

        let padded = base64String.padding(
            toLength: ((base64String.count + 3) / 4) * 4,
            withPad: "=",
            startingAt: 0
        )

        guard let data = Data(base64Encoded: padded),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }

        return json
    }

    // MARK: - Private Methods

    private func refreshAccessToken() async throws {
        guard let refreshToken = refreshToken else {
            throw APIError.tokenRefreshFailed
        }

        let request = RefreshTokenRequest(refreshToken: refreshToken)

        // Make refresh token request (this avoids circular dependency)
        let url = URL(string: "https://p9j1rtwfbe.execute-api.us-east-1.amazonaws.com/prod/auth/refresh")!
        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        urlRequest.httpBody = try encoder.encode(request)

        let (data, response) = try await URLSession.shared.data(for: urlRequest)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw APIError.tokenRefreshFailed
        }

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase

        let tokenResponse = try decoder.decode(TokenResponse.self, from: data)

        try await saveTokens(
            accessToken: tokenResponse.accessToken,
            refreshToken: tokenResponse.refreshToken,
            expiresIn: tokenResponse.expiresIn
        )
    }

    // MARK: - Keychain Operations

    private func loadTokensFromKeychain() async {
        accessToken = await loadFromKeychain(key: accessTokenKey)
        refreshToken = await loadFromKeychain(key: refreshTokenKey)
        tokenExpirationDate = UserDefaults.standard.object(forKey: expirationDateKey) as? Date
    }

    private func saveToKeychain(_ value: String, forKey key: String) async throws {
        guard let data = value.data(using: .utf8) else {
            throw APIError.encodingError(NSError(domain: "KeychainError", code: -1))
        }

        // Delete any existing item
        await deleteFromKeychain(key: key)

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: key,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock
        ]

        let status = SecItemAdd(query as CFDictionary, nil)

        guard status == errSecSuccess else {
            throw APIError.encodingError(NSError(domain: "KeychainError", code: Int(status)))
        }
    }

    private func loadFromKeychain(key: String) async -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        guard status == errSecSuccess,
              let data = result as? Data,
              let value = String(data: data, encoding: .utf8) else {
            return nil
        }

        return value
    }

    private func deleteFromKeychain(key: String) async {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: key
        ]

        SecItemDelete(query as CFDictionary)
    }
}

// MARK: - Supporting Types

struct RefreshTokenRequest: Codable {
    let refreshToken: String
}

struct TokenResponse: Codable {
    let accessToken: String
    let refreshToken: String
    let expiresIn: TimeInterval
    let tokenType: String
}
