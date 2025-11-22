//
//  VoiceCommandModels.swift
//  CompanyCamProjectManagement
//
//  Structured output models for OpenAI voice command processing
//

import Foundation

// MARK: - Structured Output Request Models

struct ChecklistContextForAI: Codable {
    let checklistTitle: String
    let checklistIndustry: String
    let totalItems: Int
    let completedItems: Int
    let progressPercentage: Double
    let items: [ChecklistItemContext]

    struct ChecklistItemContext: Codable {
        let id: String
        let title: String
        let description: String?
        let isCompleted: Bool
        let order: Int
    }
}

// MARK: - Structured Output Response Models

struct VoiceCommandStructuredResponse: Codable {
    let commands: [ParsedCommand]
    let summary: String
    let confidence: Double

    struct ParsedCommand: Codable {
        let action: CommandAction
        let targetTaskId: String?
        let targetTaskTitle: String?
        let newTaskTitle: String?
        let newTaskDescription: String?
        let reasoning: String

        enum CodingKeys: String, CodingKey {
            case action
            case targetTaskId
            case targetTaskTitle
            case newTaskTitle
            case newTaskDescription
            case reasoning
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            action = try container.decode(CommandAction.self, forKey: .action)
            // Handle both null and missing values
            targetTaskId = try container.decodeIfPresent(String.self, forKey: .targetTaskId)
            targetTaskTitle = try container.decodeIfPresent(String.self, forKey: .targetTaskTitle)
            newTaskTitle = try container.decodeIfPresent(String.self, forKey: .newTaskTitle)
            newTaskDescription = try container.decodeIfPresent(String.self, forKey: .newTaskDescription)
            reasoning = try container.decode(String.self, forKey: .reasoning)
        }

        enum CommandAction: String, Codable {
            case completeTask = "complete_task"
            case uncompleteTask = "uncomplete_task"
            case addTask = "add_task"
            case deleteTask = "delete_task"
            case queryStatus = "query_status"
            case queryNext = "query_next"
            case unknown = "unknown"
        }
    }
}

// MARK: - OpenAI API Request/Response Models

struct OpenAIStructuredRequest: Codable {
    let model: String
    let messages: [Message]
    let responseFormat: ResponseFormat
    let temperature: Double

    struct Message: Codable {
        let role: String
        let content: String
    }

    struct ResponseFormat: Codable {
        let type: String
        let jsonSchema: JSONSchema

        enum CodingKeys: String, CodingKey {
            case type
            case jsonSchema = "json_schema"
        }
    }

    struct JSONSchema: Codable {
        let name: String
        let strict: Bool
        let schema: Schema

        struct Schema: Codable {
            let type: String
            let properties: Properties
            let required: [String]
            let additionalProperties: Bool

            enum CodingKeys: String, CodingKey {
                case type, properties, required
                case additionalProperties = "additionalProperties"
            }

            struct Properties: Codable {
                let commands: CommandsProperty
                let summary: PropertyDefinition
                let confidence: PropertyDefinition

                struct CommandsProperty: Codable {
                    let type: String
                    let items: CommandItem

                    struct CommandItem: Codable {
                        let type: String
                        let properties: CommandProperties
                        let required: [String]
                        let additionalProperties: Bool

                        enum CodingKeys: String, CodingKey {
                            case type, properties, required
                            case additionalProperties = "additionalProperties"
                        }

                        struct CommandProperties: Codable {
                            let action: PropertyDefinition
                            let targetTaskId: PropertyDefinition
                            let targetTaskTitle: PropertyDefinition
                            let newTaskTitle: PropertyDefinition
                            let newTaskDescription: PropertyDefinition
                            let reasoning: PropertyDefinition

                            enum CodingKeys: String, CodingKey {
                                case action
                                case targetTaskId = "target_task_id"
                                case targetTaskTitle = "target_task_title"
                                case newTaskTitle = "new_task_title"
                                case newTaskDescription = "new_task_description"
                                case reasoning
                            }
                        }
                    }
                }

                struct PropertyDefinition: Codable {
                    let type: String
                    let description: String?
                    let enumValues: [String]?

                    enum CodingKeys: String, CodingKey {
                        case type, description
                        case enumValues = "enum"
                    }

                    init(type: String, description: String? = nil, enumValues: [String]? = nil) {
                        self.type = type
                        self.description = description
                        self.enumValues = enumValues
                    }
                }
            }
        }
    }
}

struct OpenAIStructuredResponse: Codable {
    let id: String
    let object: String
    let created: Int
    let model: String
    let choices: [Choice]
    let usage: Usage

    struct Choice: Codable {
        let index: Int
        let message: Message
        let finishReason: String

        enum CodingKeys: String, CodingKey {
            case index, message
            case finishReason = "finish_reason"
        }

        struct Message: Codable {
            let role: String
            let content: String
            let refusal: String?
        }
    }

    struct Usage: Codable {
        let promptTokens: Int
        let completionTokens: Int
        let totalTokens: Int

        enum CodingKeys: String, CodingKey {
            case promptTokens = "prompt_tokens"
            case completionTokens = "completion_tokens"
            case totalTokens = "total_tokens"
        }
    }
}

// MARK: - Helper Extensions

extension ChecklistContextForAI {
    init(from checklist: Checklist) {
        self.checklistTitle = checklist.title
        self.checklistIndustry = checklist.industry.displayName
        self.totalItems = checklist.items.count
        self.completedItems = checklist.completedItems
        self.progressPercentage = checklist.progressPercentage
        self.items = checklist.items.map { item in
            ChecklistItemContext(
                id: item.id.uuidString,
                title: item.title,
                description: item.itemDescription,
                isCompleted: item.isCompleted,
                order: item.order
            )
        }
    }
}
