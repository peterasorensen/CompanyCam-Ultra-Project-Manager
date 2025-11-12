//
//  SignUpView.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/12/25.
//

import SwiftUI

struct SignUpView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel = AuthViewModel()

    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var showPassword = false
    @State private var showConfirmPassword = false
    @State private var showSuccessMessage = false
    @State private var showVerificationView = false

    var passwordsMatch: Bool {
        password == confirmPassword && !confirmPassword.isEmpty
    }

    var passwordRequirements: [(String, Bool)] {
        [
            ("At least 8 characters", password.count >= 8),
            ("Contains uppercase letter", password.rangeOfCharacter(from: .uppercaseLetters) != nil),
            ("Contains lowercase letter", password.rangeOfCharacter(from: .lowercaseLetters) != nil),
            ("Contains number", password.rangeOfCharacter(from: .decimalDigits) != nil)
        ]
    }

    var body: some View {
        ZStack {
                // Background gradient
                LinearGradient(
                    gradient: Gradient(colors: [
                        Color.blue.opacity(0.6),
                        Color.purple.opacity(0.4)
                    ]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 30) {
                        // Header
                        VStack(spacing: 10) {
                            Image(systemName: "person.crop.circle.badge.plus")
                                .font(.system(size: 60))
                                .foregroundStyle(
                                    LinearGradient(
                                        colors: [.white, .white.opacity(0.8)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )

                            Text("Create Account")
                                .font(.system(size: 32, weight: .bold, design: .rounded))
                                .foregroundColor(.white)

                            Text("Join CompanyCam today")
                                .font(.subheadline)
                                .foregroundColor(.white.opacity(0.9))
                        }
                        .padding(.top, 40)

                        // Sign up form card
                        VStack(spacing: 20) {
                            VStack(spacing: 16) {
                                // Email field
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Email")
                                        .font(.subheadline)
                                        .fontWeight(.semibold)
                                        .foregroundColor(.secondary)

                                    HStack {
                                        Image(systemName: "envelope.fill")
                                            .foregroundColor(.gray)
                                            .frame(width: 20)

                                        TextField("your@email.com", text: $email)
                                            .textContentType(.emailAddress)
                                            .autocapitalization(.none)
                                            .keyboardType(.emailAddress)
                                            .disabled(viewModel.isLoading)
                                    }
                                    .padding()
                                    .background(Color(.systemGray6))
                                    .cornerRadius(12)
                                }

                                // Password field
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Password")
                                        .font(.subheadline)
                                        .fontWeight(.semibold)
                                        .foregroundColor(.secondary)

                                    HStack {
                                        Image(systemName: "lock.fill")
                                            .foregroundColor(.gray)
                                            .frame(width: 20)

                                        if showPassword {
                                            TextField("Create password", text: $password)
                                                .textContentType(.newPassword)
                                                .disabled(viewModel.isLoading)
                                        } else {
                                            SecureField("Create password", text: $password)
                                                .textContentType(.newPassword)
                                                .disabled(viewModel.isLoading)
                                        }

                                        Button(action: { showPassword.toggle() }) {
                                            Image(systemName: showPassword ? "eye.slash.fill" : "eye.fill")
                                                .foregroundColor(.gray)
                                        }
                                    }
                                    .padding()
                                    .background(Color(.systemGray6))
                                    .cornerRadius(12)

                                    // Password requirements
                                    if !password.isEmpty {
                                        VStack(alignment: .leading, spacing: 6) {
                                            ForEach(passwordRequirements, id: \.0) { requirement in
                                                HStack(spacing: 8) {
                                                    Image(systemName: requirement.1 ? "checkmark.circle.fill" : "circle")
                                                        .foregroundColor(requirement.1 ? .green : .gray)
                                                        .font(.caption)

                                                    Text(requirement.0)
                                                        .font(.caption)
                                                        .foregroundColor(requirement.1 ? .primary : .secondary)
                                                }
                                            }
                                        }
                                        .padding(.top, 4)
                                    }
                                }

                                // Confirm password field
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Confirm Password")
                                        .font(.subheadline)
                                        .fontWeight(.semibold)
                                        .foregroundColor(.secondary)

                                    HStack {
                                        Image(systemName: "lock.fill")
                                            .foregroundColor(.gray)
                                            .frame(width: 20)

                                        if showConfirmPassword {
                                            TextField("Confirm password", text: $confirmPassword)
                                                .textContentType(.newPassword)
                                                .disabled(viewModel.isLoading)
                                        } else {
                                            SecureField("Confirm password", text: $confirmPassword)
                                                .textContentType(.newPassword)
                                                .disabled(viewModel.isLoading)
                                        }

                                        Button(action: { showConfirmPassword.toggle() }) {
                                            Image(systemName: showConfirmPassword ? "eye.slash.fill" : "eye.fill")
                                                .foregroundColor(.gray)
                                        }
                                    }
                                    .padding()
                                    .background(Color(.systemGray6))
                                    .cornerRadius(12)

                                    if !confirmPassword.isEmpty && !passwordsMatch {
                                        HStack(spacing: 8) {
                                            Image(systemName: "xmark.circle.fill")
                                                .foregroundColor(.red)
                                                .font(.caption)

                                            Text("Passwords don't match")
                                                .font(.caption)
                                                .foregroundColor(.red)
                                        }
                                        .padding(.top, 4)
                                    } else if passwordsMatch {
                                        HStack(spacing: 8) {
                                            Image(systemName: "checkmark.circle.fill")
                                                .foregroundColor(.green)
                                                .font(.caption)

                                            Text("Passwords match")
                                                .font(.caption)
                                                .foregroundColor(.green)
                                        }
                                        .padding(.top, 4)
                                    }
                                }
                            }

                            // Error message
                            if let error = viewModel.errorMessage {
                                HStack {
                                    Image(systemName: "exclamationmark.triangle.fill")
                                        .foregroundColor(.red)
                                    Text(error)
                                        .font(.caption)
                                        .foregroundColor(.red)
                                }
                                .padding()
                                .frame(maxWidth: .infinity)
                                .background(Color.red.opacity(0.1))
                                .cornerRadius(10)
                            }

                            // Success message
                            if showSuccessMessage {
                                VStack(spacing: 10) {
                                    HStack {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundColor(.green)
                                        Text("Account created successfully!")
                                            .font(.subheadline)
                                            .foregroundColor(.green)
                                    }

                                    Text("Please check your email to verify your account before signing in.")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                        .multilineTextAlignment(.center)
                                }
                                .padding()
                                .frame(maxWidth: .infinity)
                                .background(Color.green.opacity(0.1))
                                .cornerRadius(10)
                            }

                            // Sign up button
                            Button {
                                Task {
                                    let success = await viewModel.signUp(email: email, password: password)
                                    if success {
                                        showSuccessMessage = true
                                        // Show verification view after 1.5 seconds
                                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                                            showVerificationView = true
                                        }
                                    }
                                }
                            } label: {
                                HStack {
                                    if viewModel.isLoading {
                                        ProgressView()
                                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                    } else {
                                        Text("Create Account")
                                            .fontWeight(.semibold)
                                    }
                                }
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(
                                    LinearGradient(
                                        colors: [Color.blue, Color.blue.opacity(0.8)],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .foregroundColor(.white)
                                .cornerRadius(12)
                            }
                            .disabled(!isFormValid || viewModel.isLoading || showSuccessMessage)
                            .opacity((!isFormValid || viewModel.isLoading || showSuccessMessage) ? 0.6 : 1.0)
                        }
                        .padding(30)
                        .background(
                            RoundedRectangle(cornerRadius: 25)
                                .fill(.ultraThinMaterial)
                                .shadow(color: .black.opacity(0.1), radius: 20, x: 0, y: 10)
                        )
                        .padding(.horizontal)

                        Spacer()
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showVerificationView) {
                VerificationView(email: email, password: password)
            }
    }

    private var isFormValid: Bool {
        !email.isEmpty &&
        passwordRequirements.allSatisfy({ $0.1 }) &&
        passwordsMatch
    }
}

#Preview {
    SignUpView()
}
