# TIGER FOOTBALL — Match system foundation

## Implemented code
- `scripts/match/match_state.gd`: match clock, first/second half state, pause state, score, goal registration, half-time and full-time signals.
- `scripts/match/match_flow.gd`: explicit kickoff, pause, resume and half-time continuation orchestration.

## Integration
1. Add a `TigerMatchState` node to the match scene.
2. Add a `TigerMatchFlow` node and assign the state node in the Inspector.
3. Connect `kickoff_ready`, `half_time_reached`, and `full_time_reached` to presentation/UI nodes.
4. Call `register_goal(&"home")` or `register_goal(&"away")` only after the goal detector confirms a valid goal.
5. Call `resume_after_half_time()` after the half-time presentation is completed.

## Important limitations
This is a rules/state foundation, not a complete match simulation. It does not yet implement player movement, ball physics, fouls, offside, substitutions, AI, or multiplayer. The match duration is configurable for development; it is not a claim about real-world match timing.

## Verification status
The scripts are committed but have not yet been parsed or run by Godot 4.8. Add automated scene tests and verify signal ordering before marking this milestone complete.
