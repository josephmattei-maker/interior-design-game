# T6 Characters (brought forward after Joseph rejected the first rider)

## Goal
One master body in the style of the references, reused for every person. Faces and outfits are our own, not copies. Stop for Joseph's approval at each gate.

## Joseph's prompt (2026-12-19)
- About 5 heads tall. Oversized egg-shaped head, flatter top, rounded jaw; thick neck blending into sloped shoulders.
- One smooth pill-shaped torso, slight belly. Thin noodle arms and legs, soft elbows and knees, mitten hands.
- Smooth head with no sculpted eyes, nose or mouth; a small nose nub; tiny or no ears.
- Face painted as a 2D texture: big bulging pink-tinted eyes, small pupils, dark bags, thick brows, line wrinkles, flat mouth.
- Hair a solid cap; clothes thin tight shells with flat painted patterns.
- Matte: roughness 0.85, metallic 0, specular about 0.1, smooth shading; match in Godot.

**G1 blockout:** references as orthographic image empties; one seamless quad mesh with loops at the joints; face and torso UVs; saved as `assets/characters/base_body.blend`; overlays and silhouettes, at least two correction passes; front, side and 3/4. STOP.
**G2 face and clothes:** painted 1024x1024 textures, hair cap and clothing shells, overlays again. STOP.
**G3 rig:** armature, weights, glTF, Godot skeleton, idle, walk and ride, hands to handlebar, head look-at, capsule hitbox; checked in game at noon and sunset, first and third person. STOP.

## G1 results (approved 2026-12-19)
- `assets/blender/make_base_body.py` builds it: 845 control faces (840 quads), no open edges, subdivision left live, seams and UVs, hair cap as its own shell.
- Outline overlap with the turnaround sheet (`docs/refs/npc/npc_turnaround.png`): front 91%, back 91%, after five correction passes.
- The sheet has no side view, so depth is inferred; the image empties are front and back.
- The three game screenshots are overlaid with a fitted camera. They are different builds, with outlines traced by hand (75 to 82% overlap), for judging style only.
- Not in the game. The bicycle still has the old rider.

## Asked with the G1 approval
Height, width and head size must be easy to change later without destroying the model.

## G2 results (waiting for approval)
- `assets/blender/make_person.py` reads the approved body and never writes it. It paints the face and plaid (numpy, as there is no PIL here), cuts shirt, trousers and shoes as thin shells, adds the hair cap and exports `assets/models/people/person.glb`.
- Sizes: see the last section; the model itself has one shape.
- Checked in Godot: 1.55 to 1.98 m, broad, big and small head, with no gaps between parts. Matte: roughness 0.85, specular 0.1.
- Outline overlap with the sheet, dressed: front 90%, back 92%.
- Not in the game yet; rig, animation and the bike are G3.

## Joseph's change at G2 (2026-12-19)
"Remove the wrinkles. The facial features should be 3D, creating depth on the face." This replaces the flat painted face and line wrinkles in the prompt.
- [x] Wrinkles removed; only soft shading is painted.
- [x] Eyeballs, pupils, lids, brows, nose and lips are shapes set on the head by `face_parts`; they follow the size blend shapes.
- [x] Checked front, three-quarter and side in Godot; sizes and outline overlap (90% front, 92% back) rechecked.

Later the same day Joseph asked for the other head and body shapes to be removed for now, with only the code to adjust them later.
- [x] No size blend shapes in the model; `person_shape.py` deleted.
- [x] `PersonShape` keeps height, width and head size (base by default) and resizes a copy of the meshes only when asked.

Hip dips removed at Joseph's request: the body outline now runs straight from waist to thigh (`base_body` widened at three rows).

Polish pass ("make it 100x better looking"): side-parted hair grown from the head, ears, softer nose and mouth, catch-lights, open collar, cuffs, hem, buttons, belt, shoe soles, baked crease shading as vertex colour, mottled skin and woven plaid. Dressed overlap with the sheet is now front 89.5%, back 92% (the new hairstyle differs from the sheet).

## "It should be 1 to 1" (2026-12-19)
The polish pass was rejected: it invented hair, a smile, ears and a belt. The person now follows the turnaround sheet for shape, face build, hair cap, colours, shirt cut and soft light, compared front, back and face with the same camera. Differences kept on purpose, so it is not a copy of another game's character: no goatee, a green plaid instead of red. Outline overlap: front 90%, back 93%. The sheet has no side view.

## The white model takes over (2026-12-19)
Joseph approved the plain white, faceless model from the restyle work as the character. It replaces the teal person above and the old rider; their scripts and files are removed (git history has them).

Goal for this gate:
- [x] `assets/blender/make_white_person.py` reads `assets/characters/eliber.blend` (a copy of his file, never written) and exports `person.glb`: 1.75 m, deforming bones only, one level of smoothing baked in, `body` and `arms` meshes, matte white.
- [x] Rider on the bicycle: hands on the grips and feet on the pedals (inverse kinematics), 1st and 3rd person.
- [x] One townsperson on your street: idle and walk blended by an `AnimationTree`, head follows you with `LookAtModifier3D`, stops and turns when you are close, capsule hitbox, cannot be walked through.
- STOP for approval.

Not done yet (later in T6/T7): running, knocking, talking and gestures, faces, hair, clothes and variety.

Test plan: hand and foot miss while standing, turning and pedalling; head angle to the camera; walking into the townsperson; screenshots at noon and sunset.

Results: hand and foot miss 0.000 m standing, turning and pedalling; head within 1 degree of the player while the body faces 51 degrees away; walker and bicycle stop before the townsperson; five sizes from 1.5 to 2.0 m render with no gaps; noon and sunset checked.
Review: the townsperson now watches the player, not the camera; people are solid to bodies only; `PersonShape` moves the joints with the skin.
The model file names another author (see `docs/references/credits.md`). Joseph was asked and said to push anyway.
