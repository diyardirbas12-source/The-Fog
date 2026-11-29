# BLACK FOG Ω — Commercial asset and visual-quality gate

This file is the release-control record for the Godot 4.3 Android project. A free download is not automatically a commercial-use licence. Every asset needs an explicit source, version, licence, attribution record and reproducible hash.

## Human cast generation

The Android workflow generates five distinct, parameterized human models from authored JSON profiles in black_fog/characters/:

- Adam Cole — adam_cole.json / assets/characters/adam_cole.glb
- Emily Cole — emily_cole.json / assets/characters/emily_cole.glb
- Dr. Victor Hall — victor_hall.json / assets/characters/victor_hall.glb
- Mara Voss — mara_voss.json / assets/characters/mara_voss.glb
- Elias Rook — elias_rook.json / assets/characters/elias_rook.glb

Source: Ara 3D Gen, https://github.com/olatunde85/3d-gen
Pinned CLI: 0.9.0.
Generator code licence: MIT.
Human base data: MakeHuman CC0, as documented by Ara 3D Gen.
Motion source: CMU Graphics Lab Motion Capture Database (https://mocap.cs.cmu.edu/). CMU permits inclusion in commercially sold products but prohibits reselling the motion data itself, even in converted form. The required acknowledgement is included in ASSET_CREDITS.txt. The build extracts and packages the Ara ZIP's licence and credit notices for every generated character.

The models are generated at medium detail with a game rig and selected clips. They are intended to give the cast consistent scale and rig conventions while preserving different presets, clothing, hair and age profiles. They are not commissioned scans or a claim of photorealism. Godot visual QA must confirm that the actual generated faces, clothes, skinning and animation quality meet the game's final art target.

## Rigged creatures — CC BY 4.0

All three zombie models are by vinish.dev and may be used commercially with attribution:

3D zombie models by vinish.dev — https://vinish.dev/free-3d-models/zombies/ — CC BY 4.0.

- Zombie Walker: https://vinish-models.pages.dev/zombies/zombie-walker.glb
- Zombie Runner: https://vinish-models.pages.dev/zombies/zombie-runner.glb
- Zombie Brute: https://vinish-models.pages.dev/zombies/zombie-brute.glb

The source catalogue documents humanoid rigs and Idle, Walk, Run, Attack, Bite, Hit, Death and Scream clips. The runtime controller switches between the three visual variants and drives the authored clips. Source licence and credits are recorded in ASSET_CREDITS.txt.

## Interior models — CC BY 4.0

All models below are by vinish.dev; commercial use is permitted under CC BY 4.0 with attribution:

- Hospital Bed, IV Drip Stand, Patient Monitor, Wheelchair, Crash Cart and Ventilator: https://vinish-models.pages.dev/hospital-room/
- Metro Car: https://vinish-models.pages.dev/trains/metro-car.glb
- Desktop Computer Set: https://vinish-models.pages.dev/computers/desktop-computer-set.glb
- Office Desk and Office Chair: https://models.vinish.dev/furniture/
- Fire Exit Doors and Steel Security Door: https://vinish.dev/free-3d-models/doors/

These replace selected procedural props in the police station, metro, hospital and HELIOS. The building shells, walls, floors, some furniture, containment pods and architectural details are still partly procedural; the project must not claim that every interior has become a fully authored architectural environment.

## Existing environment and PBR sources

- Village House, Red Cottage, Timber Frame House, Norway Spruce and Spooky Tree from Tevy: source catalogue states CC0 1.0.
- Road001, Concrete049 and WoodFloor051 from ambientCG: CC0 1.0.

## Automated release gates

1. Download every model from the pinned source URLs and record SHA-256 sums in assets/SHA256SUMS.txt.
2. Run scripts/audit_glb_assets.py: all five human characters, three animated zombies and twelve interior props must be present, have valid GLB containers, meshes/materials, and the required skins/animation clips.
3. Run scripts/testing/character_asset_smoke.gd in Godot: every character and creature must instantiate with a Skeleton3D and AnimationPlayer; every prop must instantiate with mesh geometry.
4. Launch the project under Godot Forward+ and Mobile renderers and check for parse/import/runtime errors.
5. Inspect rendered screenshots and animation playback for anatomy, proportions, facial features, material response, clipping, feet grounding and lighting.
6. Test the final Android build on physical devices for FPS, memory, heat, controls, touch layout and long-session stability.
7. For Play Store release, configure the owner's permanent Android signing key and verify the signed release APK/AAB. CI's debug APK is not a commercial release.

## Visual target and known limits

BLACK FOG is grounded survival horror. Keep human anatomy believable, materials restrained and weathered, scale consistent, feet grounded and silhouettes readable in low light. No chibi, toy-like or visibly blocky models are acceptable.

A passing GLB parser or CI smoke test proves structural validity, not photorealism. The new Ara-generated cast and CC BY zombie models must still be visually inspected in Godot. Imported furniture and medical/metro equipment improve scene specificity, but the project still contains procedural architecture and has not been certified on a physical Android device.

## Story continuity

Preserve Adam Cole, Emily Cole, Graven, the 2009 HELIOS incident, Subject 001, Subject 014, Dr. Victor Hall, Mara Voss, Elias Rook and the four endings. Emily's stable full-body appearance is reserved for Room 014; Hall remains a memory projection rather than a conventional live boss; Mara and Elias remain evidence/recording characters, not playable party members.
