# TIGER FOOTBALL — Player and ball gameplay foundation

## Ball physics and possession
File: `scripts/ball/ball_body.gd`

Attach `TigerBallBody` to a `RigidBody3D` scene that contains a reviewed, authored football mesh and a correctly scaled `SphereShape3D` collision shape. The physics shape is only a helper; it is not the visible football asset.

The ball supports:
- Kick impulses, lift, spin, speed limits, and reset.
- Explicit possession ownership and release.
- A spring-damper force that keeps the physical ball near the controlling player's dribble point. The ball remains a rigid body; possession does not parent it to the player or teleport it every frame.
- Automatic release if the owning player is removed.

## Player controller
File: `scripts/players/player_controller.gd`

Attach `TigerPlayerController` to a `CharacterBody3D` with an authored player child scene, collision shape, and optional camera reference. It supports camera-relative movement, acceleration/braking, sprint, facing direction, and control lockout.

Ball actions:
- `try_control_ball()`: acquire possession only inside `control_range`.
- `try_pass_ball(direction, pass_type, power_scale)`: release a possessed ball using `ground`, `driven`, `lofted`, `through`, `lofted_through`, or `cross` profiles, with a controllable power multiplier.
- `try_manual_pass(direction, pass_type, charge_ratio)`: send the ball in a caller-selected aim direction with charge-scaled power.
- Holding Pass or Shoot on the PAD charges power; releasing triggers the action. Assisted ground passing uses the selected teammate direction, while the manual pass API accepts an explicit direction.
- `try_pass_to_best_teammate()`: choose a forward teammate using distance and facing alignment.
- `try_through_pass()`: lead a forward teammate using their current velocity and the configured lead distance.
- `try_cross_ball()`: loft a cross toward a forward teammate or into the forward channel.
- `try_shoot_ball(target_position, shot_type)`: release a possessed ball toward a target using `power`, `finesse`, or `chip` profiles.
- `try_kick_ball()`: retained as a compatibility interaction for earlier test scenes.

The pass and shot APIs require possession; players cannot remotely pass or shoot a ball owned by another player. Defensive tackle checks distance, rejects same-team possession, transfers possession from an opponent, and applies a cooldown. Configure each player with a team group such as `team_home` or `team_away` and add the player to that group. While carrying the ball, the controller adjusts its dribble distance with player speed and sprint state.

## Development keyboard inputs
- WASD: move; Shift: sprint; E: control ball; Q: assisted ground pass; Space: power shot; C: standing tackle.
- Touch actions are registered in the Godot InputMap: through pass, lofted pass, driven pass, cross, slide tackle, call second defender, finesse/chip shot, switch-player request, and pressure request. Keyboard mappings can be added without changing the player APIs.

## Match HUD and Virtual PAD
`scenes/ui/match_hud.tscn` composes the scoreboard, match clock and virtual PAD into a reusable CanvasLayer. Set its `match_state_path` to the match-state node path when adding it to a match scene; it reads the score fields and `get_clock_text()` when supplied.

`scenes/ui/virtual_pad.tscn` uses `TigerVirtualPad` (`scripts/ui/virtual_pad.gd`). It provides a left analogue stick and a right-side multi-touch action cluster for Shoot, Pass, Through, Cross, Dash, Switch, Press, Jockey, Tackle, Second Defender, One-Two, Feint, Shield, Loft, Driven, Finesse and Chip. It sends actions to the shared InputMap, so keyboard and touch use the same player controller. Multi-touch action reference counting keeps a button pressed until the final finger releases it. Add the scene as a full-screen Control above the match camera/HUD.

`TigerPlayerSelection` (`scripts/match/player_selection.gd`) manages the controlled home-team player and switches toward the player nearest the ball. Press is a held active-player action; Jockey slows and faces the opponent carrier. Call Second Defender remains a separate action that assigns a teammate to pursue the carrier. These are focused defensive behaviors, not full team tactics or complete defensive AI.

One-two passes establish a timed return link on the receiver; the off-ball receiver makes a forward support run and can return the ball to the original passer while the link is active. Ball shielding slows the carrier and shifts the ball to the protected side while the Shield action is held. Body-feint, stepover, double-touch, elastico, roulette, Marseille turn, chop turn, drag-back, flip-flap and rainbow-flick hooks apply distinct directional evade/turn movement and emit `skill_move_requested` for future authored animation integration. They are not finished animation-backed eFootball skill moves.

Aerial finishing APIs include height-gated volley and header strikes. The PAD exposes separate Volley and Header actions. Lofted through pass is exposed as a separate PAD action from the driven/ground through pass. They reject balls below their respective height thresholds or outside interaction range. Authored jump/strike animations and full aerial collision handling are still required.

These are development keyboard bindings only. Android release still requires virtual touch controls, input remapping, and real-device testing.

## Automated checks
The Godot 4.8 CI suite covers match lifecycle, ball kick validation, physical impulse, ball reset, possession acquisition, possession ownership, pass release and movement, assisted teammate selection, power/finesse/chip shot profiles, shot movement, team-safe tackles, possession stealing, tackle cooldown, goalkeeper catches/parries, and interaction range. All listed checks, including team-safe tackle possession transfer, goalkeeper catch, high-speed parry, save reach, and cooldown, passed in [GitHub Actions run #81](https://github.com/tigerchat001-web/Tiger-football/actions/runs/50071169992) on Godot 4.8.0.

Run locally:
```sh
godot --headless --path . --script res://tests/match_system_test.gd
```

A passing headless test proves only the behaviours listed above. It does not prove visual quality, authored model completeness, animation, a full playable match, Android export, or device performance.

## Goalkeeper save foundation
File: `scripts/players/goalkeeper_controller.gd`

Attach `TigerGoalkeeperController` to a `CharacterBody3D` with an authored goalkeeper scene. `try_save_ball(ball)` checks reach and whether the shot is moving toward the keeper. Slow reachable shots are caught and assigned to the keeper; high-speed shots are parried away using a reflected velocity and configurable restitution. A cooldown prevents repeated saves. This is a tested save-response component, not yet a complete goalkeeper AI, diving animation, goal-line positioning system, or goal detection integration.

## Still not implemented
- Mount and visually tune the virtual PAD in a complete match HUD; wire player-switch and pressure request signals to match-level systems.
- One-two wall passes, manual pass aim/power, advanced skill moves, feints, shielding, volleys, headers, and complete defensive AI.
- Reviewed authored football mesh, player mesh, skeleton, skinning, and animation clips.
- Team-mate target selection and pass assistance, through balls, crosses, volleys, headers, and finesse shots.
- Tackling, interception, goalkeeper, fouls, offside, and match AI.
- Mobile touch UI, camera modes, match HUD, Android export, and device validation.
