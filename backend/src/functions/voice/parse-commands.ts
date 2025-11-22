import { APIGatewayProxyEvent, APIGatewayProxyResult } from 'aws-lambda';
import { SecretsManagerClient, GetSecretValueCommand } from '@aws-sdk/client-secrets-manager';
import OpenAI from 'openai';

const secretsClient = new SecretsManagerClient({ region: process.env.AWS_REGION || 'us-east-1' });

interface ChecklistContextForAI {
  checklist_title?: string;
  checklistTitle?: string;
  checklist_industry?: string;
  checklistIndustry?: string;
  total_items?: number;
  totalItems?: number;
  completed_items?: number;
  completedItems?: number;
  progress_percentage?: number;
  progressPercentage?: number;
  items: Array<{
    id: string;
    title: string;
    description?: string;
    is_completed?: boolean;
    isCompleted?: boolean;
    order: number;
  }>;
}

interface ParseCommandsRequest {
  transcript: string;
  checklist_context?: ChecklistContextForAI;
  checklistContext?: ChecklistContextForAI;
}

interface VoiceCommandStructuredResponse {
  commands: Array<{
    action: 'complete_task' | 'uncomplete_task' | 'add_task' | 'delete_task' | 'query_status' | 'query_next' | 'unknown';
    targetTaskId: string | null;
    targetTaskTitle: string | null;
    newTaskTitle: string | null;
    newTaskDescription: string | null;
    reasoning: string;
  }>;
  summary: string;
  confidence: number;
}

let openaiClient: OpenAI | null = null;

async function getOpenAIClient(): Promise<OpenAI> {
  if (openaiClient) {
    return openaiClient;
  }

  try {
    const secretName = 'companycam/openai-api-key';
    const command = new GetSecretValueCommand({ SecretId: secretName });
    const response = await secretsClient.send(command);

    if (!response.SecretString) {
      throw new Error('OpenAI API key not found in secrets');
    }

    const apiKey = response.SecretString;
    openaiClient = new OpenAI({ apiKey });
    return openaiClient;
  } catch (error) {
    console.error('Failed to get OpenAI API key:', error);
    throw new Error('Failed to initialize OpenAI client');
  }
}

function buildSystemPrompt(context: ChecklistContextForAI): string {
  // Handle both camelCase and snake_case formats
  const checklistTitle = context.checklistTitle || context.checklist_title || 'Untitled';
  const checklistIndustry = context.checklistIndustry || context.checklist_industry || 'General';
  const totalItems = context.totalItems ?? context.total_items ?? 0;
  const completedItems = context.completedItems ?? context.completed_items ?? 0;
  const progressPercentage = context.progressPercentage ?? context.progress_percentage ?? 0;

  const itemsList = context.items
    .map((item, index) => {
      const status = (item.isCompleted ?? item.is_completed) ? '✓' : '○';
      return `${status} ${item.title} (ID: ${item.id})`;
    })
    .join('\n');

  return `You are an AI assistant helping construction workers manage their project checklists through natural language voice commands.

CURRENT CHECKLIST CONTEXT:
- Title: ${checklistTitle}
- Industry: ${checklistIndustry}
- Progress: ${Math.floor(progressPercentage)}% complete (${completedItems}/${totalItems} tasks)

AVAILABLE TASKS:
${itemsList}

YOUR JOB:
Parse the user's voice command and extract structured actions. The user may:
1. Mark tasks as complete (e.g., "mark install ridge cap as complete", "complete the roof inspection")
2. Mark tasks as incomplete (e.g., "unmark the gutters", "mark install ridge cap as not done")
3. Add new tasks (e.g., "add check weather stripping", "create a task to verify permits")
4. Delete tasks (e.g., "delete the final walkthrough", "remove check gutters")
5. Query status (e.g., "what's next?", "show me what's left")

IMPORTANT RULES:
- Match task titles intelligently using partial matching and context
- When user says "mark X as complete", extract only the task name X, NOT "X as complete"
- When user says "add task Y", extract only Y as the new task name
- For multiple commands in one utterance, parse each separately
- Use task IDs when there's an exact match, otherwise use task title
- Be confident in your matching - if a phrase closely matches a task, that's the intent
- Don't duplicate words from the command structure in the task name

EXAMPLES:
User: "mark install ridge cap as complete"
→ Action: complete_task, Target: "install ridge cap" (NOT "install ridge cap as complete")

User: "add task to check the permits"
→ Action: add_task, New task: "check the permits" (NOT "add task to check the permits")

User: "complete roof inspection and mark gutters as done"
→ Two actions: complete_task for "roof inspection", complete_task for "gutters"`;
}

