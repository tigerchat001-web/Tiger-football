# Godot 4.8 asset audit

The `TIGER Asset Audit` editor dock is enabled for this project.

## Run it

1. Open the repository in Godot 4.8.
2. Wait for the filesystem import to finish.
3. Open **Project > Tools > TIGER Asset Audit**.
4. Select **Validate res://assets/models**.
5. Read the per-file results and inspect the JSON report at `user://tiger_asset_audit.json`.

## Structural checks

For each PackedScene in the model asset folder, the tool reports:
- MeshInstance3D node count.
- Total mesh surface count.
- Surfaces with an active material.
- Skeleton3D node count.
- AnimationPlayer node count and animation clip count.

A scene passes this initial structural gate only when it contains renderable mesh geometry and at least one active surface material.

## Limits

This is not a visual-quality score. It does not prove correct proportions, UV quality, texture resolution, PBR response, rig weighting, animation quality, license compliance, Android performance, or that a model resembles a real football asset. Those require separate review and evidence.

The first audit may correctly report zero assets. That means the production models have not yet been authored/imported; it is not a successful model-delivery result.
