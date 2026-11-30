# Adam Cole & Emily Cole — visual reference lock

Status: the newly supplied 1536×864 moonlit zombie-town image is now the authoritative visual reference for both characters. Production GLB likeness is NOT yet verified.

## Reference assignment

- The adult man in the foreground, on the LEFT, holding a handgun is **Adam Cole**.
- The young woman in the foreground, on the RIGHT, wearing a red jacket and holding a shotgun is **Emily Cole**.
- The zombies, cars, moonlit street and European-style town are environmental/composition references, not additional playable characters.
- This reference supersedes the older Adam/Emily appearance descriptions in this document and in prior notes. Do not mix the former blond-haired Adam / mauve-clothed Emily design into the new design.

## Adam Cole — new reference lock

- Adult man, athletic/lean build, realistic anatomy and natural human proportions.
- Thick, dark brown to near-black hair; medium length, naturally tousled and wavy, with volume over the forehead. No blond hair and no short military cut.
- Light-to-medium skin tone, strong angular jaw, short dark stubble, focused and alert expression; subtle dirt, scratches and weathering.
- Dark charcoal/black hooded field jacket with a raised hood/collar, visibly worn fabric and rolled/creased sleeves; dark inner shirt.
- Olive-brown tactical backpack with broad shoulder straps crossing the chest; practical layered straps and a waist belt.
- Dark trousers and rugged dark footwear.
- Dark wristwatch on the left wrist; handgun is a separate held gameplay prop, not fused to the hand.
- Palette: charcoal, black, muted olive and weathered brown.

## Emily Cole — new reference lock

- Young adult woman, slim/athletic build, realistic anatomy and natural proportions.
- Medium brown hair tied back loosely, with messy loose strands framing the face; no rigid salon styling.
- Youthful face, natural skin texture, alert and frightened expression; subtle dirt and small scratches.
- Distinctive worn deep-red/burgundy hooded jacket with visible seams, folds and weathering; dark inner shirt.
- Brown/olive backpack with visible shoulder straps; straps must lie naturally over the shoulders and torso.
- Dark trousers and practical dark footwear.
- Holds a pump-action shotgun as a separate gameplay prop with both hands in the reference pose; weapon must not be fused to either hand.
- Palette: deep red/burgundy, dark charcoal, muted brown and olive.

## Shared character production requirements

1. Build or commission two custom, independently authored humanoid GLBs. This image is the appearance source for Adam and Emily; it is not multi-view photogrammetry, so unseen rear/side geometry must be designed consistently.
2. Sculpt facial landmarks, hair silhouettes and garment shapes to match the new reference. Texture-only substitutions are insufficient for the hood, backpack, straps and layered clothing.
3. Use animation-ready humanoid skeletons with clean deformation at shoulders, elbows, wrists, hips, knees and ankles. Keep clothing, straps, watch and weapons as separate meshes/props where appropriate.
4. Provide idle, walk, run, turn, crouch, interaction and combat clips for Adam; idle, walk, run, turn, crouch, interaction and weapon-handling/reaction clips for Emily.
5. The pistol and shotgun must be attachable/detachable gameplay props with correctly aligned hand grips and no permanent hand/weapon fusion.
6. Import both GLBs in Godot and visually inspect front, 3/4, side, back and close-up views under actual game lighting. Verify the models in motion, not only in a static preview.

## Acceptance gate — all required

- Adam is recognizably the dark-haired, stubbled man in the left foreground; Emily is recognizably the brown-haired woman in the red jacket on the right.
- Face likeness, hair silhouette, clothing layers, backpack/straps, watch and color palette are visually reviewed against the supplied image.
- Weapons are separate props and remain correctly gripped through idle, walk, aim, fire/reload and transition animations.
- No missing, floating, intersecting or fused accessories during idle/walk/run/crouch/interaction.
- Skinning has no visible shoulder, elbow, wrist, hip or knee collapse in the required animation set.
- Both models are human-scale, grounded, correctly oriented and usable by the current third-person controller.
- The GLBs pass the existing scene-level mesh / skeleton / AnimationPlayer / clip smoke test.
- A visual comparison sheet is produced from actual imported GLBs. CI structural success alone is not evidence of likeness.

## Current limitation

The current repository pipeline uses Ara 3D Gen procedural presets and parameter JSON; it does not use this image as identity/shape conditioning. The JSON presets can approximate broad palette and wardrobe choices, but cannot establish facial likeness or exact clothing construction. Therefore, the current generated GLBs must not be described as exact reproductions. High visual similarity requires custom modeling/sculpting (or a verified image-conditioned 3D workflow followed by artist cleanup) and visual approval. No Android build is triggered by this reference update.

## Generator limitations confirmed against the pinned character schema

The pinned Ara 3D Gen parameter interface supports MakeHuman hair IDs, stubble, procedural tops/bottoms, crossed straps, wrist accessories, facial bones, and pistol/rifle weapon props. It does **not** expose a backpack/carry parameter, a distinct hooded field jacket garment, or a pump-action shotgun. Therefore the updated presets improve broad cues (dark longer hair and stubble for Adam; tied-back brown hair and burgundy clothing for Emily; visible crossed straps and facial bones), but they do not complete the reference match. The backpack geometry, Adam's hooded field jacket details, Emily's pump-action shotgun, and both face likenesses still require custom modeled assets/props and visual review against the supplied reference image.

The current preset export is not itself a custom likeness model. Do not mark the visual acceptance gate as passed based on successful JSON parsing, GLB export, or skeleton/animation smoke tests alone.
