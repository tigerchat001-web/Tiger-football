# TIGER FOOTBALL — Production Roadmap

## Product direction
Build a realistic, 3D, eFootball-inspired football game for Android in landscape orientation, using **Godot 4.8** as the game engine. This is an original project: do not copy eFootball branding, proprietary assets, team marks, player likenesses, UI, or copyrighted audio.

## Non-negotiable asset rule
- No procedural 3D model generation for production visuals.
- Do not present primitive meshes, boxes, capsules, or generated geometry as finished player, stadium, vehicle, equipment, or environment models.
- Production visual assets must be individually authored 3D mesh assets (prefer GLB/glTF) or carefully assembled scenes built from authored meshes. Import and configure them in Godot.
- Godot is the runtime, scene, material, animation, physics, UI, and integration environment. Its primitive meshes remain acceptable for collision shapes, physics helpers, greyboxing, and temporary tests only.
- The owner has specified a Godot-only authoring workflow. Build and manage assets inside Godot 4.8 using its editor, mesh resources, and project-specific editor tools; do not switch to Blender or another external DCC without renewed permission.
- Godot is not a full sculpting/retopology suite. If a required high-detail organic model cannot be authored to the agreed quality with the available in-engine tools, record that capability gap honestly and request a decision; never disguise a primitive/procedural stand-in as a finished model.

## Current verified baseline
- Repository: `tigerchat001-web/Tiger-football`
- Main branch contains the initial README.
- Foundation work is on `development/godot-4.8-foundation`, proposed in Draft PR #1.
- The current foundation scene is a technical greybox, not a production-ready football pitch or asset set.
- Godot 4.8 project import, main-scene headless launch, match lifecycle, ball impulse/reset, and player-ball range regression tests passed in GitHub Actions for commit `77081f084ceca57fe9153cfc9d109067b745a791`.
- The player controller and ball physics scripts now include speed-responsive dribbling, forward teammate pass assistance, power/finesse/chip shot profiles, and team-aware tackling with cooldown. Goalkeeper catch/parry response has been implemented and passed Godot 4.8.0 CI run #81. This does not prove a playable 3D match or production asset quality. Player/ball scenes with reviewed authored meshes, animations, mobile controls, Android export, and device performance remain unverified.

## Milestones

### M0 — Project governance and reproducible baseline
- Keep `main` as the production branch; work on feature branches and reviewable PRs.
- Pin the required Godot version to 4.8 and document the exact export template version.
- Add project structure, naming conventions, import settings, asset manifest, license register, and CI validation.
- Definition of done: clean checkout opens in Godot 4.8; project parses; CI records engine version and validation output; no unverified success claims.

### M1 — Football field and stadium environment
- Author and save the first asset batch inside the Godot project; use the TIGER Asset Audit dock as a structural gate before visual review.
- Replace the greybox pitch with authored, correctly scaled pitch geometry and high-quality PBR surfaces.
- Add line markings, goals, nets, corner flags, benches, tunnel, stadium stands, roof, floodlights, scoreboards, advertising boards with original placeholder-free artwork, and crowd sections.
- Build day/night lighting presets and atmosphere.
- Definition of done: each required asset is present, individually identifiable, correctly scaled, has materials, and is visually inspected in Godot. No primitive placeholder counted as final.

### M2 — Player and equipment asset pipeline
- Create distinct authored player body meshes with a consistent rig standard; support varied heights/builds and skin/material variation without stereotyping.
- Create separate goalkeeper and referee assets, home/away/alternate kit sets, shorts, socks, boots, gloves, and accessories.
- Create a regulation-style football asset with authored surface detail.
- Establish skeleton, retargeting, animation naming, texture resolution, LOD, and mobile memory budgets.
- Definition of done: sample players import with correct skeleton/materials, no missing textures, correct scale/orientation, and tested animation playback.

### M3 — Animation library
- Required clips: idle, walk, jog, sprint, accelerate, decelerate, turn, stop, pass, short pass, long pass, through pass, cross, shoot, finesse shot, volley, header, tackle, slide tackle, intercept, block, jump, land, celebrate, goalkeeper ready, dive left/right, catch, parry, throw, kick, referee signals, substitutions.
- Use authored motion-capture or hand-authored animation assets; do not fake full-body animation by moving primitive parts.
- Definition of done: clips are mapped to the project skeleton, blend smoothly, and are tested in gameplay at mobile frame budgets.

