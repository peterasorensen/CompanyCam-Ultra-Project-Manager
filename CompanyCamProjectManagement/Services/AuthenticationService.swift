//
//  AuthenticationService.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/12/25.
//

import Foundation
import CryptoKit

enum AuthError: LocalizedError {
    case invalidCredentials
    case userNotConfirmed
    case networkError(Error)
    case invalidResponse
    case missingTokens
    case expiredToken
    case invalidEmail
    case weakPassword
    case userExists
    case verificationRequired
    case invalidVerificationCode
    case unknown(String)

    var errorDescription: String? {
        switch self {
        case .invalidCredentials:
            return "Invalid email or password"
        case .userNotConfirmed:
            return "Please verify your email address"
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        case .invalidResponse:
            return "Invalid response from server"
        case .missingTokens:
            return "Failed to retrieve authentication tokens"
        case .expiredToken:
            return "Your session has expired. Please sign in again"
        case .invalidEmail:
            return "Please enter a valid email address"
        case .weakPassword:
            return "Password must be at least 8 characters with uppercase, lowercase, and numbers"
        case .userExists:
            return "An account with this email already exists"
        case .verificationRequired:
            return "Please verify your email address"
        case .invalidVerificationCode:
            return "Invalid verification code"
        case .unknown(let message):
            return message
        }
    }
}

struct AuthTokens: Codable {
    let accessToken: String
    let refreshToken: String
    let idToken: String
    let expiresIn: Int

    enum CodingKeys: String, CodingKey {
        case accessToken = "AccessToken"
        case refreshToken = "RefreshToken"
        case idToken = "IdToken"
        case expiresIn = "ExpiresIn"
    }
}

struct UserProfile: Codable {
    let email: String
    let userId: String
    let emailVerified: Bool
}

class AuthenticationService: ObservableObject {
    static let shared = AuthenticationService()

    @Published var isAuthenticated = false
    @Published var currentUser: UserProfile?

    private let baseURL = AppConfiguration.backendBaseURL
    private let userPoolId = AppConfiguration.cognitoUserPoolId
    private let clientId = AppConfiguration.cognitoClientId
    private let region = AppConfiguration.cognitoRegion

    private let keychainService = "com.companycam.auth"
    private let accessTokenKey = "accessToken"
    private let refreshTokenKey = "refreshToken"
    private let idTokenKey = "idToken"

    private init() {
        checkAuthenticationStatus()
    }

    // MARK: - Authentication Status

    func checkAuthenticationStatus() {
        if let accessToken = getTokenFromKeychain(key: accessTokenKey),
           !accessToken.isEmpty {
            Task { @MainActor in
                self.isAuthenticated = true
                await self.loadUserProfile()
            }
        } else {
            Task { @MainActor in
                self.isAuthenticated = false
                self.currentUser = nil
            }
        }
    }

    // MARK: - Sign Up

    func signUp(email: String, password: String) async throws {
        guard isValidEmail(email) else {
            throw AuthError.invalidEmail
        }

        guard isValidPassword(password) else {
            throw AuthError.weakPassword
        }

        // Call Cognito SignUp API directly
        let cognitoEndpoint = "https://cognito-idp.\(region).amazonaws.com/"
        let url = URL(string: cognitoEndpoint)!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-amz-json-1.1", forHTTPHeaderField: "Content-Type")
        request.setValue("AWSCognitoIdentityProviderService.SignUp", forHTTPHeaderField: "X-Amz-Target")

        let body: [String: Any] = [
            "ClientId": clientId,
            "Username": email,
            "Password": password,
            "UserAttributes": [
                ["Name": "email", "Value": email]
            ]
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        do {
            let (data, response) = try await URLSession.shared.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                throw AuthError.invalidResponse
            }

            if httpResponse.statusCode == 200 {
                // User created successfully, verification email sent
                return
            } else {
                // Parse Cognito error response
                if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let type = json["__type"] as? String {
                    if type.contains("UsernameExistsException") {
                        // User exists but might not be verified - resend confirmation code
                        try? await resendConfirmationCode(email: email)
                        // Don't throw error, just return success so they can verify
                        return
                    } else if type.contains("InvalidPasswordException") {
                        throw AuthError.weakPassword
                    } else if type.contains("InvalidParameterException") {
                        throw AuthError.invalidEmail
                    }
                    let message = json["message"] as? String ?? "Sign up failed"
                    throw AuthError.unknown(message)
                }
                throw AuthError.invalidResponse
            }
        } catch let error as AuthError {
            throw error
        } catch {
            throw AuthError.networkError(error)
        }
    }

    // MARK: - Sign In

