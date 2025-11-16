//
//  AppConfiguration.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import Foundation

struct AppConfiguration {
    // API Keys - Injected at build time from environment variables or Config.xcconfig
    static let openAIAPIKey: String = ProcessInfo.processInfo.environment["OPENAI_API_KEY"] ?? ""
    static let roboflowAPIKey: String = ProcessInfo.processInfo.environment["ROBOFLOW_API_KEY"] ?? ""

    // Backend configuration
    static let backendBaseURL: String = {
        #if DEBUG
        return "https://p9j1rtwfbe.execute-api.us-east-1.amazonaws.com/prod"
        #else
        return "https://api.companycam.com"
        #endif
    }()

    // AWS Cognito configuration
    static let cognitoUserPoolId = "us-east-1_VK25joRoN"
    static let cognitoClientId = "1c0lmmnpfi9igfm818r9jojh0u"
    static let cognitoRegion = "us-east-1"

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

    // Check if AI features are available
    static var hasOpenAI: Bool {
        !openAIAPIKey.isEmpty
    }

    static var hasRoboflow: Bool {
        !roboflowAPIKey.isEmpty
    }

    // Validate configuration - Note: AI keys are optional, backend handles detection
    static func validate() -> [String] {
        var warnings: [String] = []

        if openAIAPIKey.isEmpty {
            warnings.append("OpenAI API key not configured (used for voice features)")
        }

        // Roboflow is handled by backend, not required on client
        // Photo analysis will use backend API instead

        return warnings
    }
}
