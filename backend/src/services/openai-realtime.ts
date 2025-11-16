import WebSocket from 'ws';
import OpenAI from 'openai';
import { logger } from '../utils/logger';

const OPENAI_API_KEY = process.env.OPENAI_API_KEY!;
const OPENAI_REALTIME_URL = 'wss://api.openai.com/v1/realtime?model=gpt-4o-mini';

export interface RealtimeSessionConfig {
  model?: string;
  voice?: 'alloy' | 'echo' | 'shimmer';
  instructions?: string;
  input_audio_format?: 'pcm16' | 'g711_ulaw' | 'g711_alaw';
  output_audio_format?: 'pcm16' | 'g711_ulaw' | 'g711_alaw';
  input_audio_transcription?: {
    model: 'gpt-4o-mini-transcription';
  };
  turn_detection?: {
    type: 'server_vad';
    threshold?: number;
    prefix_padding_ms?: number;
    silence_duration_ms?: number;
  };
}

export interface TranscriptionDelta {
  type: 'conversation.item.input_audio_transcription.delta';
  itemId: string;
  delta: string;
  contentIndex: number;
}

export interface StructuredProjectData {
  projectName?: string;
  description?: string;
  industry?: string;
  address?: string;
  budget?: number;
  startDate?: string;
}

/**
 * OpenAI Realtime API Service
 * Manages WebSocket connection to OpenAI Realtime API for audio transcription
 */
export class OpenAIRealtimeService {
  private ws: WebSocket | null = null;
  private openai: OpenAI;
  private sessionId: string | null = null;
  private accumulatedTranscription: string = '';
  private onTranscriptionDelta?: (delta: string, itemId: string) => void;
  private onStructuredOutput?: (data: StructuredProjectData) => void;
  private onError?: (error: Error) => void;

  constructor() {
    this.openai = new OpenAI({
      apiKey: OPENAI_API_KEY,
    });
  }

  /**
   * Connect to OpenAI Realtime API WebSocket
   */
  async connect(config?: RealtimeSessionConfig): Promise<string> {
    return new Promise((resolve, reject) => {
      try {
        logger.info('Connecting to OpenAI Realtime API');

        // Create WebSocket connection with API key in header
        this.ws = new WebSocket(OPENAI_REALTIME_URL, {
          headers: {
            'Authorization': `Bearer ${OPENAI_API_KEY}`,
            'OpenAI-Beta': 'realtime=v1',
          },
        });

        this.ws.on('open', () => {
          logger.info('Connected to OpenAI Realtime API');

          // Configure session for transcription mode
          const sessionConfig: RealtimeSessionConfig = {
            model: 'gpt-4o-realtime',
            voice: 'alloy',
            instructions: `You are a helpful assistant that extracts project information from audio.
Extract the following fields from the conversation:
- Project Name
- Description
- Industry (construction type)
- Address
- Budget (if mentioned)
- Start Date (if mentioned)

Focus on accuracy and completeness.`,
            input_audio_format: 'pcm16',
            output_audio_format: 'pcm16',
            input_audio_transcription: {
              model: 'gpt-4o-mini-transcription',
            },
            turn_detection: {
              type: 'server_vad',
              threshold: 0.5,
              prefix_padding_ms: 300,
              silence_duration_ms: 500,
            },
            ...config,
          };

          // Send session configuration
          this.sendEvent('session.update', { session: sessionConfig });
        });

        this.ws.on('message', (data: WebSocket.Data) => {
          this.handleMessage(data);
        });

        this.ws.on('error', (error) => {
          logger.error('WebSocket error', error);
          if (this.onError) {
            this.onError(error);
          }
          reject(error);
        });

        this.ws.on('close', () => {
          logger.info('WebSocket connection closed');
          this.ws = null;
        });

        // Resolve with session ID after connection
        setTimeout(() => {
          this.sessionId = `session_${Date.now()}`;
          resolve(this.sessionId);
        }, 1000);
      } catch (error) {
        logger.error('Failed to connect to OpenAI Realtime API', error);
        reject(error);
      }
    });
  }

  /**
   * Handle incoming messages from OpenAI Realtime API
   */
  private handleMessage(data: WebSocket.Data): void {
    try {
      const message = JSON.parse(data.toString());
      const eventType = message.type;

      logger.debug('Received OpenAI event', { eventType, message });

      switch (eventType) {
        case 'session.created':
          logger.info('OpenAI session created', { sessionId: message.session.id });
          this.sessionId = message.session.id;
          break;

        case 'session.updated':
          logger.info('OpenAI session updated');
          break;

        case 'conversation.item.input_audio_transcription.delta':
          this.handleTranscriptionDelta(message);
          break;

        case 'conversation.item.input_audio_transcription.completed':
          this.handleTranscriptionCompleted(message);
          break;

        case 'input_audio_buffer.speech_started':
          logger.info('Speech detected');
          break;

        case 'input_audio_buffer.speech_stopped':
          logger.info('Speech stopped');
          break;

        case 'error':
          logger.error('OpenAI error event', message.error);
          if (this.onError) {
            this.onError(new Error(message.error.message));
          }
          break;

        default:
          logger.debug('Unhandled event type', { eventType });
      }
    } catch (error) {
      logger.error('Error handling OpenAI message', error);
    }
  }

