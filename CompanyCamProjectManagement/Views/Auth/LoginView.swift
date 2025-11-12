//
//  LoginView.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/12/25.
//

import SwiftUI

struct LoginView: View {
    @StateObject private var viewModel = AuthViewModel()
    @State private var email = ""
    @State private var password = ""
    @State private var showPassword = false

    var body: some View {
        NavigationStack {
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
                            Image(systemName: "building.2.crop.circle.fill")
                                .font(.system(size: 80))
                                .foregroundStyle(
                                    LinearGradient(
                                        colors: [.white, .white.opacity(0.8)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                .shadow(color: .black.opacity(0.2), radius: 10)

                            Text("CompanyCam")
                                .font(.system(size: 36, weight: .bold, design: .rounded))
                                .foregroundColor(.white)

                            Text("Project Management")
                                .font(.title3)
                                .foregroundColor(.white.opacity(0.9))
                        }
                        .padding(.bottom, 20)

                        // Login form card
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
                                            TextField("Enter password", text: $password)
                                                .textContentType(.password)
                                                .disabled(viewModel.isLoading)
                                        } else {
                                            SecureField("Enter password", text: $password)
                                                .textContentType(.password)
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

                            // Sign in button
                            Button {
                                Task {
                                    await viewModel.signIn(email: email, password: password)
                                }
                            } label: {
                                HStack {
                                    if viewModel.isLoading {
                                        ProgressView()
                                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                    } else {
                                        Text("Sign In")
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
                            .disabled(email.isEmpty || password.isEmpty || viewModel.isLoading)
                            .opacity((email.isEmpty || password.isEmpty || viewModel.isLoading) ? 0.6 : 1.0)

                            // Sign up link
                            NavigationLink {
                                SignUpView()
                            } label: {
                                HStack {
                                    Text("Don't have an account?")
                                        .foregroundColor(.secondary)

                                    Text("Sign Up")
                                        .fontWeight(.semibold)
                                        .foregroundColor(.blue)
                                }
                                .font(.subheadline)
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
            .navigationBarHidden(true)
        }
    }
}

#Preview {
    LoginView()
}
