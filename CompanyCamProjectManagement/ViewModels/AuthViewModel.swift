//
//  AuthViewModel.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/12/25.
//

import Foundation
import SwiftUI

@MainActor
class AuthViewModel: ObservableObject {
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var isAuthenticated = false

    private let authService = AuthenticationService.shared

    init() {
        // Observe auth state changes
        isAuthenticated = authService.isAuthenticated
    }

    func signIn(email: String, password: String) async {
        isLoading = true
        errorMessage = nil

        do {
            try await authService.signIn(email: email, password: password)
            isAuthenticated = authService.isAuthenticated
        } catch let error as AuthError {
            errorMessage = error.errorDescription
        } catch {
            errorMessage = "An unexpected error occurred. Please try again."
        }

        isLoading = false
    }

    func signUp(email: String, password: String) async -> Bool {
        isLoading = true
        errorMessage = nil

        do {
            try await authService.signUp(email: email, password: password)
            isLoading = false
            return true
        } catch let error as AuthError {
            errorMessage = error.errorDescription
            isLoading = false
            return false
        } catch {
            errorMessage = "An unexpected error occurred. Please try again."
            isLoading = false
            return false
        }
    }

    func confirmSignUp(email: String, code: String) async -> Bool {
        isLoading = true
        errorMessage = nil

        do {
            try await authService.confirmSignUp(email: email, code: code)
            isLoading = false
            return true
        } catch let error as AuthError {
            errorMessage = error.errorDescription
            isLoading = false
            return false
        } catch {
            errorMessage = "An unexpected error occurred. Please try again."
            isLoading = false
            return false
        }
    }

    func resendConfirmationCode(email: String) async {
        isLoading = true
        errorMessage = nil

        do {
            try await authService.resendConfirmationCode(email: email)
            isLoading = false
            // Show success message
            errorMessage = nil
        } catch let error as AuthError {
            errorMessage = error.errorDescription
            isLoading = false
        } catch {
            errorMessage = "Failed to resend code. Please try again."
            isLoading = false
        }
    }

    func signOut() {
        authService.signOut()
        isAuthenticated = false
    }

    func refreshToken() async {
        do {
            try await authService.refreshToken()
            isAuthenticated = authService.isAuthenticated
        } catch {
            // Token refresh failed, sign out
            signOut()
        }
    }
}
