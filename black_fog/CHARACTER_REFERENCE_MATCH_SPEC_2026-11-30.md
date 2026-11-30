# Adam Cole & Emily Cole — updated visual reference lock (2026-11-30)

Status: the uploaded 1536x864 night-street image is now the primary visual reference for the two leads. This is a design brief for the art pipeline; it is not proof that the current generated GLBs already match.

## Adam Cole — male lead

- Adult man, lean/athletic build, realistic human proportions.
- Thick, medium-length dark brown/near-black hair, naturally wavy and tousled, with loose strands over the forehead; do not use the former blond centre-parted hairstyle.
- Light-to-medium stubble, strong jaw, straight nose, focused and alert expression; realistic skin texture and subtle grime/scarring.
- Weathered charcoal/near-black hooded field jacket, layered over a dark shirt; visibly padded/creased fabric, worn seams and cuffs.
- Olive-brown tactical backpack with broad shoulder straps crossing the chest; straps must conform to the torso and deform naturally.
- Dark practical trousers, belt, dark wristwatch and worn field footwear.
- Main weapon reference: compact black semi-automatic pistol, held as a separate prop with correct grip and trigger-hand alignment. It must not be fused to the hand mesh.

## Emily Cole — female lead

- Young adult woman, slim/athletic build, realistic anatomy and proportions.
- Medium/dark brown hair tied back in a loose practical ponytail, with loose wavy face-framing strands; no rigid helmet-like hair.
- Youthful natural face, expressive eyes, subtle dirt/scratches and a frightened but alert expression.
- Distressed deep burgundy/red hooded jacket with realistic fabric folds, seams, worn cuffs and dark staining; dark charcoal shirt underneath.
- Dark practical trousers, brown/olive backpack with visible shoulder straps, and worn field footwear.
- Main weapon reference: black pump-action shotgun, separate from the hands, with a two-handed support grip and correct barrel/stock orientation. Weapon animation and collision must not distort fingers or wrists.

## Shared rendering and gameplay requirements

- Photorealistic survival-horror presentation: grounded anatomy, physically plausible materials, restrained dirt/blood, natural facial expressions and cinematic but readable lighting.
- Preserve the image's contrast: cold blue-grey moonlit street, wet reflective pavement, old Western/Central-European stone-and-plaster architecture, distant church tower, damaged vehicles and fog.
- Zombies are distinct human-derived creatures with varied silhouettes, damaged clothing, believable skin/material detail and readable locomotion; do not use toy-like proportions or smooth generic mannequins.
- Both leads require clean humanoid rigs and separate clothing/accessory/weapon meshes. Required animation coverage: idle, walk, run, turn, crouch, aim, fire, reload, hit/reaction and interaction as applicable.
- Validate shoulder, elbow, wrist, finger, hip, knee and ankle deformation in motion. Weapon grips must remain attached to the correct hand sockets through aim, fire and reload.
- The supplied image is one cinematic front/three-quarter composition. It does not specify unseen back/side anatomy; those views must be designed consistently and visually reviewed rather than guessed as exact likeness.

## Story continuity

The image is the visual design reference for both leads, not an instruction to expose Emily earlier than the existing story's reveal gate. Keep the current Room 014 reveal timing unless the narrative is separately revised.

## Production acceptance gate

1. Produce custom or artist-cleaned GLBs for Adam and Emily; the current Ara 3D presets cannot ingest this image as identity conditioning.
2. Review actual imported GLBs against the reference at front, three-quarter, side and rear angles, plus facial close-ups.
3. Review both models in idle, locomotion, crouch and weapon animations under the game's actual lighting.
4. Check layered clothing, backpack straps, wristwatch, weapon scale/orientation, hand grips, clipping, skinning and foot contact.
5. Capture a comparison sheet from the actual Godot-imported models. A successful CI import/skeleton test is structural validation only, not proof of visual likeness.

## Current limitation

The repository's Ara 3D Gen 0.9.0 pipeline generates characters from JSON presets and wardrobe IDs; it does not use this uploaded image to reconstruct faces, hair or garments. Parameter tint changes are only approximations. Do not claim exact likeness or photorealistic match until custom models have passed the visual acceptance gate.
