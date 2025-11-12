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
    const { audioData } = body;

    if (!audioData) {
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

    // Transcribe audio using GPT-4o-mini for transcription
    const transcription = await openai.audio.transcriptions.create({
      file: fs.createReadStream(tempFile),
      model: 'gpt-4o-mini-transcribe',
    });

    logger.info('Transcription complete', { text: transcription.text });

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

    logger.info('Voice parsing complete', { result });

    return successResponse(result, 200);
  } catch (error) {
    logger.error('Parse voice error', error);
    return errorResponse('Failed to parse voice message', 500, 'INTERNAL_ERROR');
  } finally {
    logger.clearContext();
  }
};
