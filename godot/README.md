# THE FOG Ω — Release Candidate 0.9.0

Godot 4.3 · Android ARM64 · Landscape · Third-person psychological horror

## Current build contents
- Third-person Android controls: movement, camera look, sprint, flashlight, interact, attack, defend, dodge, and evidence notebook.
- Foggy village environment with imported house and tree models plus procedural fallbacks.
- Imported rigged human protagonist; the HUD portrait is rendered from a duplicate of the same 3D hero model so the face and outfit remain consistent.
- Three story clues, pursuer encounter, pause/restart flow, and chapter ending.
- Mobile-oriented GL Compatibility renderer and ARM64 export target.

## Build and verification
The GitHub Actions workflow:
1. Downloads and validates the GLB source assets.
2. Converts compressed GLB assets for Godot compatibility.
3. imports the project and checks GDScript parsing and main-scene startup.
4. Audits imported house/tree/hero geometry.
5. Exports a debug-signed ARM64 APK for installation testing.

A successful CI run proves that the project imported, passed the configured headless checks, and exported. It does **not** prove visual correctness, stable frame rate, touch usability, thermal behavior, or crash-free play on physical phones.

## Release status
**Release candidate — not yet approved for public store submission.**

The current APK is debug-signed and intended for QA only. Google Play publication requires:
- A private, backed-up release keystore and secure GitHub Actions secrets.
- A signed Android App Bundle (AAB), not the debug APK.
- Physical-device testing across supported Android versions and screen sizes.
- Store listing assets, age/content rating answers, data-safety declarations, and a publicly accessible privacy policy.
- Final review of all third-party asset licenses and package metadata.

Never commit keystores, passwords, signing keys, or upload credentials to this repository.

## Release signing secrets
The workflow can produce a signed AAB when these GitHub Actions repository secrets are configured:
- `GODOT_RELEASE_KEYSTORE_BASE64`: Base64-encoded release keystore file.
- `GODOT_RELEASE_KEYSTORE_PASSWORD`: keystore password.
- `GODOT_RELEASE_KEY_ALIAS`: signing key alias.
- `GODOT_RELEASE_KEY_PASSWORD`: signing key password.

Back up the keystore and passwords securely. Losing the signing key can prevent updates to the published app.

## Privacy and data
The Godot gameplay project currently contains no analytics, advertising SDK, account system, or game-server integration. Verify the final exported package and all enabled Android permissions before completing Google Play's Data safety form. The draft privacy notice is in `PRIVACY_POLICY.md`; it must be hosted at a public URL before store submission.

## Project limitations to resolve before 1.0
- Complete playthrough testing on real Android hardware.
- Confirm the avatar render, player grounding, collision, and combat interactions visually.
- Performance profiling on low-memory devices; adjust texture/model budgets if needed.
- Verify audio levels, UI scaling, safe areas, and touch targets.
- Final store artwork, screenshots, icon, localized listing, and content rating.
