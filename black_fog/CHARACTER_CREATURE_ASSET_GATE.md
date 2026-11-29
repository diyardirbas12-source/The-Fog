# Character and Creature Asset Acceptance Gate

This gate prevents a generic free model or an unrigged mesh from being described as a finished cast member or animated monster.

## Required dedicated assets

| Role | Required file | Required content |
|---|---|---|
| Adam Cole | `assets/hero_casual_man.glb` (current temporary source) | Human proportions, full body, usable skeleton, idle/walk/run/turn animations |
| Emily Cole | `assets/characters/emily_cole.glb` | Distinct human model, facial blend shapes or facial rig, idle/walk/turn, cinematic poses |
| Dr. Victor Hall | `assets/characters/victor_hall.glb` | Distinct mature human model, facial rig, idle/talk/gesture/walk |
| Mara Voss | `assets/characters/mara_voss.glb` | Distinct human model, skeleton, idle/walk/talk |
| Elias Rook | `assets/characters/elias_rook.glb` | Distinct human model, skeleton, idle/walk/talk |
| Face Monster | `assets/creatures/face_monster.glb` | Original non-cartoon creature silhouette, complete skeleton, stalk/chase/attack/hit/death clips |
| Stalker Monster | `assets/creatures/stalker_monster.glb` | Distinct creature, complete skeleton, patrol/chase/attack/search/stagger/death clips |

## Acceptance rules

- Every asset must have an explicit license that permits commercial use, modification, and redistribution inside a paid Android game.
- A download being free is not a license. Personal-use-only and editorial-only assets are rejected.
- Human characters must be recognizably human in anatomy and scale. Low-poly, toy-like, chibi, or visibly mismatched casts are rejected.
- Creature assets must include a usable skeleton and authored animation clips. A static mesh with a procedural chase controller does not pass.
- GLB checks report mesh, skin, animation, material, and node counts. The audit is diagnostic until every required role is supplied; it does not fabricate missing files.
- Keep source URL, creator, license URL/text, download date, file hash, and attribution requirements with each accepted asset.

## Current repository status

The CI currently downloads a generic human model and a generic walker model plus CC0 environment assets. These are not a complete dedicated cast. Emily, Hall, Mara, Elias, and the two final creature models remain outstanding. No claim of a finished rigged cast or production-ready animated monsters is valid until the audit reports the dedicated assets as present and rigged/animated and the scenes are tested in Godot.
