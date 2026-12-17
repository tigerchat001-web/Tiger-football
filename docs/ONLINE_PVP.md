# TIGER FOOTBALL — Room-based Internet PvP

## Product decision
Online PvP uses **room codes and peer-to-peer gameplay**, not a dedicated authoritative game server.

- Phone A creates a room and receives a short code such as TGR-7K2P9M.
- Phone B enters that code and joins the room from another internet connection.
- The phones establish a WebRTC peer connection. Match inputs and gameplay snapshots travel directly between the two phones whenever NAT traversal permits.
- The room/signaling service is only a rendezvous service: it stores a temporary room, exchanges WebRTC offer/answer and ICE candidates, and expires abandoned rooms. It must not simulate football, own the ball, calculate goals, or host the match.
- STUN assists public-address discovery. TURN is a fallback relay for restrictive NAT/mobile networks; when TURN is used, it relays packets but does not run game logic.

A room code alone cannot connect two phones across the public internet. A reachable signaling endpoint and ICE configuration are required. The Godot-side WSS/WebRTC peer adapter is now present, but there is no configured/hosted signaling provider in this repository yet, so internet rooms are not playable until a compatible service is connected and tested.

## Transport direction
- Replace direct public-IP/UDP-port joining as the default internet flow with Godot WebRTC.
- Keep ENet available only as an optional LAN/debug transport; it is not the room-code internet flow.
- Use a two-peer WebRTC mesh for the first release: one host phone and one joining phone.
- The host phone runs the authoritative local match simulation. The joining phone sends validated input intent; the host sends compact state snapshots. This is peer-hosted authority, not a dedicated game server.
- Do not trust client-submitted goals, scores, ball state, player transforms, clock, or team assignment.

## Room service contract (signaling only)
The future signaling adapter must use WSS and support:
1. create_room — allocate a unique, expiring room code and return a room/session token.
2. join_room — validate the code and reserve the single guest slot.
3. offer, answer, and ice_candidate — forward WebRTC negotiation messages only to the other peer in that room.
4. peer_ready and leave_room — announce connection state and release the slot.
5. Expiry, rate limits, code entropy, room capacity, payload-size limits, and short-lived session credentials.

The signaling service must never accept or broadcast gameplay authority such as goals, scores, ball transforms, or match outcomes.

## Godot implementation status
- scripts/network/room_code.gd normalizes and validates the public room-code format. It deliberately does not generate fake locally valid rooms.
- scripts/network/online_session.gd and online_match_bridge.gd remain the existing ENet/LAN transport and match bridge foundation.
- scripts/network/online_room_peer.gd provides the configurable WSS signaling client, WebRTC offer/answer and ICE exchange, and bounded direct gameplay data channel. It requires a valid WSS endpoint and room token.
- services/room-signaling contains a Node.js rendezvous service with random room codes, peer tokens, one guest slot, expiry, payload limits, rate limits, and health endpoint. It forwards WebRTC negotiation only and rejects gameplay messages.
- scenes/ui/online_room_lobby.tscn provides reusable create/join/copy/leave controls. Its endpoint must be configured before public rooms can work.
- scripts/network/online_room_match_bridge.gd now sends bounded guest input-intent packets over the WebRTC data channel and sends host-authoritative player/ball snapshots back to the guest. Input sequence, movement magnitude, button mask, and packet shape are validated. This is an initial 20 Hz snapshot / 30 Hz input bridge without interpolation or lag compensation.
- TURN credentials/fallback validation, reconnect handling, main-menu integration, public deployment, and Android two-device tests remain outstanding.
- No live room provider or endpoint is configured. Do not advertise room-code matchmaking as working until the complete flow is connected and tested on two Android devices using separate internet connections.

## Security and abuse controls
- Room codes are invite locators, not passwords or proof of identity.
- Use high-entropy random codes, short expiry, one guest slot, per-IP/device rate limits, and unguessable short-lived room tokens.
- Validate every signaling message type, sender role, peer identity, payload size, and negotiation state.
- Host authority is still vulnerable to a cheating host in this peer-hosted design. Ranked play, tournaments, and valuable progression require a stronger anti-cheat/trust model; do not imply peer-hosted matches are cheat-proof.

## Acceptance tests before release
- Room create returns a unique code; invalid, expired, full, and already-used rooms are rejected.
- Guest joins by code without entering an IP address or UDP port.
- WebRTC offer/answer/ICE completes across two unrelated mobile networks.
- Both devices exchange gameplay traffic peer-to-peer; signaling logs contain negotiation only, not match-state traffic.
- Test restrictive NAT with TURN fallback, packet loss, latency, app background/resume, host disconnect, guest disconnect, and room expiry.
- Complete a full match with synchronized score, clock, goals, and result on two real Android phones.

- The project main scene now exposes an Online PvP menu entry that opens the room-code lobby and returns to the menu. The WSS URL is read from the project setting `tiger_football/online/signaling_url`; it is intentionally empty until a real secure endpoint is deployed.
- CI reports that no default WebRTC extension is configured in its headless Godot runtime. The Godot WebRTC API scripts can parse, but a compatible WebRTC native extension/plugin must be packaged and verified for the actual Android export before peer connections can work on phones.


