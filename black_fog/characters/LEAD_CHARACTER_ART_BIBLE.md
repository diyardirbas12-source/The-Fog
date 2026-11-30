# BLACK FOG — Lead Character Art Bible
Revision: 2026-11-30
Status: locked design specification; custom production meshes still pending.

This document is the single source of truth for the art team and asset pipeline for Adam Cole and Emily Cole. The generated turnaround sheet is a secondary construction guide. The original in-game reference image remains authoritative for the front/three-quarter appearance.

## 1. Visual identity lock

### Adam Cole
**Read at gameplay distance:** a young adult male survivor, dark tousled hair, short stubble, charcoal hooded jacket, olive-brown backpack, compact pistol.

- Silhouette: lean athletic torso, natural shoulder width, no exaggerated superhero bulk; slightly forward survival-ready posture.
- Head: medium-length dark brown/near-black wavy hair, irregular fringe with loose strands; strong but natural jaw; short even stubble; straight-to-slightly angular nose; focused dark eyes; realistic asymmetry. Avoid clean-shaven face, blond hair, buzz cut, oversized jaw or beauty-model smoothness.
- Skin: light-to-medium neutral complexion, pores and subtle roughness, restrained dirt and small healed/new scratches. Do not overdo blood or scars.
- Outerwear: worn charcoal-black hooded field jacket. Hood must be actual modeled cloth geometry, visible behind/around neck and able to sit naturally when not worn over head. Raised collar, seam lines, cuffs, elbow creases, zipper/placket and layered fabric thickness. Dark inner shirt visible at neck and opening.
- Carry gear: muted olive/brown backpack with volume, shoulder straps over both shoulders, sternum/utility straps and believable attachment points. Backpack must be a separate skinned/parented asset; straps must not float or cut deeply into chest/arms.
- Lower body: dark practical trousers with knee folds, belt and subtle utility details; worn dark boots with sole and ankle shape.
- Wrist: dark watch on left wrist, distinct case and strap.
- Weapon: compact black semi-automatic pistol, separate prop, right-hand grip by default. Keep muzzle/slide/grip dimensions plausible; no weapon fused into fingers.

### Emily Cole
**Read at gameplay distance:** a young adult female survivor, loose tied-back brown hair, distinctive worn burgundy jacket, muted backpack, pump-action shotgun.

- Silhouette: slim athletic build, natural shoulder/hip proportions and realistic anatomy; no exaggerated stylization.
- Head: medium/dark brown hair tied back loosely, uneven flyaway strands and face-framing locks; youthful face, expressive dark eyes, natural brows and skin detail. Avoid rigid helmet hair, polished salon styling or a generic doll face.
- Skin: natural light-to-medium complexion consistent with the reference; pores, subtle grime and small scratches, not excessive gore.
- Outerwear: distinctive deep burgundy/red hooded jacket, visibly separate from inner dark charcoal shirt. Hood geometry, seams, stitching, worn cuffs, folds at elbows/waist and subtle weathering are required. The red must remain recognizably burgundy under cool night lighting.
- Carry gear: brown/olive backpack, separate model with broad straps and correct shoulder contact. Straps must deform/attach convincingly during arm movement.
- Lower body: dark practical trousers with natural knee/seat folds; rugged dark boots.
- Weapon: separate black pump-action shotgun with stock, receiver, barrel and fore-end/pump clearly modeled. Two-hand grip: dominant hand at grip/trigger, support hand on fore-end. Include aim, fire and pump/reload poses; fingers must not pass through geometry.

## 2. Shared physical specification

