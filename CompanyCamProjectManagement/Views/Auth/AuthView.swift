//
//  AuthView.swift
//  CompanyCamProjectManagement
//
//  Unified authentication view with smooth transitions
//

import SwiftUI

struct AuthView: View {
    @StateObject private var viewModel = AuthViewModel()

    @State private var isSignUp = false
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var showPassword = false
    @State private var showConfirmPassword = false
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
                    Spacer(minLength: 60)

                    // Logo and title
                    VStack(spacing: 15) {
                        Image(systemName: isSignUp ? "person.crop.circle.badge.plus" : "building.2.crop.circle.fill")
                            .font(.system(size: 80))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [.white, .white.opacity(0.8)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .shadow(color: .black.opacity(0.2), radius: 10)
                            .animation(.spring(response: 0.5, dampingFraction: 0.7), value: isSignUp)

                        Text(isSignUp ? "Create Account" : "CompanyCam")
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .animation(.easeInOut(duration: 0.3), value: isSignUp)

                        Text(isSignUp ? "Join CompanyCam today" : "Project Management")
                            .font(isSignUp ? .subheadline : .title3)
                            .foregroundColor(.white.opacity(0.9))
                            .animation(.easeInOut(duration: 0.3), value: isSignUp)
                    }
                    .padding(.bottom, 20)

                    // Auth form card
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
                                        TextField(isSignUp ? "Create password" : "Enter password", text: $password)
                                            .textContentType(isSignUp ? .newPassword : .password)
                                            .disabled(viewModel.isLoading)
                                    } else {
                                        SecureField(isSignUp ? "Create password" : "Enter password", text: $password)
                                            .textContentType(isSignUp ? .newPassword : .password)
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

                                // Password requirements (only for sign up)
                                if isSignUp && !password.isEmpty {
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
                                    .transition(.opacity.combined(with: .scale))
                                }
                            }

                            // Confirm password field (only for sign up)
                            if isSignUp {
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
                                .transition(.move(edge: .bottom).combined(with: .opacity))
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
                            .transition(.move(edge: .top).combined(with: .opacity))
                        }

                        // Action button
                        Button {
                            Task {
                                if isSignUp {
                                    let success = await viewModel.signUp(email: email, password: password)
                                    if success {
                                        // Show verification view after 0.5 seconds
                                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                                            showVerificationView = true
                                        }
                                    }
                                } else {
                                    await viewModel.signIn(email: email, password: password)
                                }
                            }
                        } label: {
                            HStack {
                                if viewModel.isLoading {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                } else {
                                    Text(isSignUp ? "Create Account" : "Sign In")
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
                        .disabled(!isFormValid || viewModel.isLoading)
                        .opacity((!isFormValid || viewModel.isLoading) ? 0.6 : 1.0)

                        // Toggle between sign in/sign up
                        Button {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                isSignUp.toggle()
                                // Clear confirm password when switching
                                confirmPassword = ""
                            }
                        } label: {
                            HStack {
                                Text(isSignUp ? "Already have an account?" : "Don't have an account?")
                                    .foregroundColor(.secondary)

                                Text(isSignUp ? "Sign In" : "Sign Up")
                                    .fontWeight(.semibold)
                                    .foregroundColor(.blue)
                            }
                            .font(.subheadline)
                        }

                        // Verification link (only show on sign in)
                        if !isSignUp && !email.isEmpty {
                            Button {
                                showVerificationView = true
                            } label: {
                                Text("Need to verify your email?")
                                    .font(.caption)
                                    .foregroundColor(.blue.opacity(0.8))
                            }
                            .transition(.opacity)
                        }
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
        .sheet(isPresented: $showVerificationView) {
            VerificationView(email: email, password: password.isEmpty ? nil : password)
        }
    }

    private var isFormValid: Bool {
        if isSignUp {
            return !email.isEmpty &&
                   passwordRequirements.allSatisfy({ $0.1 }) &&
                   passwordsMatch
        } else {
            return !email.isEmpty && !password.isEmpty
        }
    }
}

#Preview {
    AuthView()
}
