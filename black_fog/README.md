# BLACK FOG Ω — Android Survival Horror

A separate Godot 4.3 project based on the original story "الضباب الأسود". It is kept in its own folder so the existing The Fog project remains intact.

## Target
- Android ARM64, landscape, Godot 4.3 / GL Compatibility.
- Third-person exploration, flashlight, sprint, evidence collection, enemy pursuit, mobile controls and Arabic story text.
- The CI workflow downloads the rigged human and environment GLB assets and validates them before exporting a debug APK.

## Build
Run the GitHub Actions workflow **Build BLACK FOG Android APK**. The APK is a QA/debug build, not a Play Store release.

## Important
The 1 GB figure is a maximum allowance, not a target to fill. The first playable build uses optimized assets and procedural environment details. Final visual quality, frame rate, touch usability, and thermal behavior must still be checked on a physical Android device.
