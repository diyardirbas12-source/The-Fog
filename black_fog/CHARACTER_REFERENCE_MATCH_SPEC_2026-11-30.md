# Adam Cole & Emily Cole — reference sheet lock (2026-11-30)

Primary reference: the user-uploaded 1536 × 1024 turnaround / expression / weapon sheet supplied on 2026-11-30. This sheet supersedes earlier character appearance references. It shows multiple angles and action poses; use it as the primary design target, not as evidence that the current GLBs already match.

## Adam Cole
- Adult male survivor; lean, fit build with natural adult proportions.
- Face: angular masculine face, defined jaw, dark eyebrows, brown eyes, straight nose, light-to-medium stubble and a focused, weathered expression. Add subtle dirt, fine scratches and restrained skin variation; avoid plastic/waxy skin.
- Hair: thick, dark brown, medium-length, wavy and tousled, with volume over the crown and loose irregular fringe. Side and rear views show a layered, naturally messy cut. Avoid buzzed, slicked-back, blond or sharply sculpted hair.
- Clothing: distressed charcoal/near-black hooded field jacket, worn open over a dark shirt. Visible hood gathered behind the neck, layered seams, cuffs, zipper, fabric folds and weathering.
- Gear: olive-brown tactical backpack with broad padded shoulder straps and visible rear pack body; straps lie against chest and shoulders without floating or intersecting torso.
- Lower body: dark worn cargo/tactical trousers with practical pockets, belt, dark gloves, wristwatch and scuffed brown combat boots.
- Weapon: compact black semi-automatic pistol. Correct two-hand grip in aiming pose; correct one-hand low-ready pose in relaxed view. Keep weapon separate from hand mesh.

## Emily Cole
- Young adult woman; slim athletic build, natural shoulder/hip proportions and realistic hands.
- Face: youthful oval/soft angular face, brown eyes, expressive brows, natural lips and subtle freckles/scratches/dirt. Preserve serious, alert expression; avoid doll-like smoothness.
- Hair: dark brown hair tied in a practical high ponytail, with loose wavy face-framing strands and flyaways. Ponytail visible from side and rear angles and moves plausibly with head.
- Clothing: distressed deep burgundy/red hooded jacket, worn open over charcoal shirt. Include red scarf/neck wrap visible at collar, hood gathered behind neck, realistic seams, folds, worn cuffs and restrained stains.
- Gear: olive-brown backpack with padded shoulder straps and rear pack body, consistent with Adam's gear language but fitted to her smaller frame.
- Lower body: dark faded jeans with wear at knees, belt, gloves, wrist/arm wraps and scuffed brown combat boots.
- Weapon: black pump-action shotgun. In two-handed aiming pose, right hand controls grip/trigger area and left hand supports fore-end; maintain believable shoulder contact and barrel alignment. Keep shotgun separate from hands and validate grip through aim, idle and reload animations.

## Shared rendering requirements
- Realistic human proportions, five distinct fingers, natural shoulders/elbows/wrists/knees/ankles, grounded feet and no floating accessories.
- Skin: preserve authored skin albedo; use restrained roughness and subtle subsurface response. Do not generate high-frequency synthetic normal noise on skin, hair or fabric.
- Fabric: physically plausible roughness and weave-scale detail; avoid repeating ribbed/moire patterns. Jacket and trousers need distinct material response.
- Hair: layered silhouette with strand clumps and flyaways, not a smooth helmet or flat cap.
- Backpack: independent mesh with padded panels, pockets, seams, straps and buckles; strap weights follow shoulder/chest deformation.
- Weapons: separate meshes with correct scale, orientation, socket alignment and hand contact. Never claim hand alignment from skeleton presence alone.
- Lighting: inspect in neutral studio light and actual cold, foggy game lighting. Capture close-up, front, three-quarter, side, rear and weapon-action views.

## Pipeline limitations and acceptance criteria
The pinned Ara3D JSON pipeline supports only a fixed set of hair and wardrobe IDs. It does not reconstruct the exact face, hair strands, hood, scarf, backpack construction or garment folds from this image. JSON color changes are approximations. The latest chosen options are closest available procedural presets, not a photorealistic likeness.

Do not mark the characters complete until:
1. Actual Godot-imported models are visually reviewed against this sheet at front, three-quarter, side and rear angles.
2. Face, hair silhouette, hood, scarf, backpack straps and clothing layers are checked in close-up.
3. Idle, walk, run, crouch, aim, fire and reload poses are reviewed for clipping and deformation.
4. Adam's pistol and Emily's shotgun remain correctly positioned in both hands through supported animations.
5. Final in-game screenshot and Android device test show acceptable appearance and performance.

If the generic base mesh cannot meet the likeness bar, replace it with a custom sculpted/artist-authored humanoid GLB and retarget the existing Godot skeleton/animations; do not disguise the limitation with more tint changes.
