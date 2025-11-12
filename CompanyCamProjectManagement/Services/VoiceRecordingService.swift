//
//  VoiceRecordingService.swift
//  CompanyCamProjectManagement
//
//  Service for recording audio
//

import Foundation
import AVFoundation

class VoiceRecordingService: NSObject, ObservableObject {
    static let shared = VoiceRecordingService()

    private var audioRecorder: AVAudioRecorder?
    private var audioSession: AVAudioSession = AVAudioSession.sharedInstance()

    private override init() {
        super.init()
    }

    func startRecording() {
        do {
            // Request microphone permission
            try audioSession.setCategory(.playAndRecord, mode: .default)
            try audioSession.setActive(true)

            // Create recording URL
            let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            let audioFilename = documentsPath.appendingPathComponent("voice_recording_\(Date().timeIntervalSince1970).m4a")

            // Configure recording settings
            let settings: [String: Any] = [
                AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
                AVSampleRateKey: 44100.0,
                AVNumberOfChannelsKey: 1,
                AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
            ]

            audioRecorder = try AVAudioRecorder(url: audioFilename, settings: settings)
            audioRecorder?.record()

            print("🎤 Started recording to: \(audioFilename)")
        } catch {
            print("❌ Failed to start recording: \(error)")
        }
    }

    func stopRecording() async throws -> Data {
        guard let recorder = audioRecorder else {
            throw NSError(domain: "VoiceRecordingService", code: -1, userInfo: [NSLocalizedDescriptionKey: "No active recording"])
        }

        recorder.stop()

        let url = recorder.url

        print("🎤 Stopped recording, reading file...")

        let audioData = try Data(contentsOf: url)

        // Clean up
        try? FileManager.default.removeItem(at: url)
        audioRecorder = nil

        return audioData
    }
}
