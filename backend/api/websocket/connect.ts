import { APIGatewayProxyEvent, APIGatewayProxyResult } from 'aws-lambda';
import { DynamoDBClient } from '@aws-sdk/client-dynamodb';
import { DynamoDBDocumentClient, PutCommand } from '@aws-sdk/lib-dynamodb';
import * as jwt from 'jsonwebtoken';

const dynamoClient = new DynamoDBClient({ region: process.env.AWS_REGION || 'us-east-1' });
const docClient = DynamoDBDocumentClient.from(dynamoClient);

const CONNECTIONS_TABLE = process.env.CONNECTIONS_TABLE || 'websocket-connections';

interface JWTPayload {
  userId: string;
  email: string;
  role: string;
  organizationId?: string;
}

/**
 * Verify JWT token from query string parameters
 */
function verifyToken(token: string): JWTPayload {
  try {
    // In production, get this from environment or Secrets Manager
    const jwtSecret = process.env.JWT_SECRET || 'your-secret-key';
    const decoded = jwt.verify(token, jwtSecret, { algorithms: ['HS256'] }) as JWTPayload;
    return decoded;
  } catch (error) {
    console.error('Token verification failed:', error);
    throw new Error('Invalid token');
  }
}

/**
 * Store WebSocket connection in DynamoDB
 */
async function storeConnection(
  connectionId: string,
  userId: string,
  email: string,
  role: string,
  organizationId?: string
): Promise<void> {
  const ttl = Math.floor(Date.now() / 1000) + 7200; // 2 hour TTL

  const params = {
    TableName: CONNECTIONS_TABLE,
    Item: {
      connectionId,
      userId,
      email,
      role,
      organizationId,
      connectedAt: new Date().toISOString(),
      ttl,
      subscriptions: [], // Array of project/resource IDs user is subscribed to
    },
  };

  try {
    await docClient.send(new PutCommand(params));
    console.log('Connection stored:', connectionId);
  } catch (error) {
    console.error('Failed to store connection:', error);
    throw error;
  }
}

/**
 * WebSocket $connect handler
 * Handles new WebSocket connections and authenticates users
 */
export async function handler(event: APIGatewayProxyEvent): Promise<APIGatewayProxyResult> {
  console.log('WebSocket connect event:', JSON.stringify(event, null, 2));

  const connectionId = event.requestContext.connectionId;

  if (!connectionId) {
    console.error('No connection ID found');
    return {
      statusCode: 500,
      body: JSON.stringify({ message: 'Internal server error' }),
    };
  }

  try {
    // Extract token from query string parameters
    const token = event.queryStringParameters?.token;

    if (!token) {
      console.error('No authentication token provided');
      return {
        statusCode: 401,
        body: JSON.stringify({ message: 'Unauthorized: No token provided' }),
      };
    }

    // Verify the JWT token
    const payload = verifyToken(token);

    console.log('User authenticated:', {
      userId: payload.userId,
      email: payload.email,
      connectionId,
    });

    // Store connection in DynamoDB
    await storeConnection(
      connectionId,
      payload.userId,
      payload.email,
      payload.role,
      payload.organizationId
    );

    console.log('Connection established successfully for user:', payload.userId);

    return {
      statusCode: 200,
      body: JSON.stringify({
        message: 'Connected successfully',
        connectionId,
      }),
    };
  } catch (error) {
    console.error('Connection error:', error);

    // Determine error type and return appropriate status code
    if (error instanceof Error) {
      if (error.message.includes('Invalid token') || error.message.includes('jwt')) {
        return {
          statusCode: 401,
          body: JSON.stringify({ message: 'Unauthorized: Invalid token' }),
        };
      }
    }

    return {
      statusCode: 500,
      body: JSON.stringify({ message: 'Failed to connect' }),
    };
  }
}

/**
 * Get connection info (utility function for other handlers)
 */
export async function getConnectionInfo(connectionId: string): Promise<any> {
  const dynamoClient = new DynamoDBClient({ region: process.env.AWS_REGION || 'us-east-1' });
  const docClient = DynamoDBDocumentClient.from(dynamoClient);

  const { GetCommand } = await import('@aws-sdk/lib-dynamodb');

  const params = {
    TableName: CONNECTIONS_TABLE,
    Key: { connectionId },
  };

  try {
    const result = await docClient.send(new GetCommand(params));
    return result.Item;
  } catch (error) {
    console.error('Failed to get connection info:', error);
    throw error;
  }
}
