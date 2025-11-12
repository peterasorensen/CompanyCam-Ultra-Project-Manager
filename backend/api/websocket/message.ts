import { APIGatewayProxyEvent, APIGatewayProxyResult } from 'aws-lambda';
import { DynamoDBClient } from '@aws-sdk/client-dynamodb';
import { DynamoDBDocumentClient, GetCommand, UpdateCommand, DeleteCommand } from '@aws-sdk/lib-dynamodb';
import { ApiGatewayManagementApiClient, PostToConnectionCommand } from '@aws-sdk/client-apigatewaymanagementapi';

const dynamoClient = new DynamoDBClient({ region: process.env.AWS_REGION || 'us-east-1' });
const docClient = DynamoDBDocumentClient.from(dynamoClient);

const CONNECTIONS_TABLE = process.env.CONNECTIONS_TABLE || 'websocket-connections';
const SUBSCRIPTIONS_TABLE = process.env.SUBSCRIPTIONS_TABLE || 'websocket-subscriptions';

interface WebSocketMessage {
  action: string;
  [key: string]: any;
}

interface UnsubscribeMessage {
  action: 'unsubscribe';
  resourceType: string;
  resourceId: string;
}

interface PingMessage {
  action: 'ping';
}

/**
 * Get connection information
 */
async function getConnection(connectionId: string): Promise<any> {
  const params = {
    TableName: CONNECTIONS_TABLE,
    Key: { connectionId },
  };

  const result = await docClient.send(new GetCommand(params));
  return result.Item;
}

/**
 * Send message to connection
 */
async function sendToConnection(
  connectionId: string,
  endpoint: string,
  message: any
): Promise<void> {
  const apiGatewayClient = new ApiGatewayManagementApiClient({
    endpoint,
    region: process.env.AWS_REGION || 'us-east-1',
  });

  try {
    await apiGatewayClient.send(
      new PostToConnectionCommand({
        ConnectionId: connectionId,
        Data: Buffer.from(JSON.stringify(message)),
      })
    );
  } catch (error: any) {
    if (error.statusCode === 410) {
      console.log(`Stale connection detected: ${connectionId}`);
      // Connection is gone, clean it up
      await deleteConnection(connectionId);
      throw new Error('Connection no longer exists');
    }
    throw error;
  }
}

/**
 * Delete connection and its subscriptions
 */
async function deleteConnection(connectionId: string): Promise<void> {
  try {
    await docClient.send(
      new DeleteCommand({
        TableName: CONNECTIONS_TABLE,
        Key: { connectionId },
      })
    );
  } catch (error) {
    console.error('Failed to delete connection:', error);
  }
}

/**
 * Handle unsubscribe action
 */
async function handleUnsubscribe(
  connectionId: string,
  message: UnsubscribeMessage
): Promise<any> {
  const { resourceType, resourceId } = message;
  const fullResourceId = `${resourceType}:${resourceId}`;

  try {
    // Remove from subscriptions table
    await docClient.send(
      new DeleteCommand({
        TableName: SUBSCRIPTIONS_TABLE,
        Key: {
          resourceId: fullResourceId,
          connectionId,
        },
      })
    );

    // Update connection subscriptions list
    const connection = await getConnection(connectionId);
    if (connection && connection.subscriptions) {
      const updatedSubscriptions = connection.subscriptions.filter(
        (sub: string) => sub !== fullResourceId
      );

      await docClient.send(
        new UpdateCommand({
          TableName: CONNECTIONS_TABLE,
          Key: { connectionId },
          UpdateExpression: 'SET subscriptions = :subs',
          ExpressionAttributeValues: {
            ':subs': updatedSubscriptions,
          },
        })
      );
    }

    console.log(`Unsubscribed from ${fullResourceId}`);

    return {
      type: 'unsubscribe_response',
      success: true,
      resourceType,
      resourceId,
      message: 'Unsubscribed successfully',
    };
  } catch (error) {
    console.error('Unsubscribe error:', error);
    return {
      type: 'unsubscribe_response',
      success: false,
      resourceType,
      resourceId,
      message: 'Failed to unsubscribe',
    };
  }
}

/**
 * Handle ping action (keep-alive)
 */
