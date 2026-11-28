# The Fog Ω — Godot 4 prototype

This is the Godot 4 implementation, kept in the `godot/` directory so it does not overwrite the original Unity project at the repository root.

## Current prototype
- Procedurally generated foggy village blockout.
- Third-person player and follow camera.
- Flashlight.
- Keyboard controls for desktop testing.
- Touch drag controls for Android.
- Android export preset targeting ARM64.

The environment currently uses primitive geometry. Character animation, story events, sound design, collision refinement, and optimization are future milestones.

## Cloud Android build
GitHub Actions workflow: **Build The Fog Godot Android APK**.

It runs on pushes affecting `godot/` or can be started manually from the Actions tab. On success, download the artifact named `The-Fog-Android-APK`.

The first build is a debug-signed prototype APK, not a Play Store release.
