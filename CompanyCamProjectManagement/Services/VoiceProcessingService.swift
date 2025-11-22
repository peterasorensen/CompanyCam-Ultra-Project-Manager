//
//  VoiceProcessingService.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import Foundation
import Speech
import AVFoundation

@Observable
class VoiceProcessingService: NSObject {
    private let speechRecognizer: SFSpeechRecognizer
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let audioEngine = AVAudioEngine()
    private let nlpService: NLPService
    private let synthesizer = AVSpeechSynthesizer()

    var isRecording = false
    var authorizationStatus: SFSpeechRecognizerAuthorizationStatus = .notDetermined
    var currentTranscript = ""
    var error: VoiceError?

    init(nlpService: NLPService, locale: Locale = Locale(identifier: "en-US")) {
        self.nlpService = nlpService
        self.speechRecognizer = SFSpeechRecognizer(locale: locale) ?? SFSpeechRecognizer(locale: Locale(identifier: "en-US"))!
        super.init()
        self.synthesizer.delegate = self
    }

    // MARK: - Authorization

    func requestAuthorization() async -> Bool {
        return await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                self.authorizationStatus = status
                continuation.resume(returning: status == .authorized)
            }
        }
    }

    // MARK: - Voice Input Recording

    func startRecording() throws {
        // Cancel previous task if any
        if recognitionTask != nil {
            recognitionTask?.cancel()
            recognitionTask = nil
        }

        // Configure audio session
        let audioSession = AVAudioSession.sharedInstance()
        try audioSession.setCategory(.record, mode: .measurement, options: .duckOthers)
        try audioSession.setActive(true, options: .notifyOthersOnDeactivation)

        // Create recognition request
        recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
        guard let recognitionRequest = recognitionRequest else {
            throw VoiceError.recognitionRequestFailed
        }

        recognitionRequest.shouldReportPartialResults = true
        recognitionRequest.requiresOnDeviceRecognition = false // Use cloud for better accuracy

        // Get audio input node
        let inputNode = audioEngine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)

        // Install tap on audio input
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { buffer, _ in
            recognitionRequest.append(buffer)
        }

        // Start audio engine
        audioEngine.prepare()
        try audioEngine.start()

        // Start recognition task
        recognitionTask = speechRecognizer.recognitionTask(with: recognitionRequest) { [weak self] result, error in
            guard let self = self else { return }

            var isFinal = false

            if let result = result {
                self.currentTranscript = result.bestTranscription.formattedString
                isFinal = result.isFinal
            }

            if error != nil || isFinal {
                self.audioEngine.stop()
                inputNode.removeTap(onBus: 0)
                self.recognitionRequest = nil
                self.recognitionTask = nil
                self.isRecording = false
            }

            if let error = error {
                self.error = .recognitionFailed(error.localizedDescription)
            }
        }

        isRecording = true
        currentTranscript = ""
        error = nil
    }

    func stopRecording() -> String {
        if audioEngine.isRunning {
            audioEngine.stop()
            recognitionRequest?.endAudio()
        }

        isRecording = false
        return currentTranscript
    }

    func cancelRecording() {
        if audioEngine.isRunning {
            audioEngine.stop()
        }

        recognitionTask?.cancel()
        recognitionRequest = nil
        recognitionTask = nil
        isRecording = false
        currentTranscript = ""
    }

    // MARK: - Voice Command Processing (Deprecated - use VoiceInputView instead)

    @available(*, deprecated, message: "Use VoiceInputView with NLPService.parseVoiceCommands instead")
    func processVoiceCommand(
        _ transcript: String,
        checklist: Checklist,
        user: String
    ) async throws -> VoiceCommandResult {
        // This is deprecated - voice commands now go through VoiceInputView -> NLPService.parseVoiceCommands
        throw VoiceError.unsupportedLanguage // Placeholder error
    }

    @available(*, deprecated, message: "Use VoiceInputView with NLPService.parseVoiceCommands instead")
    func processVoiceQuery(
        _ transcript: String,
        checklist: Checklist
    ) async throws -> QueryResponse {
        // This is deprecated - voice commands now go through VoiceInputView -> NLPService.parseVoiceCommands
        throw VoiceError.unsupportedLanguage // Placeholder error
    }

    // MARK: - Voice Feedback (P2 Feature)

    func speakFeedback(_ text: String, language: SupportedLanguage = .english) {
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: language.voiceLanguageCode)
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate
        utterance.pitchMultiplier = 1.0
        utterance.volume = 1.0

        synthesizer.speak(utterance)
    }

    func stopSpeaking() {
        synthesizer.stopSpeaking(at: .immediate)
    }

    func pauseSpeaking() {
        synthesizer.pauseSpeaking(at: .word)
    }

    func continueSpeaking() {
        synthesizer.continueSpeaking()
    }

    // MARK: - Continuous Listening Mode

    func startContinuousListening(
        for checklist: Checklist,
        user: String,
        onCommand: @escaping (VoiceCommandResult) -> Void,
        onQuery: @escaping (QueryResponse) -> Void
    ) async throws {
        // This mode keeps listening and processes commands as they come
        // Implementation would involve a loop that:
        // 1. Starts recording
        // 2. Detects speech pause
        // 3. Processes the command
        // 4. Provides feedback
        // 5. Starts listening again

        try startRecording()
    }

    func stopContinuousListening() {
        stopRecording()
    }

    // MARK: - Voice Activity Detection

    func detectVoiceActivity() -> Bool {
        guard audioEngine.isRunning else { return false }

        let inputNode = audioEngine.inputNode
        let format = inputNode.outputFormat(forBus: 0)

        // Simple voice activity detection based on audio level
        var level: Float = 0.0
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            let channelData = buffer.floatChannelData?[0]
            let frames = buffer.frameLength

            var sum: Float = 0
            if let data = channelData {
                for i in 0..<Int(frames) {
                    sum += abs(data[i])
                }
            }

            level = sum / Float(frames)
        }

        return level > 0.01 // Threshold for voice activity
    }

    // MARK: - Multi-language Support

    func changeLanguage(to language: SupportedLanguage) {
        let newRecognizer = SFSpeechRecognizer(locale: Locale(identifier: language.localeIdentifier))
        // Note: In production, we'd need to reinitialize with the new recognizer
        // This is a simplified version
    }
}

