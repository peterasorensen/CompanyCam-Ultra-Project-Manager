import { APIGatewayProxyHandler, APIGatewayProxyEvent } from 'aws-lambda';
import { logger } from '../../utils/logger';
import { successResponse, errorResponse } from '../../utils/response';
import { authenticateRequest } from '../../middleware/auth';

const OPENAI_API_KEY = process.env.OPENAI_API_KEY!;

/**
 * Create an ephemeral session token for OpenAI Realtime API
 *
 * The iOS client will use this token to connect DIRECTLY to OpenAI's Realtime API,
 * bypassing the need for a Lambda WebSocket proxy.
 *
 * Architecture:
 * 1. iOS app calls this Lambda endpoint
 * 2. Lambda creates ephemeral session with OpenAI
 * 3. iOS app uses the session token to connect directly to wss://api.openai.com/v1/realtime
 * 4. Real-time audio streaming happens directly between iOS and OpenAI
 */
export const handler: APIGatewayProxyHandler = async (
  event: APIGatewayProxyEvent
) => {
  try {
    logger.setContext({ requestId: event.requestContext.requestId });
    logger.info('Create realtime session request received');

    // Authenticate request
    let user;
    try {
      user = authenticateRequest(event);
      logger.setContext({ userId: user.userId });
    } catch (error) {
      logger.info('Unauthenticated request');
      user = { userId: 'anonymous', role: 'user' };
    }

    logger.info('Creating ephemeral OpenAI Realtime API session');

    // Create ephemeral session with OpenAI Realtime API
    const response = await fetch('https://api.openai.com/v1/realtime/sessions', {
      method: 'POST',
      headers: {
        'Authorization': `Bearer ${OPENAI_API_KEY}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        model: 'gpt-4o-realtime',
        voice: 'alloy',
        // Configure session for project form transcription
        instructions: `You are a helpful assistant that helps users create construction project forms through voice.
Extract the following information from the user's speech:
- Project name
- Project description
- Industry (must be one of: Roofing, Landscaping, HVAC, Plumbing, Electrical, Painting, Concrete, General Contracting, Other)
- Address
- Client name
- Client email
- Client phone
- Budget (as a number)

As the user speaks, transcribe their audio and extract structured information. When you have extracted information, use function calling to return the parsed data.`,
        // Enable input audio transcription
        input_audio_transcription: {
          model: 'gpt-4o-mini-transcription',
        },
        // Configure turn detection for natural conversation
        turn_detection: {
          type: 'server_vad',
          threshold: 0.5,
          prefix_padding_ms: 300,
          silence_duration_ms: 200,
        },
        // Define function for structured output
        tools: [
          {
            type: 'function',
            name: 'update_project_form',
            description: 'Update the project form with extracted information from user speech',
            parameters: {
              type: 'object',
              properties: {
                name: {
                  type: 'string',
                  description: 'Project name',
                },
                description: {
                  type: 'string',
                  description: 'Project description',
                },
                industry: {
                  type: 'string',
                  enum: ['Roofing', 'Landscaping', 'HVAC', 'Plumbing', 'Electrical', 'Painting', 'Concrete', 'General Contracting', 'Other'],
                  description: 'Industry type',
                },
                address: {
                  type: 'string',
                  description: 'Project address',
                },
                clientName: {
                  type: 'string',
                  description: 'Client name',
                },
                clientEmail: {
                  type: 'string',
                  description: 'Client email address',
                },
                clientPhone: {
                  type: 'string',
                  description: 'Client phone number',
                },
                budget: {
                  type: 'number',
                  description: 'Project budget in dollars',
                },
              },
              required: [],
            },
          },
        ],
        tool_choice: 'auto',
      }),
    });

    if (!response.ok) {
      const error = await response.text();
      logger.error('OpenAI API error', { status: response.status, error });
      return errorResponse('Failed to create session with OpenAI', response.status, 'OPENAI_ERROR');
    }

    const session = await response.json();

    logger.info('Ephemeral session created successfully', {
      sessionId: session.id,
      expiresAt: session.expires_at,
    });

    // Return session details to iOS client
    return successResponse({
      client_secret: session.client_secret,
      session_id: session.id,
      expires_at: session.expires_at,
      model: session.model,
    }, 200);
  } catch (error) {
    logger.error('Create session error', error);
    return errorResponse('Failed to create realtime session', 500, 'INTERNAL_ERROR');
  } finally {
    logger.clearContext();
  }
};
