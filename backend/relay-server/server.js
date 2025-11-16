/**
 * WebSocket Relay Server for OpenAI Realtime API
 *
 * This server acts as a secure proxy between iOS clients and OpenAI's Realtime API.
 * - iOS app connects to this server via WebSocket
 * - Server maintains persistent connections to OpenAI
 * - Relays messages bidirectionally
 * - Keeps OpenAI API key secure (never exposed to client)
 */

const WebSocket = require('ws');
const http = require('http');

const PORT = process.env.PORT || 8080;
const OPENAI_API_KEY = process.env.OPENAI_API_KEY;

if (!OPENAI_API_KEY) {
  console.error('❌ OPENAI_API_KEY environment variable is required');
  process.exit(1);
}

// Create HTTP server
const server = http.createServer((req, res) => {
  if (req.url === '/health') {
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ status: 'healthy', timestamp: new Date().toISOString() }));
  } else {
    res.writeHead(404);
    res.end('Not Found');
  }
});

// Create WebSocket server for client connections
const wss = new WebSocket.Server({ server });

// Store active connections: Map<clientWebSocket, openaiWebSocket>
const connections = new Map();

wss.on('connection', (clientWs, req) => {
  const clientId = Math.random().toString(36).substring(7);
  console.log(`🔌 Client connected: ${clientId} from ${req.socket.remoteAddress}`);

  let openaiWs = null;
  let messageQueue = [];
  let isSessionConfigured = false;

  // Handle messages from iOS client
  clientWs.on('message', async (data) => {
    try {
      const message = JSON.parse(data.toString());
      console.log(`📥 Client ${clientId} message:`, message.type || 'unknown');

      // Log message details for debugging
      if (message.type) {
        console.log(`   Message details: ${JSON.stringify(message).substring(0, 200)}${JSON.stringify(message).length > 200 ? '...' : ''}`);
      }

      // Create OpenAI connection on first message if not exists
      if (!openaiWs || openaiWs.readyState !== WebSocket.OPEN) {
        const openaiUrl = 'wss://api.openai.com/v1/realtime?model=gpt-realtime';
        console.log(`🔗 Creating OpenAI connection for client ${clientId}`);
        console.log(`🌐 Connecting to: ${openaiUrl}`);
        console.log(`🔑 Using API key: ${OPENAI_API_KEY.substring(0, 20)}...${OPENAI_API_KEY.substring(OPENAI_API_KEY.length - 4)}`);

        openaiWs = new WebSocket(
          openaiUrl,
          {
            headers: {
              'Authorization': `Bearer ${OPENAI_API_KEY}`,
              'OpenAI-Beta': 'realtime=v1',
            },
          }
        );

        connections.set(clientWs, openaiWs);
        isSessionConfigured = false;
        messageQueue = [];

        // Handle OpenAI connection open
        openaiWs.on('open', () => {
          console.log(`✅ OpenAI connected for client ${clientId}`);
        });

        // Forward OpenAI messages to client
        openaiWs.on('message', (openaiData) => {
          try {
            const openaiMessage = JSON.parse(openaiData.toString());
            console.log(`📤 OpenAI → Client ${clientId}:`, openaiMessage.type || 'unknown');

            // Log error details if it's an error message
            if (openaiMessage.type === 'error') {
              console.error(`❌ OpenAI Error for client ${clientId}:`);
              console.error(`   Error type: ${openaiMessage.error?.type || 'N/A'}`);
              console.error(`   Error code: ${openaiMessage.error?.code || 'N/A'}`);
              console.error(`   Error message: ${openaiMessage.error?.message || 'N/A'}`);
              console.error(`   Error param: ${openaiMessage.error?.param || 'N/A'}`);
              console.error(`   Event ID: ${openaiMessage.error?.event_id || openaiMessage.event_id || 'N/A'}`);
              console.error(`   Full error object:`, JSON.stringify(openaiMessage.error, null, 2));
            } else {
              // Log other message types with their details
              console.log(`   Message preview: ${JSON.stringify(openaiMessage).substring(0, 150)}${JSON.stringify(openaiMessage).length > 150 ? '...' : ''}`);
            }

            if (clientWs.readyState === WebSocket.OPEN) {
              clientWs.send(openaiData);
            }
          } catch (error) {
            console.error(`❌ Error forwarding OpenAI message to client ${clientId}:`, error);
          }
        });

        // Handle OpenAI errors
        openaiWs.on('error', (error) => {
          console.error(`❌ OpenAI WebSocket error for client ${clientId}:`);
          console.error(`   Error type: ${error.constructor.name}`);
          console.error(`   Error message: ${error.message}`);
          console.error(`   Error code: ${error.code || 'N/A'}`);
          console.error(`   Full error:`, JSON.stringify(error, Object.getOwnPropertyNames(error), 2));

          if (clientWs.readyState === WebSocket.OPEN) {
            clientWs.send(JSON.stringify({
              type: 'error',
              error: { message: 'OpenAI connection error', details: error.message }
            }));
          }
        });

        // Handle OpenAI close
        openaiWs.on('close', (code, reason) => {
          console.log(`🔌 OpenAI disconnected for client ${clientId}`);
          console.log(`   Close code: ${code}`);
          console.log(`   Close reason: ${reason || 'No reason provided'}`);
          connections.delete(clientWs);
        });
      }

      // Wait for OpenAI connection to be ready, then forward the message
      if (openaiWs.readyState === WebSocket.CONNECTING) {
        openaiWs.once('open', () => {
          if (openaiWs.readyState === WebSocket.OPEN) {
            openaiWs.send(data);
            console.log(`📨 Forwarded queued message to OpenAI for client ${clientId}`);
          }
        });
      } else if (openaiWs.readyState === WebSocket.OPEN) {
        openaiWs.send(data);
        console.log(`📨 Forwarded message to OpenAI for client ${clientId}`);
      }

    } catch (error) {
      console.error(`❌ Error processing client ${clientId} message:`, error);
      if (clientWs.readyState === WebSocket.OPEN) {
        clientWs.send(JSON.stringify({
          type: 'error',
          error: { message: 'Failed to process message' }
        }));
      }
    }
  });

  // Handle client disconnect
  clientWs.on('close', () => {
    console.log(`🔌 Client disconnected: ${clientId}`);

    // Close OpenAI connection
    if (openaiWs && openaiWs.readyState === WebSocket.OPEN) {
      openaiWs.close();
    }

    connections.delete(clientWs);
  });

  // Handle client errors
  clientWs.on('error', (error) => {
    console.error(`❌ Client ${clientId} WebSocket error:`, error.message);
  });

  // Send welcome message
  if (clientWs.readyState === WebSocket.OPEN) {
    clientWs.send(JSON.stringify({
      type: 'connection',
      status: 'connected',
      message: 'Connected to OpenAI Realtime API relay server'
    }));
  }
});

// Start server
server.listen(PORT, () => {
  console.log(`🚀 WebSocket Relay Server running on port ${PORT}`);
  console.log(`📡 Health check: http://localhost:${PORT}/health`);
  console.log(`🔐 OpenAI API key configured: ${OPENAI_API_KEY.substring(0, 10)}...`);
});

// Graceful shutdown
process.on('SIGTERM', () => {
  console.log('📴 SIGTERM received, closing server...');

  // Close all connections
  connections.forEach((openaiWs, clientWs) => {
    if (clientWs.readyState === WebSocket.OPEN) {
      clientWs.close();
    }
    if (openaiWs.readyState === WebSocket.OPEN) {
      openaiWs.close();
    }
  });

  wss.close(() => {
    server.close(() => {
      console.log('✅ Server closed');
      process.exit(0);
    });
  });
});
