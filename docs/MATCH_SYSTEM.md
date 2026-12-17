# TIGER FOOTBALL — Match system foundation

## Implemented code
- `scripts/match/match_state.gd`: match clock, first/second-half state, pause state, score, goal registration, half-time and full-time signals.
- `scripts/match/match_flow.gd`: explicit kickoff, pause, resume and half-time continuation orchestration.
- `tests/match_system_test.gd`: headless regression coverage for the complete current match-state lifecycle.

## Match flow
1. Add a `TigerMatchState` node to the match scene.
2. Add a `TigerMatchFlow` node and assign the state node in the Inspector.
3. Connect `kickoff_ready`, `half_time_reached`, and `full_time_reached` to presentation/UI nodes.
4. Call `register_goal(&"home")` or `register_goal(&"away")` only after the goal detector confirms a valid goal.
5. Call `resume_after_half_time()` after the half-time presentation is completed. Generic `resume_match()` intentionally cannot bypass the half-time break.

## Automated verification
GitHub Actions run for commit `9f8d2cb9e4fce450af4c335a6c629d3252b64052` completed successfully with Godot 4.8.0:
- Engine version check: passed.
- Project import and parse: passed.
- Main scene headless launch: passed.
- Match lifecycle regression tests: passed.

Run locally with:
```sh
godot --headless --path . --script res://tests/match_system_test.gd
```

## Important limitations
This is a tested rules/state foundation, not a complete match simulation. It does not yet implement player movement, ball physics, fouls, offside, substitutions, AI, multiplayer, match UI, or a playable 3D match. The match duration is configurable for development; it is not a claim about real-world match timing.

## Asset status
No production pitch, goal, stadium, ball, player, skeleton, or animation asset has yet been delivered and visually verified. The current main scene is a technical foundation only. Do not mark the asset or playable-match milestones complete until real authored assets and in-engine visual/device evidence exist.