- A temporary `scenes/match/online_network_test_match.tscn` greybox now instantiates two player controllers, the ball body, virtual HUD, and `TigerOnlineRoomMatchBridge`. The main scene opens this test match on the WebRTC data-channel-ready signal and keeps the room peer alive outside the match scene. The capsule/sphere/box visuals are network-test placeholders only and do not satisfy the production asset requirements.
- `TigerOnlineRoomMatchBridge.bind_match()` supports runtime binding to the persistent room peer and the match's player/ball nodes. Automated tests verify the test scene and binding path.
- [Godot 4.8 + signaling validation run #338](https://github.com/tigerchat001-web/Tiger-football/actions/runs/50113582602) passed, including main scene launch, match tests, room lobby navigation, test-match scene binding, and Node signaling tests.


- The bridge now rejects duplicate, zero, and out-of-order host snapshots using a monotonic sequence guard, and rejects non-finite player rotations. The active greybox displays a connection-lost warning when its peer disconnects.
- [Latest Godot 4.8 + signaling CI run #355](https://github.com/tigerchat001-web/Tiger-football/actions/runs/50113999613) passed, including the additional snapshot ordering and connection-loss regression tests.

## WebRTC native extension dependency

The official `godotengine/webrtc-native` release `1.2.2-stable` states compatibility with Godot 4.3+ and provides Android ARM64 release/debug libraries. Its release asset SHA-256 is:

`98e9446921740d995bd9ca1be48798dc3c2ceed51e044a25ce18b3cff11f56e5`

Install the `godot-extension-webrtc_native.zip` from the [official 1.2.2-stable release](https://github.com/godotengine/webrtc-native/releases/tag/1.2.2-stable) by extracting it into the Godot project root. The expected addon path is `addons/webrtc_native/webrtc_native.gdextension`, with Android ARM64 library `addons/webrtc_native/lib/libwebrtc_native.android.template_release.arm64.so`. Keep this generated third-party binary folder out of Git; `.gitignore` excludes it.

The CI runner returned HTTP 404 for both the release-download URL and the GitHub release-asset API URL, so the binary is **not** currently installed or verified in CI. Do not treat the Android WebRTC dependency as completed until the official asset can be downloaded, checksum-verified, loaded by Godot 4.8, and included in an Android export.


## Reproducible source-build path (in progress)
Because the release ZIP download returned HTTP 404 in the project runner, the repository now includes `.github/workflows/webrtc-native-build.yml`. It checks out the official `godotengine/webrtc-native` `1.2.2-stable` source with its pinned submodules, then builds the Android ARM64 release library and a Linux x86_64 release library using SCons. Successful outputs are uploaded as separate GitHub Actions artifacts.

Build workflow: https://github.com/tigerchat001-web/Tiger-football/actions/workflows/webrtc-native-build.yml

This workflow is a build pipeline only. Its existence does not mean the native library has built, been installed in this game, loaded by Godot, or passed Android export. The artifact must be downloaded, inspected, installed into the ignored `addons/webrtc_native/` folder, and validated by a Godot 4.8 runtime and Android ARM64 export before this dependency can be marked complete.


- [Godot 4.8 PR validation run #380](https://github.com/tigerchat001-web/Tiger-football/actions/runs/50118093953) passed on the commit that introduced the reproducible source-build workflow. It confirms the game project, match tests, room transport tests, and Node signaling tests remain green; it does not build or load the native extension.

## Native extension build verification update (2026-12-17)

- Source-build workflow run [#50118465422](https://github.com/tigerchat001-web/Tiger-football/actions/runs/50118465422) completed successfully for both Android ARM64 and Linux x86_64 release targets. The workflow verified the expected `.gdextension` descriptor and shared libraries, then uploaded both artifacts. Android artifact SHA-256: `54f95bd1e80b20b0e426cefc681309e577f55c2ffdba726079bf7b516f29ebd7`.
- A follow-up workflow now builds both `template_debug` and `template_release` libraries for Android ARM64 and Linux x86_64. It verifies all four libraries, downloads the artifacts, and commits the native addon into the development branch so Godot can load the host-platform debug library and Android export can package the release library.
- The follow-up run is still in progress. Do not claim the addon is installed until the install job commits it and the resulting branch tree contains the expected files.
- The Godot 4.8 validation on commit `1b0f70ff63388eab8658c7069fed4c4bd716fcd3` passed project import, main-scene launch, match regression, online PvP regression, and Node signaling tests. This validation ran before the native addon was installed.
- Still not verified: native extension loading in Godot 4.8, Android ARM64 export/install, live WSS signaling deployment, STUN/TURN connectivity, and a complete match between two physical Android phones on separate internet connections.

## Live signaling deployment update (2026-12-17)

- A public signaling-only service has been deployed from this repository's `development/godot-4.8-foundation` branch to Render's Singapore region on the **Free** plan.
- Public base URL: https://tiger-football-room-signaling.onrender.com
- WebSocket signaling URL: `wss://tiger-football-room-signaling.onrender.com/signal`
- Health check: `/healthz`; Render reports the first deployment as **live** after a successful build and startup.
- `project.godot` now sets `tiger_football/online/signaling_url` to this WSS endpoint. Render auto-deploy is enabled for future commits on the development branch.
- Free services can sleep when idle and may have a cold-start delay. The signaling service only coordinates WebRTC negotiation; it does not relay gameplay packets or host matches.
- Still outstanding: live two-phone room creation/join and WebRTC negotiation, TURN fallback for restrictive mobile NAT, Android ARM64 extension load/export, and a complete match over two separate mobile internet connections. Do not advertise online PvP as release-ready until those acceptance tests pass.
