import { APIGatewayProxyHandler, APIGatewayProxyEvent } from 'aws-lambda';
import { logger } from '../../utils/logger';
import { successResponse, errorResponse } from '../../utils/response';
import { authenticateRequest } from '../../middleware/auth';
import OpenAI from 'openai';
import * as fs from 'fs';
import * as path from 'path';

const openai = new OpenAI({
  apiKey: process.env.OPENAI_API_KEY,
});

// Project data schema type
interface ProjectData {
  name: string | null;
  description: string | null;
  address: string | null;
  industry: string | null;
  clientName: string | null;
  clientPhone: string | null;
  clientEmail: string | null;
  estimatedValue: number | null;
  checklist: Array<{
    title: string;
    items: string[];
  }> | null;
}

// Correction phrases that indicate user is correcting previous data
const CORRECTION_PHRASES = [
  'actually',
  'sorry',
  'correction',
  'i meant',
  'change that to',
  'make that',
  'update that to',
  'no wait',
  'scratch that',
  'instead of',
  'let me correct',
  'my mistake',
  'oops',
  'wrong',
  'fix that',
  'rather than',
];

/**
 * Detects if the transcript contains correction phrases
 */
function detectCorrections(transcript: string): boolean {
  const lowerTranscript = transcript.toLowerCase();
  return CORRECTION_PHRASES.some(phrase => lowerTranscript.includes(phrase));
}

/**
 * Smart merge logic:
 * - If no corrections detected: merge new data with existing (new data takes precedence)
 * - If corrections detected: only update fields that are explicitly mentioned in new data
 */
function mergeProjectData(
  existingData: Partial<ProjectData> | null,
  newData: ProjectData,
  hasCorrections: boolean
): ProjectData {
  if (!existingData) {
    return newData;
  }

  if (hasCorrections) {
    // Correction mode: only update fields that are non-null in newData
    const merged: ProjectData = {
      name: newData.name !== null ? newData.name : existingData.name || null,
      description: newData.description !== null ? newData.description : existingData.description || null,
      address: newData.address !== null ? newData.address : existingData.address || null,
      industry: newData.industry !== null ? newData.industry : existingData.industry || null,
      clientName: newData.clientName !== null ? newData.clientName : existingData.clientName || null,
      clientPhone: newData.clientPhone !== null ? newData.clientPhone : existingData.clientPhone || null,
      clientEmail: newData.clientEmail !== null ? newData.clientEmail : existingData.clientEmail || null,
      estimatedValue: newData.estimatedValue !== null ? newData.estimatedValue : existingData.estimatedValue || null,
      checklist: newData.checklist !== null ? newData.checklist : existingData.checklist || null,
    };
    return merged;
  } else {
    // Addition mode: merge all fields, new data takes precedence for non-null values
    const merged: ProjectData = {
      name: newData.name !== null ? newData.name : existingData.name || null,
      description: newData.description !== null ? newData.description : existingData.description || null,
      address: newData.address !== null ? newData.address : existingData.address || null,
      industry: newData.industry !== null ? newData.industry : existingData.industry || null,
      clientName: newData.clientName !== null ? newData.clientName : existingData.clientName || null,
      clientPhone: newData.clientPhone !== null ? newData.clientPhone : existingData.clientPhone || null,
      clientEmail: newData.clientEmail !== null ? newData.clientEmail : existingData.clientEmail || null,
      estimatedValue: newData.estimatedValue !== null ? newData.estimatedValue : existingData.estimatedValue || null,
      checklist: newData.checklist !== null ? newData.checklist : existingData.checklist || null,
    };
    return merged;
  }
}

