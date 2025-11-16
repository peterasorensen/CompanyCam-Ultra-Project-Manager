//
//  VoiceRecordingService.swift
//  CompanyCamProjectManagement
//
//  Service for recording audio with streaming support
//

import Foundation
import AVFoundation

enum RecordingMode {
    case rest           // Record full audio, send at end
    case webSocket      // Stream audio chunks in real-time
}

class VoiceRecordingService: NSObject, ObservableObject {
    static let shared = VoiceRecordingService()

    private var audioRecorder: AVAudioRecorder?
    private var audioSession: AVAudioSession = AVAudioSession.sharedInstance()
    private var recordingURL: URL?
    private var streamingTimer: Timer?
    private var audioLevelTimer: Timer?
    private var lastProcessedSize: Int = 0
    private var recordingMode: RecordingMode = .rest

    var onAudioChunk: ((Data) -> Void)?
    var onAudioLevels: (([Float]) -> Void)?

    private override init() {
        super.init()
    }

    func startRecording(mode: RecordingMode = .rest) {
        self.recordingMode = mode

        do {
            // Request microphone permission
            try audioSession.setCategory(.playAndRecord, mode: .default)
            try audioSession.setActive(true)

            // Create recording URL
            let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            let audioFilename = documentsPath.appendingPathComponent("voice_recording_\(Date().timeIntervalSince1970).m4a")
            recordingURL = audioFilename

            // Configure recording settings based on mode
            var settings: [String: Any]

            if mode == .webSocket {
                // For WebSocket: Use PCM format for real-time streaming
                settings = [
                    AVFormatIDKey: Int(kAudioFormatLinearPCM),
                    AVSampleRateKey: 24000.0,  // OpenAI Realtime API supports 24kHz
                    AVNumberOfChannelsKey: 1,
                    AVLinearPCMBitDepthKey: 16,
                    AVLinearPCMIsFloatKey: false,
                    AVLinearPCMIsBigEndianKey: false
                ]
            } else {
                // For REST: Use compressed AAC format
                settings = [
                    AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
                    AVSampleRateKey: 44100.0,
                    AVNumberOfChannelsKey: 1,
                    AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
                ]
            }

            audioRecorder = try AVAudioRecorder(url: audioFilename, settings: settings)
            audioRecorder?.isMeteringEnabled = true
            audioRecorder?.record()

            print("🎤 Started recording (\(mode)) to: \(audioFilename)")

            // Start audio level monitoring
            startAudioLevelMonitoring()

            // If WebSocket mode, start streaming chunks more frequently
            if mode == .webSocket {
                startStreamingChunks(interval: 0.1) // Stream every 100ms for real-time
            }
        } catch {
            print("❌ Failed to start recording: \(error)")
        }
    }

    // Legacy method for backward compatibility
    func startRecording(streaming: Bool = false) {
        startRecording(mode: streaming ? .webSocket : .rest)
    }

    private func startStreamingChunks(interval: TimeInterval = 2.0) {
        lastProcessedSize = 0
        streamingTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            self?.processAudioChunk()
        }
    }

    private func startAudioLevelMonitoring() {
        audioRecorder?.isMeteringEnabled = true
        audioLevelTimer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            self?.updateAudioLevels()
        }
    }

    private func updateAudioLevels() {
        guard let recorder = audioRecorder, recorder.isRecording else { return }

        // Update meters to get current audio levels
        recorder.updateMeters()

        // Get average and peak power in decibels
        let averagePower = recorder.averagePower(forChannel: 0)
        let peakPower = recorder.peakPower(forChannel: 0)

        // Convert from decibels to linear scale
        // dB range is typically -60 (quiet) to 0 (loud)
        let minDb: Float = -60.0
        let maxDb: Float = 0.0

        let normalizedAverage = max(0.0, (averagePower - minDb) / (maxDb - minDb))
        let normalizedPeak = max(0.0, (peakPower - minDb) / (maxDb - minDb))

        // Apply power curve for better visual response
        let boostedAverage = pow(normalizedAverage, 0.5)
        let boostedPeak = pow(normalizedPeak, 0.5)

        // Clamp values between 0.0 and 1.0
        let clampedAverage = min(max(boostedAverage, 0.0), 1.0)
        let clampedPeak = min(max(boostedPeak, 0.0), 1.0)

        // Create 5 bars with varying heights based on audio levels
        // This creates a symmetrical waveform pattern
        let bars = [
            clampedAverage * 0.6,     // First bar - 60% of average
            clampedAverage * 0.8,     // Second bar - 80% of average
            clampedPeak,              // Center bar - full peak (tallest)
            clampedAverage * 0.8,     // Fourth bar - 80% of average
            clampedAverage * 0.6      // Fifth bar - 60% of average
        ]

        onAudioLevels?(bars)
    }

    private func processAudioChunk() {
        guard let url = recordingURL else { return }

        do {
            let audioData = try Data(contentsOf: url)

            // Only send new data since last chunk
            if audioData.count > lastProcessedSize {
                let newData = audioData.suffix(from: lastProcessedSize)
                lastProcessedSize = audioData.count

                print("🎤 Processing chunk: \(newData.count) bytes")
                onAudioChunk?(newData)
            }
        } catch {
            print("❌ Failed to read audio chunk: \(error)")
        }
    }

    func stopRecording(streaming: Bool = false) async throws -> Data {
        guard let recorder = audioRecorder else {
            throw NSError(domain: "VoiceRecordingService", code: -1, userInfo: [NSLocalizedDescriptionKey: "No active recording"])
        }

        // Stop streaming timer
        streamingTimer?.invalidate()
        streamingTimer = nil

        // Stop audio level timer
        audioLevelTimer?.invalidate()
        audioLevelTimer = nil

        recorder.stop()
        let url = recorder.url

        print("🎤 Stopped recording, reading file...")

        let audioData = try Data(contentsOf: url)

        // Clean up
        try? FileManager.default.removeItem(at: url)
        audioRecorder = nil
        recordingURL = nil
        lastProcessedSize = 0
        audioLevelTimer = nil
        recordingMode = .rest

        return audioData
    }

    func getCurrentRecordingMode() -> RecordingMode {
        return recordingMode
    }
}
