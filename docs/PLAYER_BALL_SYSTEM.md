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
- `try_pass_ball(direction)`: release a possessed ball with lower pass power.
- `try_shoot_ball(target_position)`: release a possessed ball toward a target with shot power.
- `try_kick_ball()`: retained as a compatibility interaction for earlier test scenes.

The pass and shot APIs require possession; players cannot remotely pass or shoot a ball owned by another player.

## Development keyboard inputs
- WASD: move.
- Shift: sprint.
- E: attempt to control the ball.
- Q: pass while in possession.
- Space: shoot toward the current facing direction.

These are development keyboard bindings only. Android release still requires virtual touch controls, input remapping, and real-device testing.

## Automated checks
The Godot 4.8 CI suite covers match lifecycle, ball kick validation, physical impulse, ball reset, possession acquisition, possession ownership, pass release and movement, shot release and movement, and interaction range. These checks passed in [GitHub Actions run #52](https://github.com/tigerchat001-web/Tiger-football/actions/runs/50067973769) on 17 December 2026.

Run locally:
```sh
godot --headless --path . --script res://tests/match_system_test.gd
```

A passing headless test proves only the behaviours listed above. It does not prove visual quality, authored model completeness, animation, a full playable match, Android export, or device performance.

## Still not implemented
- Reviewed authored football mesh, player mesh, skeleton, skinning, and animation clips.
- Team-mate target selection and pass assistance, through balls, crosses, volleys, headers, and finesse shots.
- Tackling, interception, goalkeeper, fouls, offside, and match AI.
- Mobile touch UI, camera modes, match HUD, Android export, and device validation.
