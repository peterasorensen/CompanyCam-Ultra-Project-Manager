//
//  RealtimeVoiceService.swift
//  CompanyCamProjectManagement
//
//  Service for real-time voice transcription using OpenAI Realtime API via WebSocket
//

import Foundation
import AVFoundation

/// Transcription delta update from OpenAI Realtime API
struct TranscriptionDelta: Codable {
    let type: String
    let delta: String?
    let formFields: VoiceProjectFormResult?
}

/// Real-time voice service for streaming audio and receiving live transcription
actor RealtimeVoiceService {

    // MARK: - Properties

    static let shared = RealtimeVoiceService()

    private var webSocketService: WebSocketService?
    private var isSessionActive = false
    private var accumulatedTranscript = ""

    // Callbacks
    private var onTranscriptionUpdate: ((String) -> Void)?
    private var onFormFieldUpdate: ((VoiceProjectFormResult) -> Void)?
    private var onError: ((Error) -> Void)?
    private var onConnectionStateChange: ((WebSocketState) -> Void)?

    // Configuration
    private let webSocketURL: String
    private let audioFormat = "pcm16" // OpenAI Realtime API supports PCM16

    // MARK: - Initialization

    private init() {
        // WebSocket URL - use AWS API Gateway WebSocket endpoint
        // This connects to YOUR backend, which then forwards to OpenAI Realtime API
        self.webSocketURL = "ws://dev-Co-Relay-iWqEnq91u1Gu-2052920284.us-east-1.elb.amazonaws.com"
    }

    // MARK: - Session Management

    /// Start a new real-time voice session
    func startSession(token: String) async throws {
        guard !isSessionActive else {
            print("⚠️ Real-time session already active")
            return
        }

        print("🎙️ Starting real-time voice session...")

        // Create WebSocket service
        let wsService = WebSocketService(baseURL: webSocketURL)
        self.webSocketService = wsService

        // Set up message handler
        await wsService.onMessage(id: "realtime-voice") { [weak self] message in
            Task {
                await self?.handleWebSocketMessage(message)
            }
        }

        // Set up state change handler
        await wsService.onStateChange { [weak self] state in
            Task {
                await self?.handleStateChange(state)
            }
        }

        // Connect to WebSocket
        try await wsService.connect(token: token)

        isSessionActive = true

        // Send session initialization
        try await initializeSession()

        print("✅ Real-time voice session started")
    }

    /// Stop the real-time voice session
    func stopSession() async {
        guard isSessionActive else { return }

        print("🎙️ Stopping real-time voice session...")

        // Send session end message
        if let wsService = webSocketService {
            do {
                try await wsService.sendText("{\"type\": \"session.end\"}")
            } catch {
                print("⚠️ Error sending session end: \(error)")
            }

            await wsService.disconnect()
        }

        webSocketService = nil
        isSessionActive = false
        accumulatedTranscript = ""

        print("✅ Real-time voice session stopped")
    }

    /// Check if session is active
    func isActive() -> Bool {
        return isSessionActive
    }

    // MARK: - Audio Streaming

    /// Stream audio chunk to OpenAI Realtime API
    func streamAudioChunk(_ audioData: Data) async throws {
        guard isSessionActive, let wsService = webSocketService else {
            throw RealtimeVoiceError.sessionNotActive
        }

        guard await wsService.isConnected() else {
            throw RealtimeVoiceError.notConnected
        }

        // Convert audio to base64
        let base64Audio = audioData.base64EncodedString()

        // Create audio append event
        let event: [String: Any] = [
            "type": "input_audio_buffer.append",
            "audio": base64Audio
        ]

        let jsonData = try JSONSerialization.data(withJSONObject: event)
        guard let jsonString = String(data: jsonData, encoding: .utf8) else {
            throw RealtimeVoiceError.encodingFailed
        }

        try await wsService.sendText(jsonString)
        print("🎤 Streamed audio chunk: \(audioData.count) bytes")
    }

    /// Commit audio buffer and request transcription
    func commitAudio() async throws {
        guard isSessionActive, let wsService = webSocketService else {
            throw RealtimeVoiceError.sessionNotActive
        }

        let event: [String: Any] = [
            "type": "input_audio_buffer.commit"
        ]

        let jsonData = try JSONSerialization.data(withJSONObject: event)
        guard let jsonString = String(data: jsonData, encoding: .utf8) else {
            throw RealtimeVoiceError.encodingFailed
        }

        try await wsService.sendText(jsonString)
        print("✅ Committed audio buffer")
    }

    /// Request response generation (for form field extraction)
    func requestResponse() async throws {
        guard isSessionActive, let wsService = webSocketService else {
            throw RealtimeVoiceError.sessionNotActive
        }

        let event: [String: Any] = [
            "type": "response.create",
            "response": [
                "modalities": ["text"],
                "instructions": """
                Extract project information from the transcribed audio and return a JSON object with these fields:
                - name: project name
                - description: project description
                - industry: industry type
                - address: project address
                - clientName: client's name
                - clientEmail: client's email
                - clientPhone: client's phone number
                - budget: estimated budget as a number

                Only include fields that are mentioned in the audio. Return empty strings for text fields not mentioned, and null for numeric fields not mentioned.
                """
            ]
        ]

        let jsonData = try JSONSerialization.data(withJSONObject: event)
        guard let jsonString = String(data: jsonData, encoding: .utf8) else {
            throw RealtimeVoiceError.encodingFailed
        }

        try await wsService.sendText(jsonString)
        print("📝 Requested response generation")
    }

    // MARK: - Callbacks

    /// Set transcription update callback
    func onTranscription(_ handler: @escaping (String) -> Void) {
        onTranscriptionUpdate = handler
    }

    /// Set form field update callback
    func onFormFields(_ handler: @escaping (VoiceProjectFormResult) -> Void) {
        onFormFieldUpdate = handler
    }

    /// Set error callback
    func onError(_ handler: @escaping (Error) -> Void) {
        self.onError = handler
    }

    /// Set connection state change callback
    func onConnectionState(_ handler: @escaping (WebSocketState) -> Void) {
        onConnectionStateChange = handler
    }

    // MARK: - Private Methods

    private func initializeSession() async throws {
        guard let wsService = webSocketService else { return }

        // Configure session with audio settings
        let sessionConfig: [String: Any] = [
            "type": "session.update",
            "session": [
                "modalities": ["text", "audio"],
                "instructions": "You are a helpful assistant that extracts project information from voice messages. Listen carefully and identify project details like name, description, industry, address, client information, and budget.",
                "voice": "alloy",
                "input_audio_format": audioFormat,
                "output_audio_format": audioFormat,
                "input_audio_transcription": [
                    "model": "whisper-1"
                ],
                "turn_detection": [
                    "type": "server_vad",
                    "threshold": 0.5,
                    "prefix_padding_ms": 300,
                    "silence_duration_ms": 500
                ],
                "tools": [],
                "tool_choice": "auto",
                "temperature": 0.8,
                "max_response_output_tokens": 4096
            ]
        ]

        let jsonData = try JSONSerialization.data(withJSONObject: sessionConfig)
        guard let jsonString = String(data: jsonData, encoding: .utf8) else {
            throw RealtimeVoiceError.encodingFailed
        }

        try await wsService.sendText(jsonString)
        print("⚙️ Session initialized with audio format: \(audioFormat)")
    }

    private func handleWebSocketMessage(_ message: WebSocketMessage) async {
        switch message {
        case .text(let text):
            await parseTextMessage(text)
        case .data(let data):
            // Binary messages might be audio responses
            print("🔊 Received audio data: \(data.count) bytes")
        }
    }

    private func parseTextMessage(_ text: String) async {
        guard let data = text.data(using: .utf8) else { return }

        do {
            let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
            guard let type = json?["type"] as? String else { return }

            print("📨 Received event type: \(type)")

            switch type {
            case "session.created":
                print("✅ Session created")

            case "session.updated":
                print("✅ Session updated")

            case "input_audio_buffer.speech_started":
                print("🎤 Speech started")

            case "input_audio_buffer.speech_stopped":
                print("🎤 Speech stopped")

            case "conversation.item.input_audio_transcription.completed":
                if let transcript = json?["transcript"] as? String {
                    accumulatedTranscript += transcript + " "
                    await notifyTranscriptionUpdate(accumulatedTranscript.trimmingCharacters(in: .whitespaces))
                }

            case "conversation.item.input_audio_transcription.delta":
                if let delta = json?["delta"] as? String {
                    accumulatedTranscript += delta
                    await notifyTranscriptionUpdate(accumulatedTranscript.trimmingCharacters(in: .whitespaces))
                }

            case "response.text.delta":
                // Handle text response delta for form field extraction
                if let delta = json?["delta"] as? String {
                    print("📝 Response delta: \(delta)")
                    // Try to parse as JSON form fields
                    await parseFormFields(delta)
                }

            case "response.text.done":
                if let text = json?["text"] as? String {
                    print("📝 Response complete: \(text)")
                    await parseFormFields(text)
                }

            case "error":
                if let error = json?["error"] as? [String: Any],
                   let message = error["message"] as? String {
                    print("❌ Error: \(message)")
                    await notifyError(RealtimeVoiceError.apiError(message))
                }

            default:
                print("📨 Unhandled event type: \(type)")
            }

        } catch {
            print("❌ Error parsing message: \(error)")
        }
    }

    private func parseFormFields(_ text: String) async {
        // Try to parse JSON from the text
        guard let data = text.data(using: .utf8) else { return }

        do {
            let formResult = try JSONDecoder().decode(VoiceProjectFormResult.self, from: data)
            await notifyFormFieldUpdate(formResult)
        } catch {
            // Text might not be JSON yet, wait for more data
            print("📝 Waiting for complete JSON: \(error)")
        }
    }

    private func handleStateChange(_ state: WebSocketState) async {
        print("🔌 WebSocket state changed: \(state)")

        if let handler = onConnectionStateChange {
            await MainActor.run {
                handler(state)
            }
        }

        // Handle disconnection
        if case .disconnected = state {
            isSessionActive = false
        }
    }

    private func notifyTranscriptionUpdate(_ transcript: String) async {
        if let handler = onTranscriptionUpdate {
            await MainActor.run {
                handler(transcript)
            }
        }
    }

    private func notifyFormFieldUpdate(_ formFields: VoiceProjectFormResult) async {
        if let handler = onFormFieldUpdate {
            await MainActor.run {
                handler(formFields)
            }
        }
    }

    private func notifyError(_ error: Error) async {
        if let handler = onError {
            await MainActor.run {
                handler(error)
            }
        }
    }
}

// MARK: - Error Types

enum RealtimeVoiceError: LocalizedError {
    case sessionNotActive
    case notConnected
    case encodingFailed
    case apiError(String)

    var errorDescription: String? {
        switch self {
        case .sessionNotActive:
            return "Real-time voice session is not active"
        case .notConnected:
            return "WebSocket is not connected"
        case .encodingFailed:
            return "Failed to encode message"
        case .apiError(let message):
            return "API Error: \(message)"
        }
    }
}
