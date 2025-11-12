import { APIGatewayProxyEvent, APIGatewayProxyResult } from 'aws-lambda';
import { DynamoDBClient } from '@aws-sdk/client-dynamodb';
import { DynamoDBDocumentClient, GetCommand, PutCommand, UpdateCommand } from '@aws-sdk/lib-dynamodb';
import { ApiGatewayManagementApiClient, PostToConnectionCommand } from '@aws-sdk/client-apigatewaymanagementapi';

const dynamoClient = new DynamoDBClient({ region: process.env.AWS_REGION || 'us-east-1' });
const docClient = DynamoDBDocumentClient.from(dynamoClient);

const CONNECTIONS_TABLE = process.env.CONNECTIONS_TABLE || 'websocket-connections';
const SUBSCRIPTIONS_TABLE = process.env.SUBSCRIPTIONS_TABLE || 'websocket-subscriptions';

interface SubscribeMessage {
  action: 'subscribe';
  resourceType: 'project' | 'checklist' | 'photo' | 'video' | 'material' | 'report';
  resourceId: string;
}

/**
 * Get connection information from DynamoDB
 */
async function getConnection(connectionId: string): Promise<any> {
  const params = {
    TableName: CONNECTIONS_TABLE,
    Key: { connectionId },
  };

  try {
    const result = await docClient.send(new GetCommand(params));
    return result.Item;
  } catch (error) {
    console.error('Failed to get connection:', error);
    throw error;
  }
}

/**
 * Verify user has access to the resource
 */
async function verifyResourceAccess(
  userId: string,
  role: string,
  resourceType: string,
  resourceId: string
): Promise<boolean> {
  // Admin has access to everything
  if (role === 'admin') {
    return true;
  }

  // In a real implementation, this would query the database to verify:
  // 1. Resource exists
  // 2. User has permission to access it
  // 3. User belongs to the same organization as the resource

  // For now, we'll do a simple check
  console.log(`Verifying access for user ${userId} to ${resourceType}:${resourceId}`);

  // TODO: Implement actual permission checking
  // This might involve checking project membership, organization, etc.

  return true; // Simplified for demo
}

/**
 * Add subscription to DynamoDB
 */
async function addSubscription(
  connectionId: string,
  resourceType: string,
  resourceId: string,
  userId: string
): Promise<void> {
  const ttl = Math.floor(Date.now() / 1000) + 7200; // 2 hour TTL

  // Store subscription in subscriptions table
  const subscriptionParams = {
    TableName: SUBSCRIPTIONS_TABLE,
    Item: {
      resourceId: `${resourceType}:${resourceId}`,
      connectionId,
      userId,
      resourceType,
      subscribedAt: new Date().toISOString(),
      ttl,
    },
  };

  await docClient.send(new PutCommand(subscriptionParams));

  // Update connection record with subscription
  const updateParams = {
    TableName: CONNECTIONS_TABLE,
    Key: { connectionId },
    UpdateExpression: 'SET subscriptions = list_append(if_not_exists(subscriptions, :empty_list), :new_sub)',
    ExpressionAttributeValues: {
      ':new_sub': [`${resourceType}:${resourceId}`],
      ':empty_list': [],
    },
  };

  await docClient.send(new UpdateCommand(updateParams));

  console.log(`Subscription added: ${resourceType}:${resourceId} for connection ${connectionId}`);
}

/**
 * Send confirmation message back to client
 */
async function sendConfirmation(
  connectionId: string,
  endpoint: string,
  resourceType: string,
  resourceId: string,
  success: boolean,
  message?: string
): Promise<void> {
  const apiGatewayClient = new ApiGatewayManagementApiClient({
    endpoint,
    region: process.env.AWS_REGION || 'us-east-1',
  });

  const response = {
    type: 'subscription_response',
    action: 'subscribe',
    success,
    resourceType,
    resourceId,
    message: message || (success ? 'Subscribed successfully' : 'Subscription failed'),
    timestamp: new Date().toISOString(),
  };

  try {
    await apiGatewayClient.send(
      new PostToConnectionCommand({
        ConnectionId: connectionId,
        Data: Buffer.from(JSON.stringify(response)),
      })
    );
  } catch (error) {
    console.error('Failed to send confirmation:', error);
    // Don't throw - subscription might still be valid
  }
}

/**
 * WebSocket subscribe handler
 * Allows clients to subscribe to real-time updates for specific resources
 */
