//
//  WebSocketService.swift
//  CompanyCamProjectManagement
//
//  Service for managing WebSocket connections with AWS API Gateway
//

import Foundation

/// WebSocket connection states
enum WebSocketState: Equatable {
    case disconnected
    case connecting
    case connected
    case reconnecting(attempt: Int)
    case error(String)
}

/// WebSocket message types
enum WebSocketMessage {
    case text(String)
    case data(Data)
}

/// Actor-based WebSocket service for thread-safe connection management
actor WebSocketService {

    // MARK: - Properties

    private var webSocketTask: URLSessionWebSocketTask?
    private var session: URLSession?
    private var connectionState: WebSocketState = .disconnected
    private var reconnectAttempts = 0
    private let maxReconnectAttempts = 5
    private var messageHandlers: [String: (WebSocketMessage) -> Void] = [:]
    private var stateChangeHandler: ((WebSocketState) -> Void)?
    private var isManualDisconnect = false

    // Configuration
    private let baseURL: String
    private var accessToken: String?

    // MARK: - Initialization

    init(baseURL: String) {
        self.baseURL = baseURL
    }

    // MARK: - Connection Management

    /// Connect to WebSocket with authentication token
    func connect(token: String) async throws {
        // Prevent reconnection if already connected or connecting
        guard connectionState == .disconnected || connectionState.isError else {
            print("🔌 WebSocket already connected or connecting")
            return
        }

        isManualDisconnect = false
        accessToken = token

        await updateState(.connecting)

        do {
            try await establishConnection(token: token)
        } catch {
            await updateState(.error("Connection failed: \(error.localizedDescription)"))
            throw error
        }
    }

    /// Disconnect from WebSocket
    func disconnect() async {
        isManualDisconnect = true

        if let task = webSocketTask {
            task.cancel(with: .normalClosure, reason: nil)
        }

        webSocketTask = nil
        session = nil
        reconnectAttempts = 0

        await updateState(.disconnected)
        print("🔌 WebSocket disconnected")
    }

    /// Get current connection state
    func getState() -> WebSocketState {
        return connectionState
    }

    /// Check if connected
    func isConnected() -> Bool {
        return connectionState == .connected
    }

    // MARK: - Message Handling

    /// Send text message
    func sendText(_ text: String) async throws {
        guard let task = webSocketTask, connectionState == .connected else {
            throw WebSocketError.notConnected
        }

        let message = URLSessionWebSocketTask.Message.string(text)
        try await task.send(message)
        print("📤 Sent text message: \(String(text.prefix(100)))")
    }

    /// Send binary data
    func sendData(_ data: Data) async throws {
        guard let task = webSocketTask, connectionState == .connected else {
            throw WebSocketError.notConnected
        }

        let message = URLSessionWebSocketTask.Message.data(data)
        try await task.send(message)
        print("📤 Sent binary data: \(data.count) bytes")
    }

    /// Register a message handler
    func onMessage(id: String, handler: @escaping (WebSocketMessage) -> Void) {
        messageHandlers[id] = handler
    }

    /// Remove a message handler
    func removeMessageHandler(id: String) {
        messageHandlers.removeValue(forKey: id)
    }

    /// Register state change handler
    func onStateChange(handler: @escaping (WebSocketState) -> Void) {
        stateChangeHandler = handler
    }

    // MARK: - Private Methods

    private func establishConnection(token: String) async throws {
        // Construct WebSocket URL with token as query parameter
        var urlString = baseURL

        // Handle wss:// or https:// URLs
        if urlString.hasPrefix("https://") {
            urlString = urlString.replacingOccurrences(of: "https://", with: "wss://")
        } else if !urlString.hasPrefix("wss://") && !urlString.hasPrefix("ws://") {
            urlString = "wss://\(urlString)"
        }

        // Extract userId from JWT token and add as query parameter
        let userId = extractUserIdFromJWT(token) ?? "unknown"
        let separator = urlString.contains("?") ? "&" : "?"
        urlString = "\(urlString)\(separator)userId=\(userId)"

        guard let url = URL(string: urlString) else {
            throw WebSocketError.invalidURL
        }

        print("🔌 Connecting to WebSocket: \(urlString.replacingOccurrences(of: token, with: "***TOKEN***"))")

        // Create URLSession and WebSocketTask
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.waitsForConnectivity = true

        let newSession = URLSession(configuration: config)
        let task = newSession.webSocketTask(with: url)

        self.session = newSession
        self.webSocketTask = task

        // Start receiving messages
        task.resume()

        // Start listening for messages
        await startListening()

        // Update state to connected
        await updateState(.connected)
        reconnectAttempts = 0

        print("✅ WebSocket connected successfully")
    }

    private func startListening() async {
        guard let task = webSocketTask else { return }

        Task {
            do {
                while !Task.isCancelled && connectionState == .connected {
                    let message = try await task.receive()
                    await handleMessage(message)
                }
            } catch {
                print("❌ WebSocket receive error: \(error)")

                // Only reconnect if not manually disconnected
                if !isManualDisconnect {
                    await handleDisconnection(error: error)
                }
            }
        }
    }

    private func handleMessage(_ message: URLSessionWebSocketTask.Message) async {
        let wsMessage: WebSocketMessage

        switch message {
        case .string(let text):
            print("📥 Received text message: \(String(text.prefix(100)))")
            wsMessage = .text(text)
        case .data(let data):
            print("📥 Received binary data: \(data.count) bytes")
            wsMessage = .data(data)
        @unknown default:
            print("⚠️ Unknown message type")
            return
        }

        // Notify all handlers
        for handler in messageHandlers.values {
            handler(wsMessage)
        }
    }

    private func handleDisconnection(error: Error) async {
        print("🔌 WebSocket disconnected: \(error.localizedDescription)")

        webSocketTask = nil

        // Attempt reconnection with exponential backoff
        if reconnectAttempts < maxReconnectAttempts {
            reconnectAttempts += 1
            await updateState(.reconnecting(attempt: reconnectAttempts))

            let delay = min(pow(2.0, Double(reconnectAttempts)), 30.0)
            print("🔄 Reconnecting in \(delay) seconds (attempt \(reconnectAttempts)/\(maxReconnectAttempts))...")

            try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))

            if let token = accessToken {
                do {
                    try await establishConnection(token: token)
                } catch {
                    await handleDisconnection(error: error)
                }
            }
        } else {
            await updateState(.error("Max reconnection attempts reached"))
            print("❌ Max reconnection attempts reached")
        }
    }

    private func updateState(_ newState: WebSocketState) async {
        connectionState = newState

        // Notify state change handler on main actor
        if let handler = stateChangeHandler {
            await MainActor.run {
                handler(newState)
            }
        }
    }

    /// Extract userId (sub claim) from JWT token
    private func extractUserIdFromJWT(_ token: String) -> String? {
        let parts = token.components(separatedBy: ".")
        guard parts.count == 3 else { return nil }

        // Decode the payload (second part)
        var payload = parts[1]

        // Add padding if needed for base64 decoding
        let remainder = payload.count % 4
        if remainder > 0 {
            payload += String(repeating: "=", count: 4 - remainder)
        }

        // Base64 URL decoding (replace - with + and _ with /)
        payload = payload
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")

        guard let data = Data(base64Encoded: payload),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let sub = json["sub"] as? String else {
            return nil
        }

        return sub
    }
}

// MARK: - Supporting Types

enum WebSocketError: LocalizedError {
    case notConnected
    case invalidURL
    case connectionFailed(String)
    case sendFailed(String)

    var errorDescription: String? {
        switch self {
        case .notConnected:
            return "WebSocket is not connected"
        case .invalidURL:
            return "Invalid WebSocket URL"
        case .connectionFailed(let reason):
            return "Connection failed: \(reason)"
        case .sendFailed(let reason):
            return "Failed to send message: \(reason)"
        }
    }
}

// MARK: - State Helpers

extension WebSocketState {
    var isConnected: Bool {
        if case .connected = self {
            return true
        }
        return false
    }

    var isError: Bool {
        if case .error = self {
            return true
        }
        return false
    }

    var isConnecting: Bool {
        switch self {
        case .connecting, .reconnecting:
            return true
        default:
            return false
        }
    }
}
