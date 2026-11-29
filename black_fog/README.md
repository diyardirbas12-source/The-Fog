# BLACK FOG Ω — Android Survival Horror

A separate Godot 4.3 project based on the original story "الضباب الأسود". It is kept in its own folder so the existing The Fog project remains intact.

## Target
- Android ARM64, landscape, Godot 4.3 / Mobile renderer on Android; Forward+ for desktop validation.
- Third-person exploration, flashlight, sprint, crouch, evidence journal, limited ammunition and touch controls.
- Campaign route: Graven → Police Station → abandoned Metro → St. Mary Hospital → HELIOS → Level Seven → Nightmare Corridor → Other Town → Room 014 → Memory Core.
- Existing puzzle order and four endings are preserved.
- The story remains centered on Adam, Emily, Subject 001, Subject 014 and the 2009 HELIOS incident.

## Cast and creatures
- Five separate human cast assets are generated at build time from authored Ara 3D Gen profiles: Adam Cole, Emily Cole, Dr. Victor Hall, Mara Voss and Elias Rook.
- Adam is the playable character; Emily's stable full-body image is reserved for Room 014; Hall appears as a memory projection in Other Town; Mara and Elias appear only as recorded memory echoes when their evidence is examined.
- Three rigged zombie variants (Walker, Runner and Brute) are imported with authored Idle, Walk, Run, Attack, Bite, Hit, Death and Scream clips. The existing pursuit AI selects a visual variant as the investigation advances.

## Interior asset pass
- Police Station: imported office desk, chair, computer set and openable fire-exit door assembly.
- Metro: imported full-scale metro car placed on the existing track bed, plus a modeled fire-exit door assembly.
- St. Mary Hospital: imported hospital beds, IV stands, patient monitors, wheelchair, crash cart, ventilator and fire-exit door assembly replace several primitive placeholder props.
- HELIOS: imported office desk, chair, computer set, openable fire-exit door and a steel security door at the containment vestibule.
- The architecture is not fully replaced: walls, floors, containment pods, corridors and some set dressing remain procedural. This is explicitly tracked in COMMERCIAL_ASSET_AUDIT.md.

## Build and verification
Run the GitHub Actions workflow **Build BLACK FOG Android APK**. It:
1. Downloads CC0 exterior models and PBR maps.
2. Generates the five human cast models using pinned Ara 3D Gen CLI 0.9.0.
3. Downloads three CC BY 4.0 animated zombies and twelve CC BY 4.0 interior props.
4. Converts supported GLB compression for Godot and records SHA-256 manifests.
5. Runs strict GLB structure/rig/clip checks and a Godot scene-level smoke test.
6. Imports the project, launches Forward+ and Mobile smoke tests, validates story progression and exports an Android APK.

The title screen includes a scrollable asset-credit panel. The detailed provenance and licence record is in ASSET_CREDITS_AND_PROVENANCE.md.

## Release status and limitations
A green CI run confirms import, structural asset checks, scene instantiation, renderer startup and APK packaging. It does not prove photorealism or physical-device performance. The human cast is generated, not commissioned; the zombie assets are licensed CC BY 4.0; and some architecture remains procedural. Before commercial distribution, inspect the actual rendered models and animations, test on physical Android devices, verify all third-party notices, and configure the owner's permanent Android signing key. A debug-signed APK is not a Play Store release.