### M4 — Match simulation
- Ball movement, spin, bounce, friction, player-ball contact, passing, shooting, goalkeeper interactions, goals, throw-ins, corners, free kicks, penalties, fouls, offside rules, match clock, stoppage time, and match results.
- Player movement, stamina, acceleration, turning, collision avoidance, and responsive controls.
- Definition of done: repeatable automated match scenarios and human-playable test matches produce correct outcomes.

### M5 — Team AI and tactics
- Team formations, roles, attacking/defensive shape, pressing, marking, support runs, passing options, goalkeeper decision-making, substitutions, and difficulty levels.
- Tactics: formation selection, mentality, width, defensive line, pressing intensity, set pieces, and player instructions.
- Definition of done: AI can complete a full match without getting stuck, ignoring the ball, or abandoning basic team shape.

### M6 — Mobile controls and camera
- Landscape multi-touch virtual pad with a left analogue stick and right-side action cluster, built as a reusable Godot Control scene.
- eFootball-inspired actions: ground pass, driven pass, lofted pass, through pass, lofted through pass, cross, power/finesse/chip shots, sprint, standing/slide tackle, pressure, player-switch request, and call second defender.
- Configurable virtual stick/button sizing, touch-safe layout, simultaneous multi-touch input, contextual actions, and accessibility options.
- Connect player-switch and pressure request signals to a match-level selection/defensive AI coordinator; validate every action in real match scenes.
- Broadcast, wide, tactical, and player-focused camera options with smooth transitions.
- Definition of done: controls are responsive on a real Android device; UI safe areas and aspect ratios are checked on multiple screen sizes.

### M7 — Game modes and progression
- Exhibition/quick match, tournament, league/season, training, and local practice as staged deliverables.
- Team selection, squad management, player attributes, formations, difficulty, match settings, rewards, and save data.
- PvP is a first-class game mode: local two-human PvP has an initial controller foundation (`TigerPvPMatch`) with separate Player 1/Player 2 input profiles, opposing team groups, shared-ball ownership/tackling rules, and score/result signals. The second keyboard profile uses IJKL movement plus a separate action set; a mirrored Player 2 virtual-pad profile is available for a future split-screen/two-device UI layout.
- Online PvP uses room codes and WebRTC peer-to-peer gameplay, not a dedicated gameplay server. A temporary WSS signaling service handles room discovery and WebRTC negotiation only; the host phone simulates the match. The Godot-side WSS/WebRTC peer adapter, reusable room-code lobby scene, minimal Node.js signaling-only service, and initial WebRTC match input/snapshot bridge are implemented with automated tests. The main scene exposes an Online PvP menu entry and room-code lobby. When the WebRTC data channel becomes ready, it opens a temporary network-test greybox containing two player controllers, the ball, mobile HUD, and the room match bridge; the room peer persists across this scene transition. The greybox uses primitive placeholder visuals strictly for technical networking tests and is not a production match scene or final asset set. The WSS URL is read from `tiger_football/online/signaling_url` and remains intentionally unset until deployment. No public WSS endpoint is deployed, and the bridge has not been validated on two Android devices. CI run #355 passed the room lobby, network greybox scene binding, snapshot ordering and disconnect feedback tests, match regression, and signaling-service tests. The bridge rejects duplicate/out-of-order snapshots and displays a connection-lost warning in the test scene. The official `godotengine/webrtc-native` 1.2.2-stable release supports Godot 4.3+ and includes Android ARM64 libraries, but the CI runner returned HTTP 404 when fetching its release asset. The extension is therefore not yet installed or verified; it must be downloaded, checksum-verified, loaded by Godot 4.8, and included in an Android export before direct peer connections can work. NAT traversal, TURN fallback, reconnect handling, host-cheat limitations, and two-device tests must be completed before advertising online matches. Local PvP must never be labelled online.
- Definition of done: each released mode has complete menus, valid state transitions, save/load tests, and no mock-only buttons.

