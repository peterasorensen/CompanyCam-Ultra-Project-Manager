//
//  VerificationView.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/12/25.
//

import SwiftUI

struct VerificationView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel = AuthViewModel()

    let email: String
    let password: String?

    @State private var verificationCode = ""
    @State private var showSuccessMessage = false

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
                        // Header
                        VStack(spacing: 10) {
                            Image(systemName: "envelope.badge.shield.half.filled")
                                .font(.system(size: 60))
                                .foregroundStyle(
                                    LinearGradient(
                                        colors: [.white, .white.opacity(0.8)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )

                            Text("Verify Email")
                                .font(.system(size: 32, weight: .bold, design: .rounded))
                                .foregroundColor(.white)

                            Text("We sent a code to")
                                .font(.subheadline)
                                .foregroundColor(.white.opacity(0.9))

                            Text(email)
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundColor(.white)
                        }
                        .padding(.top, 40)

                        // Verification form card
                        VStack(spacing: 20) {
                            VStack(spacing: 16) {
                                // Verification code field
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Verification Code")
                                        .font(.subheadline)
                                        .fontWeight(.semibold)
                                        .foregroundColor(.secondary)

                                    HStack {
                                        Image(systemName: "number.circle.fill")
                                            .foregroundColor(.gray)
                                            .frame(width: 20)

                                        TextField("Enter 6-digit code", text: $verificationCode)
                                            .keyboardType(.numberPad)
                                            .textContentType(.oneTimeCode)
                                            .disabled(viewModel.isLoading)
                                            .onChange(of: verificationCode) { oldValue, newValue in
                                                // Limit to 6 digits
                                                if newValue.count > 6 {
                                                    verificationCode = String(newValue.prefix(6))
                                                }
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

                            // Success message
                            if showSuccessMessage {
                                VStack(spacing: 10) {
                                    HStack {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundColor(.green)
                                        Text("Email verified successfully!")
                                            .font(.subheadline)
                                            .foregroundColor(.green)
                                    }

                                    if password != nil {
                                        HStack(spacing: 8) {
                                            ProgressView()
                                                .scaleEffect(0.8)
                                            Text("Signing you in...")
                                                .font(.caption)
                                                .foregroundColor(.secondary)
                                        }
                                    } else {
                                        Text("You can now sign in with your account.")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                            .multilineTextAlignment(.center)
                                    }
                                }
                                .padding()
                                .frame(maxWidth: .infinity)
                                .background(Color.green.opacity(0.1))
                                .cornerRadius(10)
                            }

                            // Verify button
                            Button {
                                Task {
                                    let success = await viewModel.confirmSignUp(email: email, code: verificationCode)
                                    if success {
                                        showSuccessMessage = true

                                        // If we have the password, auto sign in
                                        if let password = password {
                                            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                                                Task {
                                                    await viewModel.signIn(email: email, password: password)
                                                    // Dismiss after sign in
                                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                                                        dismiss()
                                                    }
                                                }
                                            }
                                        } else {
                                            // No password, just dismiss
                                            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                                                dismiss()
                                            }
                                        }
                                    }
                                }
                            } label: {
                                HStack {
                                    if viewModel.isLoading {
                                        ProgressView()
                                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                    } else {
                                        Text("Verify Email")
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
                            .disabled(verificationCode.count != 6 || viewModel.isLoading || showSuccessMessage)
                            .opacity((verificationCode.count != 6 || viewModel.isLoading || showSuccessMessage) ? 0.6 : 1.0)

                            // Resend code button
                            Button {
                                Task {
                                    await viewModel.resendConfirmationCode(email: email)
                                }
                            } label: {
                                Text("Resend Code")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.blue)
                            }
                            .disabled(viewModel.isLoading)

                            // Back to sign in
                            Button("Back to Sign In") {
                                dismiss()
                            }
                            .font(.subheadline)
                            .foregroundColor(.secondary)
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
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title3)
                            .foregroundColor(.white.opacity(0.8))
                    }
                }
            }
        }
    }
}

#Preview {
    VerificationView(email: "test@example.com", password: nil)
}
