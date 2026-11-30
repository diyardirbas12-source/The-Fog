# Adam Cole & Emily Cole — turnaround-to-3D production plan

## Current visual deliverable

A supplementary two-character turnaround concept sheet was generated in this conversation on 2026-11-30. It shows Adam and Emily in front, side and rear views, plus weapon poses. It is concept artwork only: it is not a mesh, rig, texture set, or proof of exact likeness. The authoritative appearance source remains the supplied in-game reference image documented in `CHARACTER_REFERENCE_MATCH_SPEC.md`.

## Locked design targets

### Adam Cole
- Adult, lean/athletic realistic proportions.
- Thick, tousled dark-brown/near-black medium-length hair; short dark stubble.
- Worn charcoal/black hooded field jacket, dark shirt, dark trousers and rugged boots.
- Muted olive/brown backpack with broad shoulder straps, waist belt and separate dark wristwatch.
- Pistol is a separate attachable prop; do not merge it into the hand mesh.

### Emily Cole
- Young adult, slim/athletic realistic proportions.
- Medium-brown hair in a loose tied-back style with flyaway strands.
- Worn deep-red/burgundy hooded jacket over a dark shirt, dark trousers and rugged boots.
- Muted brown/olive backpack with natural shoulder straps.
- Pump-action shotgun is a separate prop with two-hand grip alignment.

## Required 3D production stages

1. **Reference breakdown:** create front, rear, left/right profile and 3/4 views from the supplied image; resolve unseen details conservatively and keep a record of assumptions.
2. **Base meshes:** create two distinct realistic human meshes with correct proportions and facial forms. Do not use a generic preset as a claimed likeness match.
3. **Wardrobe and props:** model jackets/hoods, backpacks, straps, watch, pistol and shotgun as separate meshes or attachable props.
4. **Materials:** author skin, hair, cloth, leather, metal and weathering materials with physically plausible roughness/normal detail.
5. **Rigging:** humanoid skeleton with clean shoulder, elbow, wrist, hip, knee and ankle deformation; facial rig/blendshapes where available.
6. **Animation:** idle, walk, run, turn, crouch, interaction and combat for Adam; matching locomotion plus two-handed shotgun aim, fire and reload for Emily.
7. **Godot integration:** export GLB, import into the existing Godot project, bind props to hand sockets, verify scale/orientation and remove placeholder fallback only after validation.
8. **Visual QA:** render actual imported GLBs from front, 3/4, side and rear; compare them side-by-side with the authoritative reference. Test all required animations for clipping, floating accessories and weapon grip errors.

## Current implementation boundary

The pinned Ara3D preset pipeline in the Android workflow can generate procedural humanoid GLBs, but its documented parameters do not provide image-conditioned facial identity, backpack geometry, Adam's exact hooded jacket construction, or Emily's pump-action shotgun. Updating JSON colors or presets cannot satisfy the custom-model acceptance gate. The concept sheet must not be presented as a completed 3D character asset.

## Build policy

Do not trigger an Android APK build as part of this character-art stage. First complete and visually inspect the character GLBs; run the Android build only when explicitly requested.
