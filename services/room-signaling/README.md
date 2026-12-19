# TIGER FOOTBALL room signaling service

This is a small WebSocket rendezvous service for room-code matchmaking. It does **not** run Godot, simulate a match, own the ball, calculate scores, or relay gameplay snapshots. Once WebRTC is established, gameplay packets travel between the two phones through the WebRTC data channel.

## Local development

Requirements: Node.js 20 or newer.

```sh
cd services/room-signaling
npm install
npm test
npm start
```

The service listens on `PORT` (default `8080`). Health check: `GET /healthz`. WebSocket signaling endpoint: `/signal`.

For a local-only test, a client may connect to `ws://127.0.0.1:8080/signal`. The Android game intentionally requires `wss://` for internet rooms; terminate TLS at the hosting platform or reverse proxy.

## Deploy

Deploy this directory as a Node.js web service on a host that supports:
- Node.js 20+
- WebSocket upgrades and long-lived WSS connections
- TLS/HTTPS
- A persistent process (not a short-lived function)

Set the start command to `npm start`. Set `PORT` only if the platform does not inject it. Configure the Godot `TigerOnlineRoomPeer.signaling_url` to the deployed `wss://YOUR-HOST/signal` endpoint.

A free tier may sleep, impose connection limits, or change its terms. Verify current platform limits before relying on it for live matches; a sleeping service can make room creation/joining unavailable until it wakes.

## Protocol

Client messages:
- `create_room` with optional `ttl_seconds`
- `join_room` with `room_code`
- `offer`, `answer`, and `ice_candidate` with the room token
- `leave_room` with the room token

The service issues six-character room codes and independent, random session tokens for each peer. Rooms have one host and one guest and expire automatically. Only WebRTC negotiation messages are forwarded. Unsupported gameplay message types are rejected.

## Security and operational limits

- WSS is required for public deployment; plain WS is suitable only for local development.
- Message payloads, SDP size, room count, room lifetime, and per-IP connection/message rates are bounded.
- Room codes are invite locators, not authentication. Session tokens authorize signaling within a room.
- The in-memory room registry is intentionally ephemeral. Restarting the process drops all rooms; no match or player data is stored.
- This first version is a single-process service. Do not run multiple replicas without shared room state or sticky routing.
- Add TURN credentials to the game configuration for networks where direct ICE connectivity fails. TURN relays encrypted WebRTC packets; it does not simulate gameplay.
- Host-phone authority is not cheat-proof and is unsuitable for ranked/tournament integrity without a stronger trust model.

## Current status

The service source and automated tests are in the repository. It has not been deployed to a public WSS endpoint, connected to the Godot project configuration, or verified between two physical Android phones.
