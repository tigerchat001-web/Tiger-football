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
- `try_pass_ball(direction)`: release a possessed ball with lower pass power. `try_pass_to_best_teammate()` chooses a forward teammate from the configured `tiger_teammates` group using distance and facing alignment.
- `try_shoot_ball(target_position, shot_type)`: release a possessed ball toward a target using `power`, `finesse`, or `chip` profiles.
- `try_kick_ball()`: retained as a compatibility interaction for earlier test scenes.

The pass and shot APIs require possession; players cannot remotely pass or shoot a ball owned by another player. Defensive tackle checks distance, rejects same-team possession, transfers possession from an opponent, and applies a cooldown. Configure each player with a team group such as `team_home` or `team_away` and add the player to that group. While carrying the ball, the controller adjusts its dribble distance with player speed and sprint state.

## Development keyboard inputs
- WASD: move.
- Shift: sprint.
- E: attempt to control the ball.
- Q: pass to the best eligible forward teammate in the `tiger_teammates` group (falls back to no action if no teammate qualifies).
- C: attempt a standing tackle; slide-tackle range is available through the controller API for future mobile controls.
- Space: power shot toward the current facing direction. The script also exposes finesse and chip shot profiles for future touch controls.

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
- Reviewed authored football mesh, player mesh, skeleton, skinning, and animation clips.
- Team-mate target selection and pass assistance, through balls, crosses, volleys, headers, and finesse shots.
- Tackling, interception, goalkeeper, fouls, offside, and match AI.
- Mobile touch UI, camera modes, match HUD, Android export, and device validation.