export const handler = async (event: APIGatewayProxyEvent): Promise<APIGatewayProxyResult> => {
  console.log('🎤 Parse voice commands request:', JSON.stringify(event, null, 2));

  try {
    // Parse request body
    if (!event.body) {
      return {
        statusCode: 400,
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ error: 'Missing request body' })
      };
    }

    const request: ParseCommandsRequest = JSON.parse(event.body);

    // Handle both camelCase and snake_case formats (iOS client sends snake_case)
    const context = request.checklistContext || request.checklist_context;

    if (!request.transcript || !context) {
      return {
        statusCode: 400,
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ error: 'Missing transcript or checklistContext' })
      };
    }

    console.log('📝 Transcript:', request.transcript);
    console.log('📋 Checklist:', context.checklistTitle || context.checklist_title);

    // Get OpenAI client
    const openai = await getOpenAIClient();

    // Build prompts
    const systemPrompt = buildSystemPrompt(context);
    const userPrompt = `Parse this voice command: "${request.transcript}"\n\nExtract all commands from this utterance, matching tasks intelligently based on the context provided.`;

    // Define JSON schema for structured outputs
    // Note: OpenAI strict mode requires all properties to be in 'required' array
    // Optional fields use nullable types: ["string", "null"]
    const responseSchema = {
      type: 'object',
      properties: {
        commands: {
          type: 'array',
          items: {
            type: 'object',
            properties: {
              action: {
                type: 'string',
                description: 'The action to perform',
                enum: ['complete_task', 'uncomplete_task', 'add_task', 'delete_task', 'query_status', 'query_next', 'unknown']
              },
              targetTaskId: {
                type: ['string', 'null'],
                description: 'The UUID of the target task if found in checklist, otherwise null'
              },
              targetTaskTitle: {
                type: ['string', 'null'],
                description: 'The title or partial title of the target task'
              },
              newTaskTitle: {
                type: ['string', 'null'],
                description: 'The title of a new task to create (for add_task action)'
              },
              newTaskDescription: {
                type: ['string', 'null'],
                description: 'Optional description for a new task'
              },
              reasoning: {
                type: 'string',
                description: 'Brief explanation of how this command was parsed'
              }
            },
            required: ['action', 'targetTaskId', 'targetTaskTitle', 'newTaskTitle', 'newTaskDescription', 'reasoning'],
            additionalProperties: false
          }
        },
        summary: {
          type: 'string',
          description: 'A brief summary of what commands were parsed'
        },
        confidence: {
          type: 'number',
          description: 'Confidence score between 0 and 1'
        }
      },
      required: ['commands', 'summary', 'confidence'],
      additionalProperties: false
    };

    console.log('🤖 Calling OpenAI with structured outputs...');

    // Call OpenAI with structured outputs
    const completion = await openai.chat.completions.create({
      model: 'gpt-4o-2024-08-06',
      messages: [
        { role: 'system', content: systemPrompt },
        { role: 'user', content: userPrompt }
      ],
      response_format: {
        type: 'json_schema',
        json_schema: {
          name: 'voice_command_response',
          strict: true,
          schema: responseSchema
        }
      },
      temperature: 0.3
    });

    const responseContent = completion.choices[0]?.message?.content;
    if (!responseContent) {
      throw new Error('No response from OpenAI');
    }

    const structuredResponse: VoiceCommandStructuredResponse = JSON.parse(responseContent);

    console.log('✅ OpenAI Response:', JSON.stringify(structuredResponse, null, 2));
    console.log(`📊 Confidence: ${structuredResponse.confidence}, Commands: ${structuredResponse.commands.length}`);

    return {
      statusCode: 200,
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(structuredResponse)
    };

  } catch (error) {
    console.error('❌ Error parsing voice commands:', error);
    return {
      statusCode: 500,
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        error: 'Failed to parse voice commands',
        message: error instanceof Error ? error.message : 'Unknown error'
      })
    };
  }
};
