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
    logger.info('Parse project form chunk request received');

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

    logger.info('Processing voice chunk with GPT-4o-mini');

    // Convert base64 to buffer
    const audioBuffer = Buffer.from(audioData, 'base64');

    // Create a temporary file for the audio chunk
    const fs = require('fs');
    const path = require('path');
    const tempFile = path.join('/tmp', `audio-chunk-${Date.now()}.m4a`);
    fs.writeFileSync(tempFile, audioBuffer);

    try {
      // Transcribe audio chunk using GPT-4o-mini for transcription
      const transcription = await openai.audio.transcriptions.create({
        file: fs.createReadStream(tempFile),
        model: 'gpt-4o-mini-transcription', // Use standard Whisper model
      });

      logger.info('Chunk transcription complete', { text: transcription.text });

      // Parse the transcription with GPT-4o-mini
      const completion = await openai.chat.completions.create({
        model: 'gpt-4o-mini',
        messages: [
          {
            role: 'system',
            content: `You are a helpful assistant that extracts project information from voice messages.
Extract the following fields if mentioned:
- name: Project name
- description: Project description
- industry: Industry type (e.g., Roofing, Landscaping, HVAC, Plumbing, Electrical, Painting, Concrete, General Contracting)
- address: Project address
- clientName: Client name
- clientEmail: Client email
- clientPhone: Client phone number
- budget: Estimated budget (as a number)

This is a partial transcription from streaming audio. Extract only the fields mentioned so far.
Return ONLY a JSON object with these fields. Use null for missing fields.`,
          },
          {
            role: 'user',
            content: transcription.text,
          },
        ],
        response_format: { type: 'json_object' },
        temperature: 0.3,
      });

      const result = JSON.parse(completion.choices[0].message.content || '{}');

      // Clean up temp file
      try {
        fs.unlinkSync(tempFile);
      } catch (e) {
        // Ignore cleanup errors
      }

      logger.info('Voice chunk parsing complete', { result });

      return successResponse(result, 200);
    } catch (error) {
      // Clean up on error
      try {
        fs.unlinkSync(tempFile);
      } catch (e) {
        // Ignore cleanup errors
      }
      throw error;
    }
  } catch (error) {
    logger.error('Parse voice chunk error', error);
    return errorResponse('Failed to parse voice chunk', 500, 'INTERNAL_ERROR');
  } finally {
    logger.clearContext();
  }
};