    func signIn(email: String, password: String) async throws {
        // Use Cognito InitiateAuth
        let cognitoEndpoint = "https://cognito-idp.\(region).amazonaws.com/"
        let url = URL(string: cognitoEndpoint)!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-amz-json-1.1", forHTTPHeaderField: "Content-Type")
        request.setValue("AWSCognitoIdentityProviderService.InitiateAuth", forHTTPHeaderField: "X-Amz-Target")

        let body: [String: Any] = [
            "ClientId": clientId,
            "AuthFlow": "USER_PASSWORD_AUTH",
            "AuthParameters": [
                "USERNAME": email,
                "PASSWORD": password
            ]
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        do {
            let (data, response) = try await URLSession.shared.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                throw AuthError.invalidResponse
            }

            if httpResponse.statusCode == 200 {
                if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let authResult = json["AuthenticationResult"] as? [String: Any],
                   let accessToken = authResult["AccessToken"] as? String,
                   let idToken = authResult["IdToken"] as? String,
                   let refreshToken = authResult["RefreshToken"] as? String {

                    // Store Cognito tokens in keychain
                    saveTokenToKeychain(token: accessToken, key: accessTokenKey)
                    saveTokenToKeychain(token: refreshToken, key: refreshTokenKey)
                    saveTokenToKeychain(token: idToken, key: idTokenKey)

                    await MainActor.run {
                        self.isAuthenticated = true
                    }

                    await loadUserProfile()
                } else {
                    throw AuthError.missingTokens
                }
            } else {
                // Parse Cognito error response
                if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let type = json["__type"] as? String {
                    if type.contains("NotAuthorizedException") || type.contains("UserNotFoundException") {
                        throw AuthError.invalidCredentials
                    } else if type.contains("UserNotConfirmedException") {
                        throw AuthError.userNotConfirmed
                    }
                    let message = json["message"] as? String ?? "Authentication failed"
                    throw AuthError.unknown(message)
                }
                throw AuthError.invalidResponse
            }
        } catch let error as AuthError {
            throw error
        } catch {
            throw AuthError.networkError(error)
        }
    }

    // MARK: - Confirm Sign Up

    func confirmSignUp(email: String, code: String) async throws {
        let cognitoEndpoint = "https://cognito-idp.\(region).amazonaws.com/"
        let url = URL(string: cognitoEndpoint)!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-amz-json-1.1", forHTTPHeaderField: "Content-Type")
        request.setValue("AWSCognitoIdentityProviderService.ConfirmSignUp", forHTTPHeaderField: "X-Amz-Target")

        let body: [String: Any] = [
            "ClientId": clientId,
            "Username": email,
            "ConfirmationCode": code
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        do {
            let (data, response) = try await URLSession.shared.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                throw AuthError.invalidResponse
            }

            if httpResponse.statusCode == 200 {
                // Email verified successfully
                return
            } else {
                // Parse Cognito error response
                if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let type = json["__type"] as? String {
                    if type.contains("CodeMismatchException") {
                        throw AuthError.invalidVerificationCode
                    } else if type.contains("ExpiredCodeException") {
                        throw AuthError.unknown("Verification code expired. Please request a new one.")
                    }
                    let message = json["message"] as? String ?? "Verification failed"
                    throw AuthError.unknown(message)
                }
                throw AuthError.invalidResponse
            }
        } catch let error as AuthError {
            throw error
        } catch {
            throw AuthError.networkError(error)
        }
    }

    // MARK: - Resend Confirmation Code

    func resendConfirmationCode(email: String) async throws {
        let cognitoEndpoint = "https://cognito-idp.\(region).amazonaws.com/"
        let url = URL(string: cognitoEndpoint)!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-amz-json-1.1", forHTTPHeaderField: "Content-Type")
        request.setValue("AWSCognitoIdentityProviderService.ResendConfirmationCode", forHTTPHeaderField: "X-Amz-Target")

        let body: [String: Any] = [
            "ClientId": clientId,
            "Username": email
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        do {
            let (data, response) = try await URLSession.shared.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                throw AuthError.invalidResponse
            }

            if httpResponse.statusCode == 200 {
                // Code resent successfully
                return
            } else {
                // Parse Cognito error response
                if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let message = json["message"] as? String {
                    throw AuthError.unknown(message)
                }
                throw AuthError.invalidResponse
            }
        } catch let error as AuthError {
            throw error
        } catch {
            throw AuthError.networkError(error)
        }
    }

    // MARK: - Sign Out

