import { APIGatewayProxyEvent, APIGatewayProxyResult } from 'aws-lambda';
import { DynamoDBClient } from '@aws-sdk/client-dynamodb';
import { DynamoDBDocumentClient, DeleteCommand, GetCommand } from '@aws-sdk/lib-dynamodb';

const dynamoClient = new DynamoDBClient({ region: process.env.AWS_REGION || 'us-east-1' });
const docClient = DynamoDBDocumentClient.from(dynamoClient);

const CONNECTIONS_TABLE = process.env.CONNECTIONS_TABLE || 'websocket-connections';
const SUBSCRIPTIONS_TABLE = process.env.SUBSCRIPTIONS_TABLE || 'websocket-subscriptions';

/**
 * Remove user subscriptions when disconnecting
 */
async function removeSubscriptions(connectionId: string): Promise<void> {
  try {
    // Get connection info to find subscriptions
    const getParams = {
      TableName: CONNECTIONS_TABLE,
      Key: { connectionId },
    };

    const result = await docClient.send(new GetCommand(getParams));

    if (result.Item && result.Item.subscriptions) {
      const subscriptions = result.Item.subscriptions as string[];

      console.log(`Removing ${subscriptions.length} subscriptions for connection ${connectionId}`);

      // Remove subscription entries
      for (const resourceId of subscriptions) {
        const deleteSubParams = {
          TableName: SUBSCRIPTIONS_TABLE,
          Key: {
            resourceId,
            connectionId,
          },
        };

        try {
          await docClient.send(new DeleteCommand(deleteSubParams));
          console.log(`Removed subscription: ${resourceId}`);
        } catch (error) {
          console.error(`Failed to remove subscription ${resourceId}:`, error);
          // Continue with other subscriptions even if one fails
        }
      }
    }
  } catch (error) {
    console.error('Failed to remove subscriptions:', error);
    // Don't throw - we still want to remove the connection
  }
}

/**
 * Delete WebSocket connection from DynamoDB
 */
async function deleteConnection(connectionId: string): Promise<void> {
  const params = {
    TableName: CONNECTIONS_TABLE,
    Key: { connectionId },
  };

  try {
    await docClient.send(new DeleteCommand(params));
    console.log('Connection deleted:', connectionId);
  } catch (error) {
    console.error('Failed to delete connection:', error);
    throw error;
  }
}

/**
 * WebSocket $disconnect handler
 * Handles WebSocket disconnections and cleans up connection data
 */
export async function handler(event: APIGatewayProxyEvent): Promise<APIGatewayProxyResult> {
  console.log('WebSocket disconnect event:', JSON.stringify(event, null, 2));

  const connectionId = event.requestContext.connectionId;

  if (!connectionId) {
    console.error('No connection ID found');
    return {
      statusCode: 500,
      body: JSON.stringify({ message: 'Internal server error' }),
    };
  }

  try {
    console.log('Disconnecting connection:', connectionId);

    // Remove all subscriptions first
    await removeSubscriptions(connectionId);

    // Delete the connection record
    await deleteConnection(connectionId);

    console.log('Disconnection cleanup completed successfully');

    return {
      statusCode: 200,
      body: JSON.stringify({ message: 'Disconnected successfully' }),
    };
  } catch (error) {
    console.error('Disconnect error:', error);

    return {
      statusCode: 500,
      body: JSON.stringify({ message: 'Failed to disconnect cleanly' }),
    };
  }
}

/**
 * Check if a connection is still active (utility function)
 */
export async function isConnectionActive(connectionId: string): Promise<boolean> {
  try {
    const params = {
      TableName: CONNECTIONS_TABLE,
      Key: { connectionId },
    };

    const result = await docClient.send(new GetCommand(params));
    return !!result.Item;
  } catch (error) {
    console.error('Failed to check connection status:', error);
    return false;
  }
}

/**
 * Force disconnect a connection (utility function for admin operations)
 */
export async function forceDisconnect(
  connectionId: string,
  apiGatewayManagementApi: any
): Promise<void> {
  try {
    // Try to send a disconnect message
    try {
      await apiGatewayManagementApi
        .postToConnection({
          ConnectionId: connectionId,
          Data: JSON.stringify({
            type: 'disconnect',
            message: 'Connection terminated by server',
          }),
        })
        .promise();
    } catch (error) {
      console.log('Could not send disconnect message (connection may already be closed)');
    }

    // Clean up connection data
    await removeSubscriptions(connectionId);
    await deleteConnection(connectionId);

    console.log('Force disconnect completed for:', connectionId);
  } catch (error) {
    console.error('Force disconnect failed:', error);
    throw error;
  }
}
