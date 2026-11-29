# Character, creature and interior asset acceptance gate

This gate distinguishes imported production assets from procedural placeholders. A successful download is not enough: each file must import, contain the expected geometry/rig/animation data, and pass the Godot scene-level smoke test.

## Dedicated human cast

| Character | Build output | Design intent and in-game use |
|---|---|---|
| Adam Cole | assets/characters/adam_cole.glb | Early-thirties investigator; rain-darkened field jacket, practical trousers and boots. Main playable third-person character. |
| Emily Cole | assets/characters/emily_cole.glb | Younger sister / Subject 014. Do not show a stable full-body image before Room 014; the model is reserved for the sustained final reconstruction. |
| Dr. Victor Hall | assets/characters/victor_hall.glb | Mature neurologist in a restrained clinical coat. Memory projection in the Other Town, not a conventional live boss. |
| Mara Voss | assets/characters/mara_voss.glb | Missing Graven dispatcher in practical emergency-service clothing. Appears only as a recorded memory echo when her police/metro evidence is inspected. |
| Elias Rook | assets/characters/elias_rook.glb | HELIOS maintenance engineer in workwear. Appears only as a recorded memory echo when his maintenance note is inspected. |

The five profiles are generated from separate Ara 3D Gen presets and authored parameter files in characters/*.json. The build pins Ara 3D Gen CLI 0.9.0, medium detail and a game skeleton; it exports locomotion and appropriate emote/action clips. This is a repeatable generated cast, not five commissioned photogrammetry scans. Visual review is still required before describing the cast as photorealistic.

## Animated horror creatures

| Creature | Build output | Required clips |
|---|---|---|
| Zombie Walker | assets/creatures/zombie_walker.glb | Idle, Walk, Run, Attack, Bite, Hit, Death, Scream |
| Zombie Runner | assets/creatures/zombie_runner.glb | Idle, Walk, Run, Attack, Bite, Hit, Death, Scream |
| Zombie Brute | assets/creatures/zombie_brute.glb | Idle, Walk, Run, Attack, Bite, Hit, Death, Scream |

The three creatures use the same humanoid skeleton naming, allowing the existing pursuit state machine to switch between walker, runner and brute variants as the clue count advances. Their animation clips are authored in the source GLBs; movement remains driven by the Godot character controller.

## Imported interior props

| Area | Imported models |
|---|---|
| Police station | Office Desk, Office Chair, Desktop Computer Set, Fire Exit Doors |
| Metro | Metro Car, Fire Exit Doors |
| St. Mary Hospital | Hospital Bed, IV Drip Stand, Patient Monitor, Wheelchair, Crash Cart, Ventilator, Fire Exit Doors |
| HELIOS | Office Desk, Office Chair, Desktop Computer Set, Steel Security Door |

These assets replace several former box/capsule props. Room shells, floors, some cabinets, containment pods, corridors and many architectural surfaces remain procedural; this gate does not claim the entire building architecture has been replaced.

## Automated acceptance

- scripts/audit_glb_assets.py validates GLB headers/chunks, mesh/material counts, skins, animation counts and required clip names. It fails the build if a required cast member, creature or prop is absent or structurally incomplete.
- scripts/testing/character_asset_smoke.gd instantiates every cast/creature/prop scene in Godot and checks mesh instances, Skeleton3D nodes, AnimationPlayers and required clips.
- Android CI imports the assets, launches the game under Forward+ and Mobile renderers, runs the scene smoke test, validates chapter gates and exports the APK.
- A green CI result verifies structural import/runtime conditions. It does not prove that faces, proportions, skinning, animation transitions, lighting or collision look correct in every camera angle.

## Licence and release rules

- Ara 3D Gen source is MIT; its MakeHuman base data is identified as CC0. Preserve each generated ZIP's included licence/credit material. CMU permits inclusion in commercially sold products but prohibits reselling its motion data itself, including converted data; the required acknowledgement is included in ASSET_CREDITS.txt.
- Vinish zombie and interior assets are CC BY 4.0. Their attribution is included in ASSET_CREDITS.txt and the in-game اعتمادات الأصول والتراخيص panel.
- Every release must retain ASSET_CREDITS_AND_PROVENANCE.md, the in-game credit text and the generated SHA-256 manifest.
- Never substitute a missing human or creature with a capsule/low-poly toy model and then report the asset gate as passed.
