# E6 — Realistic look and audio

Performance target: 60 fps at 1080p on Joseph's RX 590 on Medium. Test every ticket here against that.

---

### [601] Lighting and environment pass
- Spec: 6 · Depends on: 205
- Why: The "reflective, realistic" look.
- Details:
  - Directional sun with soft shadows, SSAO, SSIL optional, screen-space reflections on floors, reflection probe per room, filmic tone mapping, light bloom, soft blue-grey sky/background.
  - Floor materials get roughness and reflection tuned so wood and tile show soft reflections.
  - `Environment` resource in `data/` so values are tunable by hand.
- Acceptance criteria:
  - [ ] Scene looks close to the references (soft shadows, soft reflections)
  - [ ] Holds 60 fps on Medium on Joseph's PC
- Notes:

### [602] Placed lamps give real light
- Spec: 6 · Depends on: 601, 311
- Why: Warm lamp glow is a big part of the reference look.
- Details:
  - Lighting items own OmniLight/SpotLight nodes with warm color. Lights are limited per room (exported cap, e.g. 4 shadowed lights) with the rest unshadowed, to protect performance.
  - Optional click on a lamp to toggle it on/off.
- Acceptance criteria:
  - [ ] Lamps light nearby floor and walls with a warm glow
  - [ ] 20 lamps in a house still run at 60 fps on Medium
- Notes:

### [600] Blender pipeline and style kit
- Spec: 6 · Depends on: 002
- Why: Claude makes all models in Blender, so the tools, scale and look have to be fixed first. Do this before any modeling ticket.
- Details:
  - Blender 5.3.1 is installed at `C:\Program Files\Blender Foundation\Blender 5.3\blender.exe` (use this headless exe, not `blender-launcher.exe`, which opens a window). Checked 2026-12-16: headless run, `bpy` and the glTF exporter all work. Record this path and version in architecture.md.
  - Folder `assets/blender/`: `scripts/` (Python modeling helpers), `src/` (`.blend` source files), and an export script that writes `.glb` into `assets/models/<category>/`.
  - Style kit: 1 Blender unit = 1 m, pivot at floor center, front faces -Y, small bevels on every edge (catches light like the references), a shared material library (wood light/dark, fabric, leather, metal, ceramic, glass, paint) with PBR values, a color palette taken from the reference images.
  - Poly budget per item (exported in a table: small item under 5k tris, large under 20k) to protect the RX 590.
  - Make 1 test item (a sofa) end to end: Blender script → `.glb` → imported in Godot → footprint matches its `ItemDef`.
  - Joseph reviews a rendered preview image of the sofa before the batches start, to approve the style.
- Acceptance criteria:
  - [ ] Blender version and run command documented in architecture.md
  - [ ] Test sofa shows correctly in the game at the right size, with the right pivot and bevel look
  - [ ] Joseph approved the style preview
  - [ ] Adding a new model is: write one script, run one command (documented step by step)
- Notes:

### [603] Models batch 1: living room and bedroom
- Spec: 5 · Depends on: 600
- Why: First real furniture set.
- Details:
  - Sofa, armchair, coffee table, TV stand + TV, bed (single, double), nightstand, dresser, wardrobe, bookshelf, desk, desk chair, rugs (3).
  - Each: model, `ItemDef` (footprint, price, sound material, room tags), thumbnail.
- Acceptance criteria:
  - [ ] Every item is in the catalog with a model, footprint and thumbnail
  - [ ] Under the poly budget; style matches the approved sofa
- Notes:

### [607] Models batch 2: kitchen and bathroom
- Spec: 5 · Depends on: 600
- Why: Needed for client briefs (kitchens and bathrooms).
- Details:
  - Counter, corner counter, island, fridge, stove, sink, upper cabinet (wall-mounted), dining table and chairs, toilet, vanity, bathtub, shower, mirror (wall-mounted).
  - Tags for room detection: stove/fridge → kitchen, toilet → bathroom, and so on.
- Acceptance criteria:
  - [ ] Every item in the catalog with model, footprint, thumbnail and room tags
  - [ ] Counters line up edge to edge with no gaps
- Notes:

