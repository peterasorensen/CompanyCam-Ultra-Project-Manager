//
//  AppConfiguration.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import Foundation

struct AppConfiguration {
    // API Keys - Injected at build time from Config.xcconfig
    static let openAIAPIKey: String = ProcessInfo.processInfo.environment["OPENAI_API_KEY"] ?? ""
    static let replicateAPIKey: String = ProcessInfo.processInfo.environment["REPLICATE_API_KEY"] ?? ""
    static let backendAPIKey: String = ProcessInfo.processInfo.environment["BACKEND_API_KEY"] ?? ""

    // Backend configuration
    static let backendBaseURL: String = {
        #if DEBUG
        return "https://api-dev.companycam.com"
        #else
        return "https://api.companycam.com"
        #endif
    }()

    // Feature flags
    static let enableVoiceFeedback = true // P2 feature
    static let enableOfflineMode = true
    static let enableMultiLanguageSupport = true // P1 feature
    static let enableVideoAnalysis = true
    static let enableRealTimeSync = true

    // Performance settings
    static let maxConcurrentAnalyses = 3
    static let analysisTimeoutSeconds = 30.0
    static let voiceRecognitionTimeout = 120.0 // 2 minutes max
    static let minAIConfidenceForAutoComplete = 0.85

    // Analytics thresholds
    static let targetResponseTime = 2.0 // 2 seconds per PRD
    static let targetAccuracy = 0.90 // 90% per PRD

    // Validate configuration
    static func validate() -> [String] {
        var errors: [String] = []

        if openAIAPIKey.isEmpty {
            errors.append("OpenAI API key not configured")
        }

        if replicateAPIKey.isEmpty {
            errors.append("Replicate API key not configured")
        }

        if backendAPIKey.isEmpty {
            errors.append("Backend API key not configured")
        }

        return errors
    }
}