    func signOut() {
        deleteTokenFromKeychain(key: accessTokenKey)
        deleteTokenFromKeychain(key: refreshTokenKey)
        deleteTokenFromKeychain(key: idTokenKey)

        Task { @MainActor in
            self.isAuthenticated = false
            self.currentUser = nil
        }
    }

    // MARK: - Token Refresh

    func refreshToken() async throws {
        guard let refreshToken = getTokenFromKeychain(key: refreshTokenKey) else {
            throw AuthError.missingTokens
        }

        // Use Cognito InitiateAuth with REFRESH_TOKEN_AUTH
        let cognitoEndpoint = "https://cognito-idp.\(region).amazonaws.com/"
        let url = URL(string: cognitoEndpoint)!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-amz-json-1.1", forHTTPHeaderField: "Content-Type")
        request.setValue("AWSCognitoIdentityProviderService.InitiateAuth", forHTTPHeaderField: "X-Amz-Target")

        let body: [String: Any] = [
            "ClientId": clientId,
            "AuthFlow": "REFRESH_TOKEN_AUTH",
            "AuthParameters": [
                "REFRESH_TOKEN": refreshToken
            ]
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        do {
            let (data, response) = try await URLSession.shared.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                throw AuthError.invalidResponse
            }

            if httpResponse.statusCode == 200 {
                if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let authResult = json["AuthenticationResult"] as? [String: Any],
                   let accessToken = authResult["AccessToken"] as? String,
                   let idToken = authResult["IdToken"] as? String {

                    saveTokenToKeychain(token: accessToken, key: accessTokenKey)
                    saveTokenToKeychain(token: idToken, key: idTokenKey)
                    // Keep existing refresh token

                    await MainActor.run {
                        self.isAuthenticated = true
                    }

                    await loadUserProfile()
                } else {
                    throw AuthError.missingTokens
                }
            } else {
                // Parse Cognito error response
                if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let type = json["__type"] as? String {
                    if type.contains("NotAuthorizedException") {
                        throw AuthError.expiredToken
                    }
                    let message = json["message"] as? String ?? "Token refresh failed"
                    throw AuthError.unknown(message)
                }
                throw AuthError.expiredToken
            }
        } catch let error as AuthError {
            throw error
        } catch {
            throw AuthError.networkError(error)
        }
    }

    // MARK: - User Profile

    func loadUserProfile() async {
        guard let idToken = getTokenFromKeychain(key: idTokenKey) else {
            return
        }

        // Decode the JWT to get user info
        if let userInfo = decodeJWT(token: idToken) {
            let profile = UserProfile(
                email: userInfo["email"] as? String ?? "",
                userId: userInfo["sub"] as? String ?? "",
                emailVerified: userInfo["email_verified"] as? Bool ?? false
            )

            await MainActor.run {
                self.currentUser = profile
            }
        }
    }

    // MARK: - Get Access Token

    func getAccessToken() -> String? {
        // Use ID token for API Gateway since it has the required 'aud' claim
        return getTokenFromKeychain(key: idTokenKey)
    }

    // MARK: - Keychain Operations

    private func saveTokenToKeychain(token: String, key: String) {
        let data = token.data(using: .utf8)!

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: key,
            kSecValueData as String: data
        ]

        SecItemDelete(query as CFDictionary)
        SecItemAdd(query as CFDictionary, nil)
    }

    private func getTokenFromKeychain(key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        if status == errSecSuccess,
           let data = result as? Data,
           let token = String(data: data, encoding: .utf8) {
            return token
        }

        return nil
    }

    private func deleteTokenFromKeychain(key: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: key
        ]

        SecItemDelete(query as CFDictionary)
    }

    // MARK: - Validation

    private func isValidEmail(_ email: String) -> Bool {
        let emailRegex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPredicate = NSPredicate(format: "SELF MATCHES %@", emailRegex)
        return emailPredicate.evaluate(with: email)
    }

    private func isValidPassword(_ password: String) -> Bool {
        // Password must be at least 8 characters with uppercase, lowercase, and numbers
        return password.count >= 8 &&
               password.rangeOfCharacter(from: .uppercaseLetters) != nil &&
               password.rangeOfCharacter(from: .lowercaseLetters) != nil &&
               password.rangeOfCharacter(from: .decimalDigits) != nil
    }

    // MARK: - JWT Decoding

    private func decodeJWT(token: String) -> [String: Any]? {
        let segments = token.components(separatedBy: ".")
        guard segments.count > 1 else { return nil }

        let base64String = segments[1]
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")

        let padded = base64String.padding(toLength: ((base64String.count + 3) / 4) * 4,
                                          withPad: "=",
                                          startingAt: 0)

        guard let data = Data(base64Encoded: padded),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }

        return json
    }
}
