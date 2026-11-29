# BLACK FOG Ω — Android Survival Horror

A separate Godot 4.3 project based on the original story "الضباب الأسود". It is kept in its own folder so the existing The Fog project remains intact.

## Target
- Android ARM64, landscape, Godot 4.3 / Forward Mobile on Android; Forward+ for desktop validation.
- Third-person exploration, flashlight, sprint, evidence journal, limited ammunition, mobile controls and Arabic story text.
- Campaign route: Graven exterior → Police Station → abandoned Metro → St. Mary Hospital → HELIOS facility → Level Seven reconstructed family home → Nightmare Corridor → Room 014 neural interface.
- Puzzle gates: police records, metro switch sequence A-C-B, patient archive evidence check, and HELIOS relay sequence 001-014-2009.
- Extended story chapters: Level Seven, the reconstructed family home, and Room 014, Emily's neural interface.
- Expanded environment pass: seamless procedural grime on concrete surfaces, faded lane markings, curbs, storm drains, mobile-scaled rain and distant lightning flashes.
- Six distinct interior dress passes with room-specific hospital equipment, police records furniture, metro platform props, family-home furniture and neural interface beds.
- Four finale choices: RESTORE, PURGE, TRANSFER, and SEPARATE.
- Enemy perception combines directional field of view, obstruction-aware sight rays, flashlight exposure, sprint/walk noise radii, last-known-position investigation and a timed search phase.
- Stealth movement: crouch mode suppresses movement noise; sprinting is audible at substantially longer range.
- Combat: shots use an obstruction-aware ray query; enemy attacks have a visible reaction window before damage is applied.

## Build
Run the GitHub Actions workflow **Build BLACK FOG Android APK**. It downloads the character/environment GLB assets, imports and runs the project headlessly, validates campaign code markers, exports a debug APK, and uploads it as an artifact.

## Visual and QA status
Interior rooms are currently procedural geometry with collision, props, lights, signs and room-specific layouts. The narrative transitions are in-engine fade cards rather than fully animated cinematics. Enemy navigation remains direct pursuit rather than a navigation-mesh system. The current stealth/perception model is a lightweight state machine, not a full sensory simulation or multi-enemy director. The complete remaining story chapters and physical-device performance certification are not yet finished.

The APK produced by CI is an installable QA/debug build, not a Play Store release. Check frame rate, thermal behavior, controls and visual quality on a physical Android device before distribution.

## Environmental realism update

The current mobile build adds a lightweight environmental dressing layer:
- Localized GPU rain follows the player rather than simulating weather across the entire map.
- Rain-wet puddle surfaces use restrained alpha, roughness and metallic response.
- Small street debris and steel drums break up otherwise empty road edges.
- Police, metro, hospital and HELIOS interiors receive floor-wear marks, exposed conduit runs and practical fluorescent fixtures.
- Interior lights use subtle, deterministic flicker to create unstable power without expensive real-time shadow maps.

These are procedural Godot 4.3 effects designed for Forward Mobile on Android. They improve atmosphere but are not a substitute for scanned PBR texture sets, authored architectural meshes, animation capture, or device-specific visual QA. The Android workflow now checks that the realism layer is present before export.

## Extended story chapters

The HELIOS memory core now opens two additional explorable interiors. Level Seven reconstructs Adam's family home and reveals that Subject 001 is his original body while the playable Adam is a memory reconstruction. Room 014 exposes Dr. Victor Hall's confession and Emily's repeated memory copies. The final choice is locked until both story records are examined. These are new procedural narrative spaces, not photogrammetric environments or fully motion-captured cinematics.


## PBR texture assets

The Android build now packages 2K PBR maps for asphalt (Road001), weathered concrete (Concrete049), and family-home wood flooring (WoodFloor051), including color, OpenGL normal and roughness maps. These source materials are released by ambientCG under CC0, so they can be used and redistributed without attribution. Texture downloads are part of the reproducible CI build and increase the APK size.


## Nightmare Corridor chapter

A seventh explorable interior now sits between Level Seven and Room 014. Its red-lit corridor uses broken memory arches, exposed conduits and fractured mirror props. Three echo terminals must be activated in the order Emily (E) → Adam (A) → 014 before the Room 014 gate opens. The corridor is an authored procedural layout, not a fully modeled surreal environment.

## Stealth and combat update

The player can toggle crouch from the on-screen **تسلل** control (or hold Ctrl on desktop). Crouching reduces movement speed and suppresses movement-noise detection. Walking creates a short-range sound stimulus; sprinting creates a longer-range stimulus. The Hollow uses a forward field of view and a ray test against level geometry; an active flashlight makes Adam easier to detect. After losing sight or reaching a sound source, the creature searches briefly before dropping alert. Melee attacks now telegraph before applying damage, allowing the player to retreat. Firearm hits are checked against physical line of sight so walls can block shots.

## Current limitations

- The seven interiors are still assembled from procedural geometry and props; the project does not yet contain a complete set of bespoke, scanned architectural assets.
- Narrative scenes use in-engine text overlays and camera movement, not full character performance capture or voice acting.
- The enemy uses direct movement and a single-creature encounter model; no navigation mesh, multi-enemy director, or advanced cover-search system is implemented.
- CI validates import, script parsing, runtime startup, feature markers and Android export. It does not certify performance on a physical Android handset.


## Other Town and Hall confrontation

The Nightmare Corridor now leads to a separate Other Town memory-space. A saved story gate requires Adam to confront Dr. Victor Hall's unstable memory projection before Room 014 can be entered. The encounter reveals the external backup and second-core clue while preserving Emily's agency and the four existing endings.

## Character and creature asset audit

CI now runs `scripts/audit_glb_assets.py` after downloading and converting the current GLB assets. It reports whether each dedicated cast/creature file exists and whether it contains glTF skin and animation data. The report is diagnostic: missing Emily, Hall, Mara, Elias and dedicated monster assets are not silently substituted with low-quality models. See `CHARACTER_CREATURE_ASSET_GATE.md` for the acceptance rules and current gaps.