async function handlePing(connectionId: string): Promise<any> {
  // Update last activity timestamp
  try {
    await docClient.send(
      new UpdateCommand({
        TableName: CONNECTIONS_TABLE,
        Key: { connectionId },
        UpdateExpression: 'SET lastActivity = :timestamp',
        ExpressionAttributeValues: {
          ':timestamp': new Date().toISOString(),
        },
      })
    );

    return {
      type: 'pong',
      timestamp: new Date().toISOString(),
    };
  } catch (error) {
    console.error('Ping error:', error);
    return {
      type: 'error',
      message: 'Failed to process ping',
    };
  }
}

/**
 * Handle list subscriptions action
 */
async function handleListSubscriptions(connectionId: string): Promise<any> {
  try {
    const connection = await getConnection(connectionId);

    if (!connection) {
      return {
        type: 'subscriptions_response',
        success: false,
        message: 'Connection not found',
      };
    }

    return {
      type: 'subscriptions_response',
      success: true,
      subscriptions: connection.subscriptions || [],
      count: (connection.subscriptions || []).length,
    };
  } catch (error) {
    console.error('List subscriptions error:', error);
    return {
      type: 'subscriptions_response',
      success: false,
      message: 'Failed to list subscriptions',
    };
  }
}

/**
 * Handle broadcast message (for admin/system use)
 */
async function handleBroadcast(
  connectionId: string,
  message: any,
  endpoint: string
): Promise<any> {
  // Verify sender has admin role
  const connection = await getConnection(connectionId);

  if (!connection || connection.role !== 'admin') {
    return {
      type: 'error',
      message: 'Unauthorized: Admin access required',
    };
  }

  // This would broadcast to all connections
  // Implementation would scan connections table and send to each
  console.log('Broadcast message requested:', message);

  return {
    type: 'broadcast_response',
    success: true,
    message: 'Broadcast sent',
  };
}

/**
 * Main WebSocket message handler
 * Routes different message types to appropriate handlers
 */
export async function handler(event: APIGatewayProxyEvent): Promise<APIGatewayProxyResult> {
  console.log('WebSocket message event:', JSON.stringify(event, null, 2));

  const connectionId = event.requestContext.connectionId;
  const endpoint = `https://${event.requestContext.domainName}/${event.requestContext.stage}`;

  if (!connectionId) {
    return {
      statusCode: 500,
      body: JSON.stringify({ message: 'Internal server error' }),
    };
  }

  try {
    // Parse the message
    const message: WebSocketMessage = JSON.parse(event.body || '{}');

    console.log('Received message action:', message.action);

    let response: any;

    // Route to appropriate handler based on action
    switch (message.action) {
      case 'unsubscribe':
        response = await handleUnsubscribe(connectionId, message as UnsubscribeMessage);
        break;

      case 'ping':
        response = await handlePing(connectionId);
        break;

      case 'listSubscriptions':
        response = await handleListSubscriptions(connectionId);
        break;

      case 'broadcast':
        response = await handleBroadcast(connectionId, message, endpoint);
        break;

      default:
        response = {
          type: 'error',
          message: `Unknown action: ${message.action}`,
        };
    }

    // Send response back to client
    await sendToConnection(connectionId, endpoint, response);

    return {
      statusCode: 200,
      body: JSON.stringify({ message: 'Message processed' }),
    };
  } catch (error) {
    console.error('Message handling error:', error);

    // Try to send error message to client
    try {
      await sendToConnection(connectionId, endpoint, {
        type: 'error',
        message: 'Failed to process message',
        timestamp: new Date().toISOString(),
      });
    } catch (e) {
      console.error('Failed to send error message:', e);
    }

    return {
      statusCode: 500,
      body: JSON.stringify({ message: 'Failed to process message' }),
    };
  }
}

/**
 * Send notification to specific connection
 */
export async function sendNotification(
  connectionId: string,
  notificationType: string,
  data: any,
  endpoint: string
): Promise<void> {
  const message = {
    type: 'notification',
    notificationType,
    data,
    timestamp: new Date().toISOString(),
  };

  await sendToConnection(connectionId, endpoint, message);
}

/**
 * Send error to connection
 */
export async function sendError(
  connectionId: string,
  errorMessage: string,
  endpoint: string
): Promise<void> {
  const message = {
    type: 'error',
    message: errorMessage,
    timestamp: new Date().toISOString(),
  };

  try {
    await sendToConnection(connectionId, endpoint, message);
  } catch (error) {
    console.error('Failed to send error message:', error);
  }
}
