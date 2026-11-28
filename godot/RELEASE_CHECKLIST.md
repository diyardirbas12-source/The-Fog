# THE FOG Ω — Android Release Checklist

Current target: **0.9.0 release candidate**  
Package ID: `org.diyardirbas.thefog`  
Target ABI: `arm64-v8a`  
Engine: Godot 4.3

## Automated build
- [x] Godot headless editor import and script validation passed in CI.
- [x] Main scene headless launch passed in CI.
- [x] Imported model geometry checks passed in CI.
- [x] Android debug APK export completed in CI.
- [x] Debug APK artifact uploaded for QA.
- [x] Version metadata raised to 0.9.0 / version code 9.
- [x] Optional release AAB signing workflow added; requires owner-configured GitHub Actions secrets.
- [ ] Verify the new release workflow run after the latest workflow commit.
- [ ] Configure release signing secrets and produce a signed AAB.

## Required before public release
- [ ] Install and test on physical Android devices, including the target Infinix device.
- [ ] Complete a full playthrough from start to ending; test clue pickup, interaction, enemy, combat, defend, dodge, flashlight, pause, restart, and evidence notebook.
- [ ] Verify the live 3D avatar matches the playable character and renders correctly.
- [ ] Verify player feet remain grounded on flat terrain and slopes; test collision and all buildings.
- [ ] Profile FPS, memory, heat, loading time, and crashes on low/mid-range devices.
- [ ] Check UI safe areas, aspect ratios, text legibility, touch targets, and audio levels.
- [ ] Audit exported manifest permissions and bundled SDKs; complete Google Play Data safety form.
- [ ] Review asset licenses and keep source/license records for all shipped assets.
- [ ] Host the final privacy policy at a public HTTPS URL and add publisher contact details.
- [ ] Prepare store icon, feature graphic, screenshots, description, content rating, and localized listing.
- [ ] Confirm Google Play target API and current submission requirements at release time.
- [ ] Back up release keystore and credentials securely; never commit them.
- [ ] Upload signed AAB to Play Console internal testing, then complete staged testing before production.

## Important status
A successful GitHub Actions build proves import, configured headless checks, and export only. It does **not** establish visual quality, device compatibility, store-policy compliance, or production readiness. Do not describe this build as approved for public release until every required item above is complete.
