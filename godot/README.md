# THE FOG Ω — playable vertical-slice prototype

Godot 4.3 · Android ARM64 · Landscape · Third-person psychological horror

## Current playable systems
- Foggy village environment generated from meshes and procedural materials.
- Third-person camera, mobile touch movement/look, keyboard support.
- Flashlight toggle and sprint button.
- Basic procedural walk cycle for the player placeholder.
- Three collectible story clues with proximity interaction.
- A simple pursuer activated after the first clue.
- Main menu, pause/resume, restart, and chapter-ending screens.
- Procedurally generated low-volume ambient drone.
- House doorway collision layout and reachable clue/ending locations.
- Short chapter objective and ending trigger.
- Android landscape export preset and GitHub Actions APK build.

## Build status and limitations
The CI pipeline validates GDScript parsing, launches the main scene headlessly, and exports a debug-signed ARM64 APK. This does not replace testing on a physical Android device; touch behavior, frame rate, heat, audio playback, and installation must still be checked on target hardware.

## Important scope and limitations
This is a playable prototype/vertical slice, not a finished commercial game. Characters and buildings are still procedural low-poly geometry; there are no imported professional character models, motion-captured animations, voice acting, authored soundtrack, cinematic cutscenes, save slots, localization menu, or device-specific performance certification yet. The pursuer is a simple prototype AI, not a complete stealth/navigation system.

## Build from Chrome
Open the repository Actions tab and run **Build The Fog Godot Android APK**, or push a change under `godot/`. Download the `The-Fog-Android-APK` artifact after the job succeeds.

The artifact is a debug-signed APK for testing. A release build requires a private release keystore and secure signing secrets; never commit those secrets to the repository.
