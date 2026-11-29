# BLACK FOG Ω — Third-party asset credits and licence record

This file records the source and licence of assets fetched by the Android build. Keep the upstream pages and licence evidence with every release.

## Human cast — Ara 3D Gen

- Generator: Ara 3D Gen, https://github.com/olatunde85/3d-gen
- Generator code licence: MIT.
- Human base data: MakeHuman dataset, CC0.
- Motion source: CMU Graphics Lab Motion Capture Database, as described by Ara 3D Gen.
- Generated outputs: Adam Cole, Emily Cole, Dr. Victor Hall, Mara Voss and Elias Rook.
- Build: Ara 3D CLI 0.9.0, medium detail, game rig, selected locomotion / emote / combat clips.
- The generated GLBs are build outputs; their exact filenames and SHA-256 hashes are recorded in `assets/SHA256SUMS.txt`.

## Animated horror creatures — CC BY 4.0

All models below are by vinish.dev and are permitted for commercial use under Creative Commons Attribution 4.0. Required credit:

**3D zombie models by vinish.dev — https://vinish.dev/free-3d-models/zombies/ — CC BY 4.0.**

- Zombie Walker: https://vinish.dev/free-3d-models/zombies/ (GLB: `zombie-walker.glb`)
- Zombie Runner: https://vinish.dev/free-3d-models/zombies/ (GLB: `zombie-runner.glb`)
- Zombie Brute: https://vinish.dev/free-3d-models/zombies/ (GLB: `zombie-brute.glb`)

These models include a 65-bone humanoid rig and Idle, Walk, Run, Attack, Bite, Hit, Death and Scream clips. The build must preserve the GLB skeleton and clips.

## Interior props and metro car — CC BY 4.0

All models below are by vinish.dev and are permitted for commercial use under Creative Commons Attribution 4.0. Required credit:

**3D interior props and metro car by vinish.dev — https://vinish.dev/free-3d-models/ — CC BY 4.0.**

- Hospital Bed, IV Drip Stand, Patient Monitor, Wheelchair, Crash Cart and Ventilator: https://vinish.dev/free-3d-models/hospital-room/
- Metro Car: https://vinish.dev/free-3d-models/trains/
- Desktop Computer Set: https://vinish.dev/free-3d-models/computers/
- Office Desk and Office Chair: https://vinish.dev/free-3d-models/furniture/
- Fire Exit Doors and Steel Security Door: https://vinish.dev/free-3d-models/doors/

## Existing environment and surface assets

- Tevy Casual Walker / Village House / Red Cottage / Timber Frame House / Norway Spruce / Spooky Tree assets used by the build: Tevy states CC0 1.0 on the source catalogue. Do not reintroduce the old generic walker as the production monster.
- Road001, Concrete049 and WoodFloor051 PBR maps: ambientCG, CC0 1.0.

## Release obligations

- Preserve this file in the shipped credits/about screen or include it in the release package.
- Keep the source URLs, licence evidence, download date, exact upstream version, and SHA-256 sums for every downloaded or generated asset.
- A successful CI download does not by itself prove a visual-quality pass. Character identity, proportions, animation transitions, collision fit, scene lighting and mobile performance still require runtime review.
- Do not claim photorealism or a final commercial release until visual QA, all asset audits, Android release signing and physical-device tests pass.