// MARK: - AVSpeechSynthesizerDelegate

extension VoiceProcessingService: AVSpeechSynthesizerDelegate {
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        // Callback when speech starts
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        // Callback when speech finishes
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        // Callback when speech is cancelled
    }
}

// MARK: - Supporting Types

struct VoiceCommandResult {
    let intent: NLPIntent
    let transcript: String
    var executedSuccessfully: Bool
    var affectedItems: [ChecklistItem]
    let responseMessage: String
    var error: Error?
}

enum VoiceError: LocalizedError {
    case authorizationDenied
    case recognitionRequestFailed
    case recognitionFailed(String)
    case audioEngineFailed
    case unsupportedLanguage

    var errorDescription: String? {
        switch self {
        case .authorizationDenied:
            return "Speech recognition authorization denied"
        case .recognitionRequestFailed:
            return "Failed to create recognition request"
        case .recognitionFailed(let message):
            return "Recognition failed: \(message)"
        case .audioEngineFailed:
            return "Audio engine failed to start"
        case .unsupportedLanguage:
            return "Unsupported language"
        }
    }
}

// MARK: - Language Extensions

extension SupportedLanguage {
    var localeIdentifier: String {
        switch self {
        case .english: return "en-US"
        case .spanish: return "es-ES"
        case .french: return "fr-FR"
        case .german: return "de-DE"
        case .portuguese: return "pt-BR"
        case .chinese: return "zh-CN"
        case .japanese: return "ja-JP"
        }
    }

    var voiceLanguageCode: String {
        switch self {
        case .english: return "en-US"
        case .spanish: return "es-ES"
        case .french: return "fr-FR"
        case .german: return "de-DE"
        case .portuguese: return "pt-BR"
        case .chinese: return "zh-CN"
        case .japanese: return "ja-JP"
        }
    }
}
