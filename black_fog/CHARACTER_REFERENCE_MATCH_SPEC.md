# Adam Cole & Emily Cole — visual reference lock

Status: reference specification authored; production GLB match is NOT yet verified.

This document locks the two supplied character references as the visual source of truth. The current Ara 3D Gen JSON presets are procedural character inputs; changing wardrobe IDs and tint values alone cannot reproduce the reference faces, hair silhouettes, garment construction, straps, props or exact proportions. Do not label the generated GLBs as exact matches until the visual gate below passes.

## Adam Cole — reference lock

- Adult male, lean/athletic build; realistic human anatomy and natural head-to-body proportions.
- Light blond, medium-length hair, center-parted with two distinct front sections falling toward the temples; no short military cut.
- Narrow, angular face; defined jaw and cheekbones; serious, focused expression.
- Dark brown/near-black weathered leather jacket, raised collar, front zip, visible panel seams and two chest flap pockets.
- Black/dark charcoal shirt underneath.
- Dark brown/black practical trousers with natural folds; belt with a rectangular metal buckle.
- Dark gloves; right-thigh holster and utility straps; dark brown worn tactical boots.
- Overall palette: muted black, charcoal, deep brown and desaturated blond. No bright colors, sci-fi armor or cartoon exaggeration.

## Emily Cole — reference lock

- Young adult woman, slim/athletic build; realistic human anatomy and natural proportions.
- Medium/dark brown hair tied back, with loose face-framing strands and a natural side part.
- Youthful face, soft features, natural skin texture and alert/concerned expression.
- Dark burgundy/red patterned scarf wrapped around the neck; scarf must be a distinct modeled garment, not merely a red neck texture.
- Light grey weathered shirt under a faded dusty mauve/brown open overshirt/jacket with visible seams, buttons and worn fabric.
- Dark blue/charcoal fitted jeans/trousers.
- Large worn brown backpack with visible shoulder straps; straps must sit over the shoulders and follow the torso.
- Arm wraps / protective forearm pieces, wrist gear and a small radio clipped near the upper chest/strap.
- A compact hand-held sidearm/prop may appear only where gameplay and animation permit; it must not be fused to the hand mesh.
- Overall palette: dusty mauve, grey, burgundy, worn brown and dark denim. No clean bright clothing or fantasy armor.

## Required production work

1. Build or commission two custom, independently authored humanoid GLBs. The reference images are appearance guides, not multi-view photogrammetry; unseen rear/side geometry must be designed consistently.
2. Sculpt facial landmarks, hair silhouette and garment shapes to match the references. Texture-only substitutions are insufficient for the scarf, jacket, backpack, holster and straps.
3. Use a shared, animation-ready humanoid skeleton with clean deformation at shoulders, elbows, wrists, hips, knees and ankles. Preserve separate meshes/materials for layered clothing and accessories.
4. Provide idle, walk, run, turn, crouch, interaction and combat clips for Adam; idle, walk, run, turn, crouch, interaction and appropriate reaction clips for Emily.
5. Keep Emily's reveal timing consistent with the story: the full stable character appearance is reserved for Room 014 / the intended reconstruction scene.
6. Import both GLBs in Godot and visually inspect front, 3/4, side, back and close-up views under the actual game lighting. Verify the models in motion, not only in a static preview.

## Acceptance gate — all required

- Face likeness and hair silhouette are visually reviewed against the supplied reference images.
- Clothing layers, material wear, colors, scarf, backpack, holster, gloves, straps and footwear are present in the correct locations.
- No missing, floating, intersecting or fused accessories during idle/walk/run/crouch/interaction.
- Skinning has no visible shoulder, elbow, wrist, hip or knee collapse in the required animation set.
- Both models are human-scale, grounded, correctly oriented and usable by the current third-person controller.
- The GLBs pass the existing scene-level mesh / skeleton / AnimationPlayer / clip smoke test.
- A visual comparison sheet is produced from actual imported GLBs. CI structural success alone is not evidence of likeness.

## Current limitation

The repository's existing pipeline uses Ara 3D Gen presets and parameter JSON. That pipeline does not accept these two reference images as identity/shape conditioning in the current workflow. Therefore, the present generated GLBs cannot honestly be described as exact reproductions. Exact likeness requires custom sculpting/modeling (or a verified image-conditioned 3D workflow followed by artist cleanup), plus visual approval. No new Android build is triggered by this specification commit.