### [608] Models batch 3: doors, windows, lighting
- Spec: 5 · Depends on: 600, 312
- Why: Openings and lights need exact sizes to cut into walls.
- Details:
  - Door, double door, archway, window, wide window, sliding glass door, garage door; floor lamp, table lamp, wall sconce, ceiling light. Curtains.
  - Opening sizes must match the cut in the wall (312); glass material with reflection.
- Acceptance criteria:
  - [ ] Each door and window fits its wall opening exactly, with no gaps or z-fighting
  - [ ] Lamps have a light anchor point that 602 can use
- Notes:

### [609] Models batch 4: plants, decor and outdoor
- Spec: 5 · Depends on: 600
- Why: Plants and yard items finish the look.
- Details:
  - Potted plants (3 sizes), hanging plant, wall art; fence, gate, hedge, tree, flower bed, garden planter, fountain, path stones, bench, outdoor lamp.
  - Plants and trees use a few cheap leaf cards, not dense meshes.
- Acceptance criteria:
  - [ ] All items in the catalog with model, footprint and thumbnail
  - [ ] A yard with 20 plants and trees still holds 60 fps on Medium
- Notes:

### [610] Floor, wall and ground textures
- Spec: 4.4, 6 · Depends on: 600, 313
- Why: Floor and wall styles are most of what you see.
- Details:
  - Tileable PBR textures (albedo, normal, roughness) for floors (wood light and dark, tile, marble, carpet, concrete), walls (brick, wood panel, tile, siding, stone) and grass. Procedural or baked in Blender; any outside texture needs Joseph's approval first.
  - Thumbnails for the panel are rendered from the textures.
- Acceptance criteria:
  - [ ] Every floor and wall style has a seamless texture and thumbnail
  - [ ] Wood and tile show soft reflections under the lighting from 601
- Notes:

### [611] Models batch 5: small detail props
- Spec: 5, 6 · Depends on: 600, 315
- Why: Small details are what make the references look lived in.
- Details:
  - Books, cups, plates, fruit bowl, laptop, vase, candles, pillows, throw blanket, bottles, toaster, kettle, picture frames. Each with surface placement data and a sound material.
- Acceptance criteria:
  - [ ] All props in the catalog with model, thumbnail, footprint and surface type
  - [ ] A furnished room shows props on tables, counters and beds and still holds 60 fps on Medium
- Notes:

### [604] Audio manager and buses
- Spec: 6.1 · Depends on: 001
- Why: One place to play every sound.
- Details:
  - `Audio` autoload: `play(sound_id, position=null)`. Sounds defined in `data/sounds.tres` (id, files, volume, pitch range). Random pitch ±5%, avoids repeating the same variation.
  - Buses: Master, Music, SFX, UI. Volumes saved in settings (ticket 703).
- Acceptance criteria:
  - [ ] `Audio.play("ui_tick")` plays with random pitch variation
  - [ ] Three bus volumes can be changed from code
- Notes:

### [605] Sound effects set
- Spec: 6.1 · Depends on: 604, 306, 309
- Why: Hook up every event in the sound table.
- Details:
  - Wire each row of spec 6.1 to its event signal (hover, select, drop by material, invalid, rotate, wheel ticks, room placed, merge, paint, delete, undo/redo, view toggles, camera whoosh).
  - Claude lists the sound files needed with suggested free sources (e.g. freesound CC0, Kenney); Joseph approves the list before any file is added.
- Acceptance criteria:
  - [ ] Every row of the table has a sound or a clearly marked "missing file" placeholder
  - [ ] Sounds never stack into noise (max voices per sound id)
- Notes: Partly done 2026-12-18 with Joseph's own examples (see the journal in architecture.md).

### [606] Music and ambience
- Spec: 6.1 · Depends on: 604
- Why: Mood.
- Details:
  - Looping calm music with crossfade between 2–3 tracks. Quiet birds ambience when zoomed in on the yard in exterior view.
- Acceptance criteria:
  - [ ] Music loops without a gap or click and can be muted
  - [ ] Ambience fades in and out smoothly
- Notes: Partly done 2026-12-18 with Joseph's own examples (see the journal in architecture.md).