- Target in-game height: Adam 1.80 m; Emily 1.68 m (artist may adjust within 2 cm after comparison to the reference).
- Units: meters; character forward axis must be consistent with the current Godot player controller; feet on ground plane at local Y=0.
- Realistic human proportions; hands and feet must be anatomically sized, not mitten-like.
- Separate mesh/material slots for skin, eyes, hair, jacket, inner shirt, trousers, boots, backpack, straps, watch and weapons wherever practical.
- Use PBR materials: base color, normal, roughness; metallic only where physically appropriate. Avoid plastic skin, uniformly glossy cloth and over-sharp grunge.
- Texture targets: 2K for head/body/clothing hero assets; 1K for small accessories/props; use packed ORM where supported. Mobile LODs and texture compression are mandatory.
- Hair should use groom cards/mesh strands suitable for mobile, with silhouette preserved at gameplay distance. Avoid transparent overdraw-heavy hair.
- Use restrained microdetail: fabric weave, seam normals, leather wear, metal edge roughness and skin roughness variation.

## 3. Rig and attachment contract

- Humanoid skeleton with pelvis, spine chain, chest, neck, head, clavicles, upper/lower arms, hands, finger chains, thighs, calves and feet; consistent bone naming documented in the export.
- Skin weights must preserve shoulder volume, elbows, wrists, hips and knees. Validate with extreme bend poses before export.
- Required sockets / named attachment nodes:
  - Adam: `hand_r_weapon`, `backpack_root`, `watch_l`.
  - Emily: `hand_r_weapon`, `hand_l_support`, `backpack_root`.
- Weapons remain independent scenes/resources and can be equipped/unequipped. Never bake weapon geometry into hand or body meshes.
- Backpack and straps must follow torso motion without penetrating shoulders; use skinned straps or carefully weighted attachment pieces.

## 4. Animation deliverables

Both: `idle`, `walk`, `run`, `turn_left`, `turn_right`, `crouch_idle`, `crouch_walk`, `hit_react`, `interact`, `death`.
Adam additionally: `pistol_aim`, `pistol_fire`, `pistol_reload`, `pistol_lower`.
Emily additionally: `shotgun_aim`, `shotgun_fire`, `shotgun_pump`, `shotgun_reload`, `shotgun_lower`.
- Root motion policy must match the existing controller (in-place locomotion unless the project explicitly adopts root motion).
- Feet must not skate during idle/locomotion; no weapon snapping between transitions.
- Emily's support hand must remain on the shotgun fore-end during aim/fire/pump transitions. Adam's right hand must maintain a plausible pistol grip.

## 5. Export and Godot integration

- Deliver `adam_cole.glb` and `emily_cole.glb` under `black_fog/assets/characters/`.
- Export embedded PBR textures, skeleton and all clips. No external absolute paths.
- Keep a source project (Blender .blend or equivalent) and a README listing source assets, licenses, modifications, generator/version and export settings.
- Verify GLB v2, meshes, materials, skin, skeleton, animation clips and named sockets before Godot import.
- Godot scene tests must instantiate each GLB, inspect Skeleton3D and AnimationPlayer, confirm required clips and verify socket transforms.
- Capture actual Godot renders: face close-up, front, 3/4, side, rear, idle, walk/run, crouch and weapon pose. Compare with reference; do not use concept-sheet images as proof of model quality.

## 6. Pass/fail checklist

A character is **not accepted** until every item passes:
1. Face/hair silhouette is reviewed against the original reference.
2. Distinctive clothing layers and color read correctly under game lighting.
3. Backpack volume and straps are present and correctly attached.
4. Hands, fingers and weapons are separate and correctly aligned.
5. Rig deforms cleanly at all major joints.
6. Required animation clips exist and play without errors.
7. No floating props, mesh intersections, foot sliding or weapon-hand separation in the review set.
8. Mobile LOD/material/texture budget is checked on Android-class hardware.
9. Actual Godot screenshots and asset provenance are stored with the release review.

## 7. Honest status

The current Ara3D JSON presets are procedural approximations. They do not reconstruct the reference face or all garment/prop geometry. Until custom meshes and the checks above are complete, neither lead may be labelled reference-matched, final, or production-approved. This specification does not itself create GLB geometry.