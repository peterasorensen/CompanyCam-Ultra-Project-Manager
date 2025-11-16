import { APIGatewayProxyHandler, APIGatewayProxyEvent } from 'aws-lambda';
import { logger } from '../../utils/logger';
import { successResponse, errorResponse } from '../../utils/response';
import { authenticateRequest } from '../../middleware/auth';
import OpenAI from 'openai';

const openai = new OpenAI({
  apiKey: process.env.OPENAI_API_KEY,
});

export const handler: APIGatewayProxyHandler = async (
  event: APIGatewayProxyEvent
) => {
  try {
    logger.setContext({ requestId: event.requestContext.requestId });
    logger.info('Parse project form voice request received');

    // Authenticate request
    let user;
    try {
      user = authenticateRequest(event);
      logger.setContext({ userId: user.userId });
    } catch (error) {
      logger.info('Unauthenticated request');
      user = { userId: 'anonymous', role: 'user' };
    }

    const body = JSON.parse(event.body || '{}');
    logger.info('Request body keys', { keys: Object.keys(body) });
    logger.info('Request body sample', { bodyPreview: JSON.stringify(body).substring(0, 200) });

    // Accept multiple field name variations (iOS sends audio_data due to convertToSnakeCase)
    const audioData = body.audio_data || body.audioData || body.audio || body.audioChunk || body.chunk || body.data;

    if (!audioData) {
      logger.error('Missing audio field', { bodyKeys: Object.keys(body), bodySample: JSON.stringify(body).substring(0, 500) });
      return errorResponse('Audio data is required', 400, 'MISSING_AUDIO');
    }

    logger.info('Processing voice message with GPT-4o-mini');

    // Convert base64 to buffer
    const audioBuffer = Buffer.from(audioData, 'base64');

    // Create a temporary file for the audio
    const fs = require('fs');
    const path = require('path');
    const tempFile = path.join('/tmp', `audio-${Date.now()}.m4a`);
    fs.writeFileSync(tempFile, audioBuffer);

    // Transcribe audio using Whisper
    const transcription = await openai.audio.transcriptions.create({
      file: fs.createReadStream(tempFile),
      model: 'gpt-4o-mini-transcription',
    });

    logger.info('Transcription complete', { text: transcription.text });

    // Parse the transcription with GPT-4o-mini using structured outputs
    const completion = await openai.beta.chat.completions.parse({
      model: 'gpt-4o-mini',
      messages: [
        {
          role: 'system',
          content: `You are a helpful assistant that extracts project information from voice messages.
Extract the following fields if mentioned in the transcription.
Industry must be one of: Roofing, Landscaping, HVAC, Plumbing, Electrical, Painting, Concrete, General Contracting, Other.
Use null for fields that are not mentioned.`,
        },
        {
          role: 'user',
          content: transcription.text,
        },
      ],
      response_format: {
        type: 'json_schema',
        json_schema: {
          name: 'project_form',
          strict: true,
          schema: {
            type: 'object',
            properties: {
              name: { type: ['string', 'null'] },
              description: { type: ['string', 'null'] },
              industry: {
                type: ['string', 'null'],
                enum: ['Roofing', 'Landscaping', 'HVAC', 'Plumbing', 'Electrical', 'Painting', 'Concrete', 'General Contracting', 'Other', null]
              },
              address: { type: ['string', 'null'] },
              clientName: { type: ['string', 'null'] },
              clientEmail: { type: ['string', 'null'] },
              clientPhone: { type: ['string', 'null'] },
              budget: { type: ['number', 'null'] }
            },
            required: ['name', 'description', 'industry', 'address', 'clientName', 'clientEmail', 'clientPhone', 'budget'],
            additionalProperties: false
          }
        }
      },
      temperature: 0.3,
    });

    const result = completion.choices[0].message.parsed;

    // Clean up temp file
    try {
      fs.unlinkSync(tempFile);
    } catch (e) {
      // Ignore cleanup errors
    }

    logger.info('Voice parsing complete', { result });

    return successResponse(result, 200);
  } catch (error) {
    logger.error('Parse voice error', error);
    return errorResponse('Failed to parse voice message', 500, 'INTERNAL_ERROR');
  } finally {
    logger.clearContext();
  }
};
