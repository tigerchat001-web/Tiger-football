# TIGER FOOTBALL — Online PvP networking foundation

## Target
Two separate Android phones connect over Wi-Fi or the internet. The first device hosts the match; the second joins using the host's reachable IP address and UDP port. The current implementation uses Godot's ENet multiplayer transport.

## Implemented foundation
- `scripts/network/online_session.gd` provides host/join/leave lifecycle, connection signals, and a two-player session limit (host + one opponent).
- Host peer ID 1 owns the authoritative match simulation. The remote phone sends only bounded movement intent, a 16-bit action bitmask, and a monotonically increasing input sequence.
- The host rejects unknown peers, stale/replayed sequence numbers, excessive input frequency, and clamps movement magnitude/action bits.
- The host can publish compact state snapshots to clients.
- `scripts/network/online_match_bridge.gd` connects an existing two-team player/ball setup: remote input is applied to the away player on the host, and the host periodically publishes player/ball state to clients.
- `TigerPlayerController` now accepts validated network-intent movement and action bitmasks, including press/release edges for charged pass and shot controls.
- The host assigns peer 1 to `team_home` and the joining peer to `team_away`.

## Not implemented — do not advertise as playable online PvP yet
- No matchmaking, lobby code, invite flow, NAT traversal, relay, public dedicated server, accounts, ranked queue, or anti-cheat service.
- The bridge is reusable but no complete match scene exists yet to assign its exported player/ball references. Goal detection, match clock, score and result still need host-only wiring.
- Client-side interpolation, prediction/reconciliation, lag compensation, reconnect/resume, disconnect timeout, and secure session authentication remain outstanding. The current bridge applies snapshots directly and is not yet smooth under latency.
- The default UDP port is 24560. Hosting over the public internet may require router/firewall UDP forwarding or a relay; same-Wi-Fi testing is the first validation target.
- This code is a transport foundation, not proof that two phones can currently complete a match.

## Security and authority rules
1. Never accept client-submitted player transforms, ball velocity/possession, goals, clock, match result, or team assignment as truth.
2. Treat all input as untrusted. Validate sender identity, rate, sequence, numeric ranges, and allowed action bits on the host.
3. Keep match simulation and goal decisions on the host/server. Clients render snapshots and send intent.
4. Use a dedicated server/relay and authenticated matchmaking before public internet release.

## Validation still required
- Godot 4.8 import/parse and automated session unit tests.
- Two-device LAN host/join test, packet-loss/latency test, reconnect test, and Android export/device evidence.
- Internet test across separate networks only after relay/NAT traversal is provided.