export async function handler(event: APIGatewayProxyEvent): Promise<APIGatewayProxyResult> {
  console.log('WebSocket subscribe event:', JSON.stringify(event, null, 2));

  const connectionId = event.requestContext.connectionId;
  const endpoint = `https://${event.requestContext.domainName}/${event.requestContext.stage}`;

  if (!connectionId) {
    return {
      statusCode: 500,
      body: JSON.stringify({ message: 'Internal server error' }),
    };
  }

  try {
    // Parse the message body
    const body: SubscribeMessage = JSON.parse(event.body || '{}');

    if (!body.resourceType || !body.resourceId) {
      await sendConfirmation(
        connectionId,
        endpoint,
        body.resourceType,
        body.resourceId,
        false,
        'Missing resourceType or resourceId'
      );

      return {
        statusCode: 400,
        body: JSON.stringify({ message: 'Invalid subscription request' }),
      };
    }

    // Get connection info
    const connection = await getConnection(connectionId);

    if (!connection) {
      return {
        statusCode: 404,
        body: JSON.stringify({ message: 'Connection not found' }),
      };
    }

    // Verify user has access to the resource
    const hasAccess = await verifyResourceAccess(
      connection.userId,
      connection.role,
      body.resourceType,
      body.resourceId
    );

    if (!hasAccess) {
      await sendConfirmation(
        connectionId,
        endpoint,
        body.resourceType,
        body.resourceId,
        false,
        'Access denied to resource'
      );

      return {
        statusCode: 403,
        body: JSON.stringify({ message: 'Access denied' }),
      };
    }

    // Add subscription
    await addSubscription(connectionId, body.resourceType, body.resourceId, connection.userId);

    // Send confirmation
    await sendConfirmation(connectionId, endpoint, body.resourceType, body.resourceId, true);

    console.log('Subscription successful');

    return {
      statusCode: 200,
      body: JSON.stringify({ message: 'Subscribed successfully' }),
    };
  } catch (error) {
    console.error('Subscribe error:', error);

    try {
      const body = JSON.parse(event.body || '{}');
      await sendConfirmation(
        connectionId,
        endpoint,
        body.resourceType,
        body.resourceId,
        false,
        'Subscription failed'
      );
    } catch (e) {
      // Ignore errors sending error confirmation
    }

    return {
      statusCode: 500,
      body: JSON.stringify({ message: 'Failed to subscribe' }),
    };
  }
}

/**
 * Get all subscribers for a resource (utility function)
 */
export async function getSubscribers(resourceType: string, resourceId: string): Promise<string[]> {
  const { QueryCommand } = await import('@aws-sdk/lib-dynamodb');

  const params = {
    TableName: SUBSCRIPTIONS_TABLE,
    KeyConditionExpression: 'resourceId = :resourceId',
    ExpressionAttributeValues: {
      ':resourceId': `${resourceType}:${resourceId}`,
    },
  };

  try {
    const result = await docClient.send(new QueryCommand(params));
    return (result.Items || []).map((item: any) => item.connectionId);
  } catch (error) {
    console.error('Failed to get subscribers:', error);
    return [];
  }
}

/**
 * Broadcast update to all subscribers of a resource
 */
export async function broadcastToSubscribers(
  resourceType: string,
  resourceId: string,
  updateData: any,
  apiGatewayEndpoint: string
): Promise<void> {
  const connectionIds = await getSubscribers(resourceType, resourceId);

  console.log(`Broadcasting to ${connectionIds.length} subscribers`);

  const apiGatewayClient = new ApiGatewayManagementApiClient({
    endpoint: apiGatewayEndpoint,
    region: process.env.AWS_REGION || 'us-east-1',
  });

  const message = {
    type: 'resource_update',
    resourceType,
    resourceId,
    data: updateData,
    timestamp: new Date().toISOString(),
  };

  const promises = connectionIds.map(async (connectionId) => {
    try {
      await apiGatewayClient.send(
        new PostToConnectionCommand({
          ConnectionId: connectionId,
          Data: Buffer.from(JSON.stringify(message)),
        })
      );
      console.log(`Update sent to connection: ${connectionId}`);
    } catch (error: any) {
      if (error.statusCode === 410) {
        console.log(`Stale connection detected: ${connectionId}`);
        // Connection is stale, remove it
        try {
          await docClient.send(
            new DeleteCommand({
              TableName: CONNECTIONS_TABLE,
              Key: { connectionId },
            })
          );
        } catch (e) {
          console.error('Failed to remove stale connection:', e);
        }
      } else {
        console.error(`Failed to send to ${connectionId}:`, error);
      }
    }
  });

  await Promise.allSettled(promises);
}
