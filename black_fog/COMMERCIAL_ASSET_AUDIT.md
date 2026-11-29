# BLACK FOG Ω — Commercial Asset and Visual-Quality Gate

This file is the release-control record for the `black_fog` Godot 4.3 project.
A free download is not automatically a commercial-use license. Do not ship an asset until its source, license, attribution requirements, and redistribution rights are recorded.

## Approved sources currently used by the Android build

| Asset | Build source | License evidence | Current use |
|---|---|---|---|
| Casual Walker (LOD0) | https://tevy.dev/models/casual-walker/v1/lod0.glb | CC0 1.0 stated by the model page | Enemy/person base |
| Village House (LOD1) | https://tevy.dev/models/village-house/v2/lod1.glb | Tevy states all models are CC0 1.0 | Exterior building |
| Red Cottage (LOD1) | https://tevy.dev/models/red-cottage/v2/lod1.glb | Tevy states all models are CC0 1.0 | Exterior building |
| Timber Frame House (LOD2) | https://tevy.dev/models/timber-frame-house/v1/lod2.glb | Tevy states all models are CC0 1.0 | Exterior building |
| Norway Spruce (LOD2) | https://tevy.dev/models/norway-spruce/v1/lod2.glb | Tevy states all models are CC0 1.0 | Exterior vegetation |
| Spooky Tree (LOD2) | https://tevy.dev/models/spooky-tree/v1/lod2.glb | Tevy states all models are CC0 1.0 | Exterior vegetation |
| Road001 / Concrete049 / WoodFloor051 | https://ambientcg.com/ | ambientCG assets are CC0 | PBR surface maps |

Tevy license and delivery documentation: https://tevy.dev/docs
Tevy model catalogue: https://tevy.dev/models
ambientCG license: https://ambientcg.com/license

## Commercial-release hold: hero character

The current workflow downloads `CHAR-02.glb` from:
https://github.com/UranusMinh/char-viewer

The repository describes a CC0-derived KayKit base and Mixamo motion capture. That description alone is not a substitute for preserving the exact base-asset and Mixamo terms applicable to the redistributed, baked GLB. Keep this model out of a commercial release package until the complete redistribution rights are documented. Prefer replacing it with a clearly CC0 human model or a commissioned/original model with a signed commercial assignment.

## Visual-quality gaps — do not misrepresent these as complete

- The current exterior uses several CC0 buildings and trees, but this is not a complete, bespoke photorealistic town kit.
- Police station, metro, St. Mary Hospital, HELIOS, Level Seven, Nightmare Corridor, and Room 014 still contain substantial procedural Godot geometry and placeholder props.
- The enemy silhouette is procedural; it is not yet a production-quality, fully rigged creature with a complete authored animation set.
- Emily, Dr. Victor Hall, Mara Voss, and Elias Rook do not yet have verified, distinct, final-quality 3D character assets.
- The current hero asset must pass the commercial-license gate above.
- Android CI validates import, launch, renderer smoke tests, campaign markers, and APK packaging. It does not prove photorealistic appearance, collision quality, frame-time stability, or thermal performance on a physical phone.

## Required acceptance tests for every new asset

1. Confirm CC0 1.0 or another explicit license permitting commercial use, modification, and redistribution inside a paid game.
2. Store the source URL, exact version, license text/URL, attribution, file hash, and download date.
3. Inspect the model in Godot: scale, origin, normals, UVs, PBR maps, skeleton, animation clips, and material consistency.
4. Check silhouette and art direction against the established BLACK FOG visual target: grounded human proportions, restrained realistic materials, worn surfaces, believable lighting, and no toy-like proportions or saturated cartoon palette.
5. Add collision only where needed; use LODs and texture budgets for Android; avoid unnecessary dynamic shadows and transparent overdraw.
6. Run the Godot import/runtime checks and inspect the actual rendered scene before marking the asset accepted.

## Visual direction

BLACK FOG is grounded survival horror, not stylized low-poly or toy-like horror. Keep one coherent material response and scale across the cast and environments. Use restrained, weathered colors; physically plausible roughness; believable anatomy; grounded feet and contact shadows; and environmental storytelling. Do not substitute primitive blocks for final character or architecture assets and do not claim a visual upgrade based only on a successful build.

## Story continuity

All art and level work must preserve the established canon in `STORY_BIBLE.md` and `STORY_AND_LEVEL_DIRECTION.md`: Adam Cole, Emily Cole, Graven, the 2009 HELIOS incident, Subject 001, Subject 014, Dr. Victor Hall, and the four existing endings. New content must deepen these events rather than overwrite them.