### M8 — UI, audio, and presentation
- Original title screen, navigation, team selection, tactics, pause, settings, HUD, replay controls, results, and loading screens.
- Original or properly licensed crowd ambience, whistle, kick, net, UI, and music audio.
- Definition of done: every visible control performs its named action; all third-party assets have recorded licenses and attribution obligations.

### M9 — Android performance and release
- Landscape Android export, touch testing, thermal/memory profiling, loading-time profiling, crash handling, graphics settings, and scalable quality presets.
- Use LODs, texture compression, occlusion/frustum culling, batching, efficient crowd representation, and sensible texture budgets.
- Test on low-memory Android hardware (including 4 GB RAM class devices) and a higher-spec reference device.
- Definition of done: reproducible release APK/AAB, install/launch/match test evidence, performance report, and no blocking crashes.

## Controls implementation status (in progress)
- Implemented ground, driven, lofted, through, lofted-through and cross pass profiles; forward teammate selection; and one-two link/return-pass APIs.
- Added power, finesse and chip shot profiles, team-aware standing/slide tackle, and body-feint, stepover, double-touch, elastico, roulette, Marseille turn, chop turn, drag-back, flip-flap and rainbow-flick movement hooks with a cooldown, plus height-gated volley/header strikes, plus a held shielding stance that slows the carrier and protects the ball on the far side. Skill animation clips are not yet authored or connected.
- Second Defender now assigns the nearest eligible teammate and provides an active pursuit/closing movement step toward the opponent carrying the ball.
- Added `TigerPlayerSelection` to coordinate active-player switching and route the PAD Switch and Press requests into selection/defensive-support logic.
- Added reusable `scenes/ui/virtual_pad.tscn`: left analogue stick and multi-touch right-side actions. Touch reference counting prevents one finger releasing a button still held by another.
- Holding Pass or Shoot charges power until release; a manual directional pass API accepts a chosen aim vector and charge ratio. Added a reusable `scenes/ui/match_hud.tscn` that composes the scoreboard, clock and PAD; it still needs to be connected to the actual match scene and visually tuned on a device. Advanced manual pass aim/power and full team AI remain future work. Goalkeeper positioning and dive decision hooks are now implemented: the keeper tracks the predicted lateral ball crossing, stays within configurable goal-mouth bounds, and emits a dive request when a fast shot is travelling toward goal. These are gameplay movement/events only; authored dive clips, rig integration, and visual match validation are still outstanding.

## Goalkeeper AI status (in progress)
- `TigerBallBody` registers itself in the `tiger_ball` group for match-level goalkeeper discovery.
- `TigerGoalkeeperController.configure_goal(center, forward, half_width)` establishes the goal line and lateral bounds. `goal_forward` must point from the goal mouth into the field.
- Goalkeeper positioning predicts the ball's lateral crossing of the goal line and smoothly tracks within the mouth; tracking can be disabled for scripted situations.
- A fast shot moving toward goal can trigger `dive_requested(direction, intensity)`. The current controller performs a bounded lateral gameplay displacement during the dive window.
- Existing catch/parry response remains separate. The dive event is an animation integration hook, not an authored dive animation; goalkeeper mesh, skeleton, animation clips, and in-match visual tests are not yet verified.


## PvP implementation status (in progress)
- Added `TigerPvPMatch` in `scripts/match/pvp_match.gd` to configure two human-controlled players on opposing team groups, share the match ball, record goals, and emit a winner/draw result.
- `TigerPlayerController.input_profile` selects independent Player 1 or Player 2 actions. Player 2 uses `p2_*` InputMap actions so both players can control separate characters in a local keyboard test.
- `TigerVirtualPad` accepts a Player 2 profile and mirrored layout. A proper touch-friendly two-player screen layout and device validation are still required; do not claim this is complete mobile PvP UI.
- Current implementation is local PvP groundwork only. It is not online networking, matchmaking, or anti-cheat. Online PvP is being implemented as room-code WebRTC peer-to-peer; the signaling service is rendezvous-only, not a gameplay server. The WSS/WebRTC adapter exists but no live endpoint or playable online match is verified yet.
- Goal detection is not yet connected to `TigerPvPMatch.record_goal`; match scene integration and automated PvP gameplay tests remain required.