export const handler: APIGatewayProxyHandler = async (
  event: APIGatewayProxyEvent
) => {
  try {
    logger.setContext({ requestId: event.requestContext.requestId });
    logger.info('Audio transcription request received');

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

    // Accept multiple field name variations (iOS sends audio_data due to convertToSnakeCase)
    const audioData = body.audio_data || body.audioData || body.audio || body.data;
    const existingProjectData = body.existing_data || body.existingData || null;

    if (!audioData) {
      logger.error('Missing audio field', { bodyKeys: Object.keys(body) });
      return errorResponse('Audio data is required', 400, 'MISSING_AUDIO');
    }

    logger.info('Processing audio transcription', { model: 'gpt-4o-mini-transcribe' });

    // Convert base64 to buffer
    const audioBuffer = Buffer.from(audioData, 'base64');

    // Create a temporary file for the audio
    const tempFile = path.join('/tmp', `audio-${Date.now()}.m4a`);
    fs.writeFileSync(tempFile, audioBuffer);

    // Step 1: Transcribe audio using OpenAI Audio API
    const transcription = await openai.audio.transcriptions.create({
      file: fs.createReadStream(tempFile),
      model: 'gpt-4o-mini-transcribe',
    });

    logger.info('Transcription complete', { text: transcription.text });

    // Step 2: Detect if transcript contains corrections
    const hasCorrections = detectCorrections(transcription.text);
    logger.info('Correction detection', { hasCorrections });

    // Step 3: Extract project data using GPT-4o-mini with structured outputs
    const completion = await openai.beta.chat.completions.parse({
      model: 'gpt-4o-mini',
      messages: [
        {
          role: 'system',
          content: `You are a helpful assistant that extracts project information from voice transcriptions for a construction project management app.

Extract the following fields if mentioned:
- name: The PROJECT name (NOT the client name)
- description: Description of the project work
- address: Project location/address
- industry: Must be one of: Roofing, Landscaping, HVAC, Plumbing, Electrical, Painting, Concrete, General Contracting, Other
- clientName: The name of the CLIENT (person or company hiring for the project)
- clientPhone: Client's phone number
- clientEmail: Client's email address
- estimatedValue: Project budget or estimated value in dollars (extract numeric value)
- checklist: Any mentioned tasks or todo items organized by category/title

IMPORTANT: The PROJECT name and CLIENT name are different:
- If user says "for client John Smith", John Smith is the clientName, NOT the project name
- If user says "project name is Main Street Renovation", that's the project name
- Extract phone numbers in any format mentioned

Use null for fields not mentioned or unclear.`,
        },
        {
          role: 'user',
          content: transcription.text,
        },
      ],
      response_format: {
        type: 'json_schema',
        json_schema: {
          name: 'project_data',
          strict: true,
          schema: {
            type: 'object',
            properties: {
              name: { type: ['string', 'null'] },
              description: { type: ['string', 'null'] },
              address: { type: ['string', 'null'] },
              industry: {
                type: ['string', 'null'],
                enum: ['Roofing', 'Landscaping', 'HVAC', 'Plumbing', 'Electrical', 'Painting', 'Concrete', 'General Contracting', 'Other', null]
              },
              clientName: { type: ['string', 'null'] },
              clientPhone: { type: ['string', 'null'] },
              clientEmail: { type: ['string', 'null'] },
              estimatedValue: { type: ['number', 'null'] },
              checklist: {
                anyOf: [
                  {
                    type: 'array',
                    items: {
                      type: 'object',
                      properties: {
                        title: { type: 'string' },
                        items: {
                          type: 'array',
                          items: { type: 'string' }
                        }
                      },
                      required: ['title', 'items'],
                      additionalProperties: false
                    }
                  },
                  { type: 'null' }
                ]
              }
            },
            required: ['name', 'description', 'address', 'industry', 'clientName', 'clientPhone', 'clientEmail', 'estimatedValue', 'checklist'],
            additionalProperties: false
          }
        }
      },
      temperature: 0.3,
    });

    const extractedData = completion.choices[0].message.parsed as ProjectData;
    logger.info('Data extraction complete', { extractedData });

    // Step 4: Apply smart merge logic
    const mergedData = mergeProjectData(existingProjectData, extractedData, hasCorrections);
    logger.info('Data merge complete', { mergedData, hasCorrections });

    // Clean up temp file
    try {
      fs.unlinkSync(tempFile);
    } catch (e) {
      // Ignore cleanup errors
      logger.warn('Failed to cleanup temp file', { error: e });
    }

    return successResponse({
      transcript: transcription.text,
      extractedData: extractedData,
      mergedData: mergedData,
      hasCorrections: hasCorrections,
    }, 200);
  } catch (error) {
    logger.error('Audio transcription error', error);
    return errorResponse('Failed to transcribe and extract data from audio', 500, 'INTERNAL_ERROR');
  } finally {
    logger.clearContext();
  }
};