  /**
   * Handle transcription delta events
   */
  private handleTranscriptionDelta(message: any): void {
    const delta = message.delta;
    const itemId = message.item_id;

    this.accumulatedTranscription += delta;

    logger.debug('Transcription delta received', { delta, itemId });

    // Send delta to client
    if (this.onTranscriptionDelta) {
      this.onTranscriptionDelta(delta, itemId);
    }
  }

  /**
   * Handle transcription completion
   */
  private async handleTranscriptionCompleted(message: any): Promise<void> {
    const transcript = message.transcript;
    const itemId = message.item_id;

    logger.info('Transcription completed', { transcript, itemId });

    // Extract structured data using GPT-4o-mini
    try {
      const structuredData = await this.extractStructuredData(this.accumulatedTranscription);

      if (this.onStructuredOutput && structuredData) {
        this.onStructuredOutput(structuredData);
      }
    } catch (error) {
      logger.error('Error extracting structured data', error);
    }
  }

  /**
   * Extract structured project data from transcription using GPT-4o-mini
   */
  private async extractStructuredData(transcript: string): Promise<StructuredProjectData | null> {
    try {
      logger.info('Extracting structured data from transcription');

      const completion = await this.openai.chat.completions.create({
        model: 'gpt-4o-mini',
        messages: [
          {
            role: 'system',
            content: `You are a data extraction assistant. Extract project information from the transcription.
Return a JSON object with the following fields (only include fields that are mentioned):
- projectName: string
- description: string
- industry: string (construction type)
- address: string
- budget: number (in dollars)
- startDate: string (ISO 8601 format)

If a field is not mentioned in the transcription, omit it from the response.`,
          },
          {
            role: 'user',
            content: transcript,
          },
        ],
        response_format: { type: 'json_object' },
        temperature: 0.3,
      });

      const content = completion.choices[0].message.content;
      if (!content) {
        return null;
      }

      const structuredData = JSON.parse(content) as StructuredProjectData;
      logger.info('Structured data extracted', structuredData);

      return structuredData;
    } catch (error) {
      logger.error('Error extracting structured data with GPT-4o-mini', error);
      return null;
    }
  }

  /**
   * Send audio chunk to OpenAI Realtime API
   */
  appendAudioBuffer(audioBase64: string): void {
    if (!this.ws || this.ws.readyState !== WebSocket.OPEN) {
      logger.error('WebSocket not connected');
      throw new Error('WebSocket not connected');
    }

    this.sendEvent('input_audio_buffer.append', {
      audio: audioBase64,
    });
  }

  /**
   * Commit audio buffer (trigger VAD processing)
   */
  commitAudioBuffer(): void {
    if (!this.ws || this.ws.readyState !== WebSocket.OPEN) {
      logger.error('WebSocket not connected');
      throw new Error('WebSocket not connected');
    }

    this.sendEvent('input_audio_buffer.commit', {});
  }

  /**
   * Clear audio buffer
   */
  clearAudioBuffer(): void {
    if (!this.ws || this.ws.readyState !== WebSocket.OPEN) {
      logger.error('WebSocket not connected');
      return;
    }

    this.sendEvent('input_audio_buffer.clear', {});
    this.accumulatedTranscription = '';
  }

  /**
   * Send event to OpenAI Realtime API
   */
  private sendEvent(type: string, data: any = {}): void {
    if (!this.ws || this.ws.readyState !== WebSocket.OPEN) {
      logger.error('Cannot send event, WebSocket not connected');
      return;
    }

    const event = {
      type,
      ...data,
    };

    logger.debug('Sending OpenAI event', { type, event });
    this.ws.send(JSON.stringify(event));
  }

  /**
   * Set callback for transcription deltas
   */
  setOnTranscriptionDelta(callback: (delta: string, itemId: string) => void): void {
    this.onTranscriptionDelta = callback;
  }

  /**
   * Set callback for structured output
   */
  setOnStructuredOutput(callback: (data: StructuredProjectData) => void): void {
    this.onStructuredOutput = callback;
  }

  /**
   * Set callback for errors
   */
  setOnError(callback: (error: Error) => void): void {
    this.onError = callback;
  }

  /**
   * Get accumulated transcription
   */
  getAccumulatedTranscription(): string {
    return this.accumulatedTranscription;
  }

  /**
   * Close connection
   */
  close(): void {
    if (this.ws) {
      logger.info('Closing OpenAI Realtime API connection');
      this.ws.close();
      this.ws = null;
    }
    this.sessionId = null;
    this.accumulatedTranscription = '';
  }

  /**
   * Check if connected
   */
  isConnected(): boolean {
    return this.ws !== null && this.ws.readyState === WebSocket.OPEN;
  }

  /**
   * Get session ID
   */
  getSessionId(): string | null {
    return this.sessionId;
  }
}
