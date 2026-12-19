"use strict";
const http = require("node:http");
const crypto = require("node:crypto");
const { WebSocketServer, WebSocket } = require("ws");
const PREFIX = "TGR";
const ALPHABET = "23456789ABCDEFGHJKLMNPQRSTUVWXYZ";
const ROOM_CODE_LENGTH = 6;
const MAX_PAYLOAD = 16 * 1024;
const MAX_ROOMS = 5000;
const MAX_MESSAGES_PER_MINUTE = 40;
const SIGNAL_TYPES = new Set(["offer", "answer", "ice_candidate"]);

function normalizeRoomCode(raw) {
  const value = String(raw || "").trim().toUpperCase().replace(/[\s-]/g, "").replace(/^TGR/, "");
  if (value.length !== ROOM_CODE_LENGTH) return "";
  for (const char of value) if (!ALPHABET.includes(char)) return "";
  return PREFIX + "-" + value;
}
function createRoomCode(existing) {
  for (let attempt = 0; attempt < 100; attempt++) {
    const bytes = crypto.randomBytes(ROOM_CODE_LENGTH);
    let suffix = "";
    for (const byte of bytes) suffix += ALPHABET[byte % ALPHABET.length];
    const code = PREFIX + "-" + suffix;
    if (!existing.has(code)) return code;
  }
  throw new Error("Room code allocation exhausted");
}
function send(ws, payload) {
  if (ws && ws.readyState === WebSocket.OPEN) ws.send(JSON.stringify(payload));
}
function createSignalingServer(options = {}) {
  const rooms = new Map();
  const rate = new Map();
  const messageRate = new Map();
  const ttlDefault = options.roomTtlSeconds || 60;
  const now = options.now || Date.now;
  const server = http.createServer((req, res) => {
    if (req.url === "/healthz") {
      res.writeHead(200, { "content-type": "application/json" });
      res.end(JSON.stringify({ ok: true, service: "tiger-football-room-signaling", rooms: rooms.size }));
      return;
    }
    res.writeHead(404); res.end("Not found");
  });
  const wss = new WebSocketServer({ noServer: true, maxPayload: MAX_PAYLOAD });
  server.on("upgrade", (req, socket, head) => {
    if (req.url !== "/signal") {
      socket.write("HTTP/1.1 404 Not Found\r\n\r\n"); socket.destroy(); return;
    }
    wss.handleUpgrade(req, socket, head, ws => wss.emit("connection", ws, req));
  });
  function removePeer(room, role, notify) {
    const peer = room[role];
    if (!peer) return;
    room[role] = null;
    if (notify) send(room[role === "host" ? "guest" : "host"], { type: "peer_left" });
    if (role === "host") {
      if (room.guest) send(room.guest, { type: "room_expired", message: "Room host disconnected." });
      rooms.delete(room.code);
    } else if (room.host) {
      // Keep a live match room while both peers are connected. Once the guest leaves,
      // give the host a short window to invite a replacement before expiring the room.
      room.expiresAt = now() + room.ttlSeconds * 1000;
    }
    if (peer._room === room) { peer._room = null; peer._role = null; }
  }
  function cleanupExpired() {
    const timestamp = now();
    for (const room of rooms.values()) {
      if (timestamp >= room.expiresAt) {
        send(room.host, { type: "room_expired" }); send(room.guest, { type: "room_expired" });
        for (const peer of [room.host, room.guest]) {
          if (peer) { peer._room = null; peer._role = null; }
        }
        rooms.delete(room.code);
      }
    }
  }
  const expiryTimer = setInterval(cleanupExpired, 5000);
  expiryTimer.unref?.();
  wss.on("connection", (ws, req) => {
    const forwarded = String(req.headers["x-forwarded-for"] || "").split(",")[0].trim();
    const ip = forwarded || req.socket.remoteAddress || "unknown";
    ws._room = null; ws._role = null;
    const limit = rate.get(ip) || { start: now(), count: 0 };
    if (now() - limit.start >= 60000) { limit.start = now(); limit.count = 0; }
    limit.count++; rate.set(ip, limit);
    if (limit.count > MAX_MESSAGES_PER_MINUTE) {
      send(ws, { type: "error", message: "Connection rate limit exceeded." });
      ws.close(1008, "rate limited"); return;
    }
    ws.on("message", raw => {
      const messageLimit = messageRate.get(ip) || { start: now(), count: 0 };
      if (now() - messageLimit.start >= 60000) { messageLimit.start = now(); messageLimit.count = 0; }
      messageLimit.count++;
      messageRate.set(ip, messageLimit);
      if (messageLimit.count > MAX_MESSAGES_PER_MINUTE) {
        send(ws, { type: "error", message: "Message rate limit exceeded." });
        ws.close(1008, "message rate limited");
        return;
      }
      if (raw.length > MAX_PAYLOAD) { ws.close(1009, "message too large"); return; }
      let msg;
      try { msg = JSON.parse(raw.toString()); } catch { send(ws, { type: "error", message: "Invalid JSON." }); return; }
      if (!msg || typeof msg !== "object" || Array.isArray(msg) || typeof msg.type !== "string") {
        send(ws, { type: "error", message: "Invalid message envelope." }); return;
      }
      if (msg.type === "create_room") {
        if (ws._room) { send(ws, { type: "error", message: "Already assigned to a room." }); return; }
        if (rooms.size >= MAX_ROOMS) { send(ws, { type: "error", message: "Room capacity reached." }); return; }
        let code;
        try { code = createRoomCode(rooms); } catch { send(ws, { type: "error", message: "Could not allocate a room." }); return; }
        const ttl = Math.max(30, Math.min(120, Number(msg.ttl_seconds) || ttlDefault));
        const token = crypto.randomBytes(24).toString("base64url");
        const room = { code, host: ws, guest: null, hostToken: token, guestToken: "", ttlSeconds: ttl, expiresAt: now() + ttl * 1000 };
        ws._room = room; ws._role = "host"; rooms.set(code, room);
        send(ws, { type: "room_created", room_code: code, room_token: token, expires_in: ttl }); return;
      }
      if (msg.type === "join_room") {
        if (ws._room) { send(ws, { type: "error", message: "Already assigned to a room." }); return; }
        const code = normalizeRoomCode(msg.room_code);
        const room = rooms.get(code);
        if (!room || now() >= room.expiresAt) { send(ws, { type: "room_expired", message: "Room not found or expired." }); return; }
        if (room.guest) { send(ws, { type: "room_full", message: "Room already has two players." }); return; }
        const token = crypto.randomBytes(24).toString("base64url");
        room.guest = ws; room.guestToken = token; ws._room = room; ws._role = "guest";
        // The matchmaking TTL is for an unjoined lobby, not the duration of a football match.
        room.expiresAt = Number.MAX_SAFE_INTEGER;
        send(ws, { type: "room_joined", room_code: code, room_token: token, expires_in: Math.max(0, Math.floor((room.expiresAt - now()) / 1000)) });
        send(room.host, { type: "peer_joined" }); return;
      }
      const room = ws._room;
      if (!room || !msg.room_code || normalizeRoomCode(msg.room_code) !== room.code) {
        send(ws, { type: "error", message: "Not assigned to this room." }); return;
      }
      const expectedToken = ws._role === "host" ? room.hostToken : room.guestToken;
      if (!expectedToken || typeof msg.room_token !== "string" || msg.room_token !== expectedToken) {
        send(ws, { type: "error", message: "Invalid room session token." }); return;
      }
      if (msg.type === "leave_room") {
        removePeer(room, ws._role, true); send(ws, { type: "left_room" }); return;
      }
      if (!SIGNAL_TYPES.has(msg.type)) { send(ws, { type: "error", message: "Unsupported signaling message type." }); return; }
      const recipient = ws._role === "host" ? room.guest : room.host;
      if (!recipient) { send(ws, { type: "error", message: "Opponent is not connected." }); return; }
      let forwarded;
      if (msg.type === "offer" || msg.type === "answer") {
        if (typeof msg.sdp !== "string" || msg.sdp.length > 12000) { send(ws, { type: "error", message: "Invalid SDP payload." }); return; }
        forwarded = { type: msg.type, sdp: msg.sdp };
      } else {
        if (typeof msg.media !== "string" || msg.media.length > 128 ||
            typeof msg.candidate !== "string" || msg.candidate.length > 4096 ||
            !Number.isInteger(msg.index) || msg.index < 0 || msg.index > 32) {
          send(ws, { type: "error", message: "Invalid ICE candidate payload." }); return;
        }
        forwarded = { type: "ice_candidate", media: msg.media, index: msg.index, candidate: msg.candidate };
      }
      send(recipient, forwarded);
    });
    ws.on("close", () => { if (ws._room) removePeer(ws._room, ws._role, true); });
  });
  return {
    server, wss, rooms,
    listen(port = 0, host = "127.0.0.1") {
      return new Promise(resolve => server.listen(port, host, () => resolve(server.address())));
    },
    close() {
      clearInterval(expiryTimer);
      for (const ws of wss.clients) ws.close(1001, "service shutting down");
      return new Promise(resolve => server.close(() => resolve()));
    }
  };
}
if (require.main === module) {
  const app = createSignalingServer();
  const port = Number(process.env.PORT || 8080);
  app.listen(port, "0.0.0.0").then(() => process.stdout.write("TIGER FOOTBALL signaling service listening on port " + port + "\n"));
  const shutdown = () => app.close().finally(() => process.exit(0));
  process.on("SIGTERM", shutdown); process.on("SIGINT", shutdown);
}
module.exports = { createSignalingServer, normalizeRoomCode, createRoomCode };
