# First authored asset batch — technical specification

This document defines the first four production assets and the first rigged player. It deliberately does not contain generated placeholder meshes. The files remain pending until actual authored GLB/glTF files are imported and inspected.

## Coordinate and scale convention
- Godot units use metres; 1 unit = 1 metre.
- World up: +Y. Pitch long axis: Z. Pitch centre: (0, 0, 0).
- Player forward in the source asset: -Z. Feet rest on Y=0.
- Apply transforms before export; avoid negative scale.
- Export GLB/glTF with embedded textures where practical.
- Each asset gets its own folder, source file, imported scene, and review screenshot.

## Asset 1 — pitch surface (ENV-001)
- Nominal playable dimensions: 105 m × 68 m.
- Origin: centre of pitch; surface top at Y=0.
- Real authored grass surface with PBR material and UVs; avoid a flat green plane as final.
- Markings must follow football pitch dimensions and be clean, coplanar, and readable.
- Keep markings as a separate authored mesh/material layer so variants can be supported.
- Collision: one simple static collision surface, not the detailed visual mesh.

## Asset 2 — goals and nets (EQP-001 / EQP-002)
- Two goal assemblies, each 7.32 m internal width and 2.44 m internal height.
- Goal depth and net profile must be plausible and visually inspectable from front and side.
- Frame and net should be separate nodes so the net can later receive deformation/goal animation.
- Collision should be limited to posts, crossbar, and goal volume logic; no dense net collision.
- Both ends use the same approved model, instanced twice.

## Asset 3 — stadium shell (STD-001…STD-014)
- Modular authored stand sections, roof, seats, barriers, floodlights, scoreboard, benches, tunnel, and access areas.
- Keep pitch sightlines clear and avoid roof/stand intersections.
- Create LOD variants for distant stand/crowd geometry.
- Crowd visuals should use a small set of genuinely authored character assets and efficient instancing; no individual high-poly crowd actors.
- The initial stadium can be a single coherent authored scene assembled from these separate asset parts.

## Asset 4 — match ball (EQP-004)
- Regulation-size ball, nominal diameter about 0.22 m.
- Authored panel layout and surface detail; UVs and normal/roughness maps.
- Origin at geometric centre; forward axis is not gameplay-critical.
- Physics body and collision are configured in Godot separately from the visual mesh.

## Asset 5 — first player prototype (PLY-001)
- One complete human character mesh with full-body topology, UVs, PBR materials, and a humanoid skeleton.
- Height target approximately 1.75–1.85 m; feet at Y=0; forward -Z.
- Skeleton must include pelvis, spine chain, neck/head, clavicles, upper/lower arms, hands, upper/lower legs, and feet.
- Use a stable naming scheme compatible with Godot retargeting. Do not rename bones after animation import without updating mappings.
- First kit is an original TIGER FOOTBALL design; no real club/player branding or likeness.
- Initial animation clips: idle, walk, jog, sprint, turn-in-place, pass, shot, tackle, jump, land, celebrate.
- Deliver a separate animation test scene showing the player on a neutral background, with clip selector or sequential playback.
- Validate foot contact, root motion policy, bone orientation, skin weights, and no visible mesh tearing.

## Import review
For each GLB:
1. Open the file in Godot 4.8 and inspect the import preview.
2. Confirm units, orientation, mesh count, material slots, texture paths, skeleton, and animation list.
3. Instantiate in a dedicated review scene.
4. Capture front/side/three-quarter screenshots from the actual Godot scene.
5. Record source/license/checksum in ASSET_REGISTER.csv.
6. Only then change its status to imported and visually reviewed.

## Current delivery state
All five asset groups above are **pending**. This repository update establishes specifications and acceptance checks; it does not claim that the actual models or animations have been created.
