import {
  ApiGatewayManagementApiClient,
  PostToConnectionCommand,
  DeleteConnectionCommand,
  GoneException,
} from '@aws-sdk/client-apigatewaymanagementapi';
import { logger } from './logger';

/**
 * WebSocket utility for sending messages to connected clients
 */
export class WebSocketManager {
  private client: ApiGatewayManagementApiClient;

  constructor(endpoint: string) {
    // Convert wss:// to https:// for API Gateway Management API
    const apiEndpoint = endpoint.replace('wss://', 'https://');

    this.client = new ApiGatewayManagementApiClient({
      endpoint: apiEndpoint,
    });
  }

  /**
   * Send a message to a specific connection
   */
  async sendMessage(connectionId: string, message: any): Promise<boolean> {
    try {
      const data = typeof message === 'string' ? message : JSON.stringify(message);

      await this.client.send(
        new PostToConnectionCommand({
          ConnectionId: connectionId,
          Data: Buffer.from(data),
        })
      );

      logger.debug('Message sent to connection', { connectionId });
      return true;
    } catch (error) {
      if (error instanceof GoneException) {
        logger.warn('Connection is gone, cleaning up', { connectionId });
        await this.deleteConnection(connectionId);
        return false;
      }

      logger.error('Error sending message to connection', {
        connectionId,
        error,
      });
      throw error;
    }
  }

  /**
   * Send a transcription delta message
   */
  async sendTranscriptionDelta(
    connectionId: string,
    delta: string,
    itemId: string
  ): Promise<boolean> {
    return this.sendMessage(connectionId, {
      type: 'transcription.delta',
      data: { delta, itemId },
    });
  }

  /**
   * Send structured output message
   */
  async sendStructuredOutput(connectionId: string, data: any): Promise<boolean> {
    return this.sendMessage(connectionId, {
      type: 'structured.output',
      data,
    });
  }

  /**
   * Send error message
   */
  async sendError(
    connectionId: string,
    message: string,
    code: string = 'INTERNAL_ERROR'
  ): Promise<boolean> {
    return this.sendMessage(connectionId, {
      type: 'error',
      data: { message, code },
    });
  }

  /**
   * Send acknowledgment message
   */
  async sendAck(connectionId: string, ackType: string = 'received'): Promise<boolean> {
    return this.sendMessage(connectionId, {
      type: `${ackType}.ack`,
      data: { timestamp: new Date().toISOString() },
    });
  }

  /**
   * Delete a connection (when it's stale/gone)
   */
  async deleteConnection(connectionId: string): Promise<void> {
    try {
      await this.client.send(
        new DeleteConnectionCommand({
          ConnectionId: connectionId,
        })
      );

      logger.info('Connection deleted', { connectionId });
    } catch (error) {
      logger.error('Error deleting connection', { connectionId, error });
    }
  }

  /**
   * Broadcast message to multiple connections
   */
  async broadcast(connectionIds: string[], message: any): Promise<number> {
    let successCount = 0;

    await Promise.all(
      connectionIds.map(async (connectionId) => {
        const success = await this.sendMessage(connectionId, message);
        if (success) {
          successCount++;
        }
      })
    );

    logger.info('Broadcast completed', {
      total: connectionIds.length,
      successful: successCount,
      failed: connectionIds.length - successCount,
    });

    return successCount;
  }
}

/**
 * Create WebSocket manager instance
 */
export const createWebSocketManager = (endpoint?: string): WebSocketManager => {
  const wsEndpoint = endpoint || process.env.WEBSOCKET_API_ENDPOINT;

  if (!wsEndpoint) {
    throw new Error('WEBSOCKET_API_ENDPOINT environment variable is required');
  }

  return new WebSocketManager(wsEndpoint);
};
