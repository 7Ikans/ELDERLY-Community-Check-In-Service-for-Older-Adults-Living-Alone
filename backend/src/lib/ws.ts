import http from 'http';
import { WebSocket, WebSocketServer } from 'ws';

interface TrackedClient {
  socket: WebSocket;
  channels: Set<string>;
}

const clients = new Set<TrackedClient>();
let wss: WebSocketServer | null = null;

function extractInitialChannels(urlPath: string | undefined): string[] {
  if (!urlPath) return [];
  const clean = urlPath.split('?')[0].replace(/^\/+/, '');
  const parts = clean.split('/').filter(Boolean);
  // Mendukung /rt/:rtId dan /elder/:elderId
  if (parts.length >= 2 && (parts[0] === 'rt' || parts[0] === 'elder')) {
    return [`${parts[0]}:${parts[1]}`];
  }
  return [];
}

export function initWebSocketServer(server: http.Server): WebSocketServer {
  if (wss) return wss;
  wss = new WebSocketServer({ server });

  wss.on('connection', (socket, req) => {
    const tracked: TrackedClient = {
      socket,
      channels: new Set(extractInitialChannels(req.url)),
    };
    clients.add(tracked);

    socket.on('message', (raw) => {
      try {
        const msg = JSON.parse(raw.toString()) as {
          action?: string;
          channel?: string;
        };
        if (msg.action === 'subscribe' && typeof msg.channel === 'string') {
          tracked.channels.add(msg.channel);
        }
      } catch {
        // Abaikan pesan non-JSON
      }
    });

    socket.on('close', () => {
      clients.delete(tracked);
    });
  });

  return wss;
}

export function broadcastEvent(
  payload: Record<string, unknown>,
  targetChannels?: string[],
): void {
  const serialized = JSON.stringify(payload);
  for (const client of clients) {
    if (client.socket.readyState !== WebSocket.OPEN) continue;

    if (
      targetChannels &&
      targetChannels.length > 0 &&
      client.channels.size > 0
    ) {
      const matches = targetChannels.some((ch) => client.channels.has(ch));
      if (!matches) continue;
    }

    client.socket.send(serialized);
  }
}
