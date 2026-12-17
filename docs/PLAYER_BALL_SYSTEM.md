# TIGER FOOTBALL — Player and ball gameplay foundation

## Ball body
File: `scripts/ball/ball_body.gd`

Attach `TigerBallBody` to a `RigidBody3D` scene that contains:
- A reviewed, authored football mesh (not a generated sphere visual).
- A `SphereShape3D` collision shape sized to the ball.
- Appropriate physics material and mobile-friendly mesh/material settings.

The script provides kick impulse, lift, spin, velocity ceiling, and reset behaviour. Tune exported values only after observing the real ball scene in Godot. The collision shape is a physics helper, not a replacement for the visible football model.

## Player controller
File: `scripts/players/player_controller.gd`

Attach `TigerPlayerController` to a `CharacterBody3D` scene with:
- A correctly scaled collision capsule/shape.
- An individually authored player mesh as a child scene.
- A compatible skeleton and animation tree when the animation milestone is reached.
- A camera reference for camera-relative movement.
- A reference to the active ball body.

The controller implements camera-relative movement, acceleration/braking, sprint speed, facing direction, controllable lockout, and a distance-checked kick interaction.

## Keyboard prototype inputs
- WASD: move.
- Shift: sprint.
- Space: kick.

These are development keyboard bindings. Android release requires touch controls, configurable input mapping, and device testing; keyboard support does not count as mobile controls being complete.

## Automated checks
GitHub Actions run #31 passed on commit `77081f084ceca57fe9153cfc9d109067b745a791` with Godot 4.8.0:
- Project import and parse.
- Main scene headless launch.
- Match state lifecycle tests.
- Ball kick input validation and impulse test.
- Ball stop/reset test.
- Player-to-ball range interaction tests.

Run the suite:
```sh
godot --headless --path . --script res://tests/match_system_test.gd
```

## Not yet implemented
- A production football mesh, its final material/texture, or final collision tuning.
- Player mesh, skeleton, skinning, animation clips, and animation state machine.
- Player-versus-player collisions, dribbling/ball possession, passing/shot types, tackling, goalkeeper, fouls, and match AI.
- Mobile touch UI, camera modes, match HUD, and Android device validation.

This milestone proves the current scripts parse and their tested behaviours execute in Godot 4.8 headlessly. It does not prove a visually complete or playable 3D match.
