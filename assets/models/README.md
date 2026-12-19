# TIGER FOOTBALL — Godot model assets

This folder is reserved for individually authored 3D model scenes and imported model files used by the game.

## Godot-first workflow

1. Create or edit the model in the Godot project/editor using an approved mesh-authoring workflow. Do not substitute a box, capsule, sphere, or runtime-generated primitive for a finished model.
2. Save each deliverable under a stable asset ID and descriptive name, for example:
   - `ENV-001_pitch`
   - `EQP-001_goal_frame`
   - `EQP-002_goal_net`
   - `STD-001_main_grandstand`
   - `EQP-004_match_ball`
   - `PLY-001_player_base_a`
3. Keep source scenes, textures, materials, skeletons, and animation resources together and use relative project paths.
4. Open **Project > Tools > TIGER Asset Audit** and run the audit after importing.
5. Review the actual model visually in the Godot viewport. The audit is a structural check, not a substitute for visual review, scale checks, deformation tests, or gameplay tests.
6. Update `ASSET_REGISTER.csv` only after the file exists and the required checks have evidence.

## Current state

No production model is declared complete by this folder. The first batch remains pending until actual geometry is authored, saved, opened, and reviewed in Godot 4.8.

## Important limitation

Godot is the required game engine and integration environment. Its built-in primitives and CSG are useful for blockouts and collision helpers, but they are not equivalent to a full sculpting/modeling suite. This project will not quietly label primitive or procedural stand-ins as finished eFootball-quality assets.