## Engineering and quality gates
1. Every feature is implemented on a branch and delivered through a PR.
2. Every PR states what changed, how it was tested, and what remains unverified.
3. Run Godot headless project validation and import checks when a Godot 4.8 runner is available.
4. Run gameplay tests and capture screenshots/video from the actual project; screenshots must not be fabricated.
5. Run Android export only with matching Godot 4.8 export templates and required Android SDK/JDK setup.
6. Keep asset provenance: source URL/provider, creator, license, attribution, download date, and file checksum.
7. Reject missing, corrupt, incorrectly scaled, unrigged, or visually incorrect assets.
8. Never merge a PR solely because its documentation says tests passed. Require CI logs or artifacts.

## Suggested repository layout
```
assets/
  environment/
  stadium/
  players/
  kits/
  equipment/
  animations/
  audio/
  ui/
scenes/
  stadium/
  players/
  match/
  menus/
scripts/
  match/
  players/
  ai/
  ui/
tests/
docs/
```

## Immediate next actions
1. Establish the asset catalog and asset provenance register.
2. Replace the current technical greybox visuals with individually authored/imported pitch, goal, and stadium assets.
3. Extend the Godot 4.8 gameplay regression suite for pass variants, defensive commands, player switching, and the virtual PAD. Existing match lifecycle, possession, assisted pass, shot profiles, tackling, and goalkeeper save checks passed in CI runs #81/#85; rerun CI for the new touch/pass work.
4. Build one fully rigged player prototype and a small animation set before scaling the roster; connect the tested controller to the authored player and ball scenes.
5. Keep PR #1 draft until the scene is no longer misleadingly presented as production visuals and validation evidence is attached.


## Online PvP implementation progress (in progress)
- Added an ENet host/join transport in `scripts/network/online_session.gd` as a LAN/debug foundation only. It is not the selected room-code internet transport.
- Added `docs/ONLINE_PVP.md` documenting the authority model, LAN-first testing, security rules, and remaining blockers.
- Important: this is networking transport only. It is not yet connected to player/ball simulation or a match scene. No matchmaking, relay/NAT traversal, authentication, prediction/reconciliation, reconnect flow, Android two-device evidence, or playable online match is complete.

- Added `TigerOnlineMatchBridge` and remote-input support in `TigerPlayerController` for the ENet/LAN prototype. The selected internet architecture is WebRTC room-based peer-to-peer; its negotiation adapter and match-scene integration are still outstanding.

## Room-based internet PvP (selected architecture)
- User-selected direction: room codes over the internet, not a dedicated gameplay server.
- Two Android phones discover each other through a temporary room/signaling service, then exchange gameplay directly over WebRTC peer-to-peer.
- The room service only forwards offer/answer/ICE negotiation and manages room codes/expiry. STUN is used for NAT discovery; TURN is a packet relay fallback only, not a game simulation server.
- The host phone runs the authoritative match simulation for the initial two-player mode. This is peer-hosted authority and is not cheat-proof against a malicious host.
- Added scripts/network/room_code.gd to normalize/validate room codes (TGR-XXXXXX). Codes must be issued by a real signaling room service; local formatting does not create a room.
- Remaining blockers: select/deploy a WSS signaling provider, implement WebRTC peer negotiation and room create/join UI, configure STUN/TURN, connect the peer bridge to the complete match scene, and validate two Android phones across separate internet connections. Do not label room matchmaking playable until those tests pass.
## Online PvP native dependency — verification update (2026-12-17)
- Official `godotengine/webrtc-native` source tag `1.2.2-stable` was built successfully by GitHub Actions for Android ARM64 and Linux x86_64 release targets in run #50118465422; output files were checked and artifacts uploaded.
- The follow-up build workflow now compiles both debug and release targets and automatically installs the verified addon into the development branch. Its completion and install commit are still pending; the earlier successful release-only build is not proof of project integration.
- Godot 4.8 CI run #387 passed project import, main scene, gameplay regressions, online transport tests, and signaling-service tests on commit `1b0f70ff63388eab8658c7069fed4c4bd716fcd3`.
- The addon, Android export, public WSS deployment, ICE/TURN connectivity, and two-phone internet match remain release blockers until individually evidenced.