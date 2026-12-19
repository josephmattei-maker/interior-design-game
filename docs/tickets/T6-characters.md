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

## G1 results (waiting for approval)
- `assets/blender/make_base_body.py` builds it: 845 control faces (840 quads), no open edges, subdivision left live, seams and UVs, hair cap as its own shell.
- Outline overlap with the turnaround sheet (`docs/refs/npc/npc_turnaround.png`): front 91%, back 91%, after five correction passes.
- The sheet has no side view, so depth is inferred; the image empties are front and back.
- The three game screenshots are overlaid with a fitted camera. They are different builds, with outlines traced by hand (75 to 82% overlap), for judging style only.
- Not in the game. The bicycle still has the old rider.
