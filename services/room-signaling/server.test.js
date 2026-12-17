"use strict";
const test = require("node:test");
const assert = require("node:assert/strict");
const WebSocket = require("ws");
const { createSignalingServer, normalizeRoomCode } = require("./server");
function nextMessage(ws) {
  return new Promise((resolve, reject) => {
    const timer = setTimeout(() => reject(new Error("Timed out waiting for signaling message")), 2500);
    ws.once("message", data => {
      clearTimeout(timer);
      try { resolve(JSON.parse(data.toString())); } catch (error) { reject(error); }
    });
    ws.once("error", error => { clearTimeout(timer); reject(error); });
  });
}
function connect(url) {
  return new Promise((resolve, reject) => {
    const ws = new WebSocket(url);
    ws.once("open", () => resolve(ws)); ws.once("error", reject);
  });
}
test("normalizes only valid room codes", () => {
  assert.equal(normalizeRoomCode("tgr-7k2p9m"), "TGR-7K2P9M");
  assert.equal(normalizeRoomCode("7K2P9M"), "TGR-7K2P9M");
  assert.equal(normalizeRoomCode("TGR-000000"), "");
  assert.equal(normalizeRoomCode("TGR-123"), "");
});
test("creates a two-player room and relays signaling only", async t => {
  const app = createSignalingServer({ roomTtlSeconds: 60 });
  const address = await app.listen();
  const url = "ws://127.0.0.1:" + address.port + "/signal";
  const host = await connect(url);
  const guest = await connect(url);
  t.after(async () => { host.close(); guest.close(); await app.close(); });
  host.send(JSON.stringify({ type: "create_room", ttl_seconds: 60 }));
  const created = await nextMessage(host);
  assert.equal(created.type, "room_created");
  assert.match(created.room_code, /^TGR-[23456789ABCDEFGHJKLMNPQRSTUVWXYZ]{6}$/);
  assert.ok(created.room_token);
  guest.send(JSON.stringify({ type: "join_room", room_code: created.room_code }));
  const joined = await nextMessage(guest);
  assert.equal(joined.type, "room_joined");
  assert.ok(joined.room_token);
  assert.equal(app.rooms.get(created.room_code).expiresAt, Number.MAX_SAFE_INTEGER, "active match rooms must not expire on the lobby TTL");
  assert.equal((await nextMessage(host)).type, "peer_joined");
  host.send(JSON.stringify({ type: "offer", room_code: created.room_code, room_token: created.room_token, sdp: "v=0\\r\\no=- test" }));
  assert.deepEqual(await nextMessage(guest), { type: "offer", sdp: "v=0\\r\\no=- test" });
  const third = await connect(url);
  t.after(() => third.close());
  third.send(JSON.stringify({ type: "join_room", room_code: created.room_code }));
  assert.equal((await nextMessage(third)).type, "room_full");
  guest.send(JSON.stringify({ type: "goal", room_code: created.room_code, room_token: joined.room_token, score: 99 }));
  assert.equal((await nextMessage(guest)).type, "error");
  guest.close();
  assert.equal((await nextMessage(host)).type, "peer_left");
  assert.ok(app.rooms.get(created.room_code).expiresAt < Number.MAX_SAFE_INTEGER, "empty room should return to a bounded expiry window");
});

test("health endpoint reports signaling service status", async t => {
  const app = createSignalingServer();
  const address = await app.listen();
  t.after(() => app.close());
  const response = await fetch("http://127.0.0.1:" + address.port + "/healthz");
  assert.equal(response.status, 200);
  const body = await response.json();
  assert.equal(body.ok, true);
  assert.equal(body.rooms, 0);
});
