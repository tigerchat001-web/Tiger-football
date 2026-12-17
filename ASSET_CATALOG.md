# TIGER FOOTBALL — Authored 3D Asset Catalog

This catalog is the initial production inventory. Every item below must be a distinct authored mesh or a scene assembled from authored meshes. A variant may share a base mesh only when it is genuinely the same model with a different material/texture; unrelated objects must never share a generic placeholder model.

## Asset acceptance checklist
- [ ] Actual mesh asset exists (GLB/glTF preferred) and opens in Godot 4.8.
- [ ] Correct real-world scale, origin, forward direction, and naming.
- [ ] Materials and textures are present; no missing external files.
- [ ] UVs and texture compression are suitable for Android.
- [ ] LOD/culling strategy documented where needed.
- [ ] Rig and animation compatibility checked for animated assets.
- [ ] Collision is separate and optimized; visual mesh is not used as a needlessly complex physics collider.
- [ ] License, creator, source, attribution, and checksum recorded.
- [ ] Screenshot of the asset inside Godot is captured for review.

## A. Field and match equipment
| ID | Asset | Target quantity | Notes |
|---|---|---:|---|
| ENV-001 | Regulation football pitch surface | 1 | Authored grass surface with realistic PBR detail |
| ENV-002 | Pitch line-marking mesh/material set | 1 set | Touchlines, goal lines, boxes, centre circle, arcs, spots |
| EQP-001 | Full-size football goal frame | 2 | Distinct left/right placement instances |
| EQP-002 | Goal net | 2 | Authored net mesh, suitable deformation/animation if supported |
| EQP-003 | Corner flag assembly | 4 | Pole, flag, base |
| EQP-004 | Match football | 2 variants | Main match ball and training ball; distinct authored models |
| EQP-005 | Substitution board | 1 | Original display artwork |
| EQP-006 | Referee whistle | 1 | Accessory model |
| EQP-007 | Match ball stand | 1 | Menu/presentation prop |

## B. Stadium architecture
| ID | Asset | Target quantity | Notes |
|---|---|---:|---|
| STD-001 | Main grandstand structural module | 1 modular set | Authored architecture, not boxes |
| STD-002 | Opposite stand module | 1 modular set | Distinct architecture where visible |
| STD-003 | End stand modules | 2 | Behind each goal |
| STD-004 | Stadium roof sections | 1 modular set | Supports believable roof structure |
| STD-005 | Floodlight towers/arrays | 4 arrays | High quality light fixtures |
| STD-006 | Stadium scoreboard | 1 | Working display surface |
| STD-007 | Advertising boards | 1 modular set | Original/cleared branding only |
| STD-008 | Player benches | 2 | Team technical areas |
| STD-009 | Tunnel entrance | 1 | Player entrance |
| STD-010 | Dressing-room corridor set | 1 | Optional interior match presentation |
| STD-011 | Stadium seats | 1 authored modular set | Variants via approved materials |
| STD-012 | Crowd character set | 8–12 base characters | Distinct authored crowd meshes; optimize via LOD/instancing |
| STD-013 | Stadium barriers/railings | 1 modular set | Authored metal structures |
| STD-014 | Stadium access gates | 4 | Distinct entrances |

## C. Players, officials, and kits
| ID | Asset | Target quantity | Notes |
|---|---|---:|---|
| PLY-001 | Outfield player base body A | 1 | Fully modeled and rigged |
| PLY-002 | Outfield player base body B | 1 | Distinct body proportions |
| PLY-003 | Outfield player base body C | 1 | Distinct body proportions |
| PLY-004 | Goalkeeper base body | 1 | Rigged; goalkeeper-specific equipment fit |
| PLY-005 | Referee base body | 1 | Rigged official model |
| PLY-006 | Assistant referee base body | 1 | Rigged official model |
| KIT-001 | Home shirt | 1 set | Original design |
| KIT-002 | Away shirt | 1 set | Original design |
| KIT-003 | Alternate shirt | 1 set | Original design |
| KIT-004 | Shorts | 1 set | Home/away material variants |
| KIT-005 | Socks | 1 set | Home/away material variants |
| KIT-006 | Goalkeeper kit | 2 sets | Distinct home/away designs |
| KIT-007 | Referee uniform | 1 set | Original design |
| EQP-008 | Football boots | 3 authored styles | Distinct silhouettes |
| EQP-009 | Goalkeeper gloves | 2 authored styles | Distinct silhouettes |
| EQP-010 | Shin guards | 1 authored model | Accessory |
| EQP-011 | Captain armband | 2 styles | Accessory |
| EQP-012 | Player wrist tape/headband | 3 styles | Accessories |

## D. Animation assets (not counted as 3D models)
| ID | Animation group | Minimum clips |
|---|---|---:|
| ANM-001 | Locomotion | 8 |
| ANM-002 | Passing and crossing | 5 |
| ANM-003 | Shooting and heading | 5 |
| ANM-004 | Defending and tackling | 5 |
| ANM-005 | Goalkeeper | 8 |
| ANM-006 | Celebrations and reactions | 5 |
| ANM-007 | Referee actions | 4 |
| ANM-008 | Transitions and recovery | 4 |

## E. UI artwork
| ID | Asset | Target quantity | Notes |
|---|---|---:|---|
| UI-001 | Original game logo | 1 | TIGER FOOTBALL identity |
| UI-002 | App icon | 1 | Android launcher |
| UI-003 | Menu background artwork | 3 | Distinct screens |
| UI-004 | HUD icon set | 12–20 | Original consistent style |
| UI-005 | Team badge templates | 8 | Original fictional clubs only |
| UI-006 | Kit thumbnails | 6 | Home/away/alternate/keeper variants |
| UI-007 | Player portrait set | 22 initial | Fictional players; consistent style |
| UI-008 | Stadium preview image | 1 | Captured from real in-engine scene |

## F. Asset register
Maintain one row per delivered file in `ASSET_REGISTER.csv` with:
`asset_id,asset_name,file_path,format,creator,source_url,license,attribution,download_date,sha256,imported_in_godot,visual_reviewed,rig_checked,notes`.

## Rules
- Catalog quantities are initial targets, not a claim that the assets already exist.
- No real player likenesses, club crests, league marks, or protected kit designs without explicit rights.
- Do not use AI-generated or primitive geometry as a substitute for a requested authored mesh unless the project owner explicitly approves that asset method.
- A model is not complete merely because a filename exists. It must pass the acceptance checklist and be visually reviewed in Godot.
