# Game spec — Interior Design Game (working title)

_Last updated: 2026-12-16. Only Joseph changes this file (Claude may suggest edits)._

## 1. Pitch
A cozy isometric house builder in realistic 3D. Drag rooms onto a grid, furnish them, style the walls and floors, and dress up the yard. Build freely, or take on clients who want a house that fits their budget and wish list.

## 2. Core loop
1. Drag rooms out of the side panel onto the lot grid (walls merge automatically).
2. Furnish: drag in furniture, doors, windows, lights, plants; rotate and fine-tune.
3. Style: paint floors and walls, flip to exterior view to style the outside and the yard.
4. Check: rotate the camera, toggle walls, (client mode) watch the checklist and budget.
5. Save, or submit to the client for a rating.

## 3. Game modes, win and progression
- **Free Build:** unlimited money, no goals. Save and load houses.
- **Client Mode:** a client gives a brief: budget, number of bedrooms and bathrooms, must-have items, optional style wishes, sometimes a lot size. A live checklist and budget bar show progress. Submit to get a 1–5 star rating.
  - **Win:** submit a house that meets all required criteria within budget (stars come from optional wishes and leftover budget).
  - **Lose:** none. Over budget or missing a requirement just blocks submitting.
  - **Progression:** finishing clients unlocks harder clients and new catalog items.

## 4. Systems

### 4.1 Lot, grid and floors
- Lot is a **20 × 20 grid** of building tiles per floor. One tile = 4 m × 4 m (tunable).
- **Up to 2 floors.** Page Up / Page Down switch floors. Upper-floor rooms must sit on top of lower-floor rooms (or on a porch roof later). The floor you are not editing is hidden (above) or dimmed (below).
- Furniture snaps to a finer **sub-grid of 0.4 m** inside tiles (tunable), the same 10 × 10 lines shown on each tile.
- A **snap switch** on screen, and the **N** key, turn snapping on and off. It is on by default. Hold **Alt** to place freely while snapping is on.

### 4.2 Rooms and walls
- **Small room** = 1 × 1 tile. **Big room** = 2 × 2 tiles. **Custom room** = click a tile, drag to another, release: fills the rectangle with floor and walls.
- Each wall is stored per tile edge, so walls can be added, removed, styled and cut (doors/windows) individually.
- **Auto merge:** placing a room next to another removes the shared wall. **Hold Ctrl while placing** to keep it.
- **Walls are placeable objects.** The panel's Walls category holds wall pieces (full wall, half wall, glass partition, pony wall, arch wall). Click-drag along tile edges to draw a run; this divides a room in two, or closes off part of an open space. They are normal items: selectable, deletable, undoable, styleable, priced, and they take doors, windows and wall-mounted objects like any other wall. An eraser tool also removes any wall, including the ones room placement made.
- **Alternative rooms:** driveway, garage, porch/deck, patio. These have no walls or low walls.
- Rooms can be picked up and moved (furniture inside comes with them) or deleted.

### 4.3 Wall views
- **Interior view (default):** the two walls facing the camera are hidden on every room so you see inside. "Facing the camera" is worked out from the camera angle, so it stays correct when you rotate.
- **Exterior view:** all walls shown, plus the roof later. Used to style outside walls and the yard.
- **Half-height walls toggle:** in interior view, the camera-facing walls show as low walls (about 1 m) instead of hidden, and the far back walls stay full. Good for seeing many rooms at once.
- Switch on the right side of the screen. Hotkeys: **Tab** interior/exterior, **H** half walls.

### 4.4 Side panel and placing objects
- Right side panel with category tabs: Rooms, Furniture, Floors, Wall styles, Walls, Doors and windows, Lighting, Plants and decor, Outdoor (fences, fountains, planters, porches, paths, trees), Alternative rooms. Search box at the top.
- Items are rounded-square tiles with a thumbnail. **Hover:** small float up, grows ~5%, highlighted outline, soft tick sound.
- Three ways to place:
  1. **Click to select, then click the grid** to place. The item stays selected so you can place more.
  2. **Click and drag across the grid** to paint copies along the path (fences, floor, plants).
  3. **Drag straight out of the panel** and release on the grid: the tile shrinks into the 3D ghost as it leaves the panel, in one smooth movement.
- A **ghost preview** follows the mouse: tinted green when valid, red when blocked.
- **Drop animation:** object appears ~10 cm up and drops into place with a tiny squash and a sound.
- **Wall-mounted objects** (wall lights, cabinets, shelves, art, TVs) snap onto wall faces.
- **In-wall objects** (doors, windows, archways) snap into walls and cut a hole. Doors need clear floor on both sides.
- **Floor and wall styles** are painted: click a room to paint it all, or click-drag to paint single tiles or wall faces.

### 4.5 Rotation
- **Q** rotate left 90°, **E** rotate right 90°, while holding or with a placed object selected.
- **R** on a selected object opens a **rotation wheel** around it: drag to set any angle, snapping every 15°. Hold Shift for free angle. Click off or press R again to close.

### 4.6 Camera
- Isometric-style camera, about 35° down, with a narrow lens (slight perspective) so turning looks natural.
- **Scroll wheel** zoom in and out (smooth, clamped), straight into the screen center.
- **Slider at the bottom** rotates the camera around the house, 360°. Hold Shift on the slider to snap to the 4 corners. Also **Ctrl + scroll** or **, and .** to rotate.
- **Pan:** right or middle mouse drag, or WASD / arrow keys.
- **Tilt:** Ctrl + right drag up or down (does not turn the view).
- **F** focuses the camera on the selected object.

### 4.7 Selecting and editing
- Click a placed object to select it (outline highlight). Shift-click to add more. Drag-box on empty space with Shift to multi-select.
- Selected objects can be dragged to move, rotated, duplicated, or deleted.
- **Undo / redo** for every placement, move, rotate, delete and paint.

### 4.8 Client mode
- Each item has a **price**. Rooms have a price per tile. Walls, floors and paint cost per tile.
- **Room types are detected automatically** from contents: a bed makes a bedroom, a toilet makes a bathroom, a stove or fridge makes a kitchen, and so on. A label floats over each room in client mode.
- Brief criteria types: budget, bedroom count, bathroom count, kitchen, must-have items, style wishes (e.g. "wood floors", "lots of plants"), max lot tiles, number of floors.
- Live checklist panel + budget bar. Submit button enables when all required criteria are met.

### 4.9 Save and load
- Houses save to JSON files in the user data folder. Thumbnail screenshot per save.
- Free Build has a save slot list. Client Mode saves progress per client.

### 4.10 Keybinds (full list)
| Key | Action |
|-----|--------|
| Left click | Select / place |
| Click + drag | Paint copies, or drag a selected object to move |
| Right click (without dragging) / Esc | Cancel placing, deselect |
| Q / E | Rotate 90° left / right |
| R | Rotation wheel on selected object |
| Ctrl (hold while placing a room) | Keep the wall between rooms |
| Alt (hold) | Free placement, no snap |
| N | Snapping on / off (on by default) |
| Shift + click | Multi-select |
| Delete / Backspace | Delete selected |
| Ctrl + D | Duplicate selected |
| Ctrl + Z / Ctrl + Y | Undo / redo |
| Ctrl + S | Save |
| I | Eyedropper: pick up the item or style under the mouse |
| Scroll | Zoom |
| Ctrl + scroll, or , and . | Rotate camera |
| Right or middle mouse drag, WASD, arrows | Pan |
| Ctrl + right drag | Tilt camera |
| F | Focus selected |
| Tab | Interior / exterior view |
| H | Half-height walls |
| G | Show / hide grid |
| Page Up / Page Down | Change floor |
| F1 | Keybind help overlay |

## 5. Content (starter catalog, grows over time)
| Category | Starter items |
|----------|---------------|
| Rooms | Small 1×1, Big 2×2, Custom |
| Alternative rooms | Driveway, garage, porch/deck, patio |
| Furniture | Sofa, armchair, coffee table, TV stand, bed (single, double), nightstand, dresser, wardrobe, dining table, chairs, desk, bookshelf |
| Kitchen | Counter, corner counter, island, fridge, stove, sink, upper cabinet (wall) |
| Bathroom | Toilet, sink vanity, bathtub, shower, mirror (wall) |
| Doors and windows | Door, double door, archway, window, wide window, sliding glass door |
| Lighting | Floor lamp, table lamp, wall sconce, ceiling light |
| Small props (on surfaces) | Books, cups, plates, fruit bowl, laptop, vase, candles, pillows, throw blanket, bottles, toaster, kettle, picture frames |
| Plants and decor | Potted plant (3 sizes), hanging plant, rug (3), wall art, curtains |
| Floors | Wood light, wood dark, tile, marble, carpet, concrete |
| Wall styles | Paint (color picker), brick, wood panel, tile |
| Outdoor | Fence, gate, hedge, tree, flower bed, garden planter, fountain, path stones, bench, outdoor lamp |

## 6. Look and feel
- **Art style:** realistic 3D, clean "architectural render" look like the references: smooth white wall caps, textured wood floors, soft shadows, warm lamp light.
- **Models:** real 3D models (not 2D sprites), so the camera can rotate freely and the rotation wheel works at any angle. **Claude makes the models in Blender** (headless, scripted with Python, exported as `.glb`). Placeholder boxes first, real models in the E6 modeling tickets. One shared "style kit" (scale, bevel size, palette, material set) keeps everything looking like one set. Textures are procedural or baked in Blender; any outside texture (e.g. ambientCG CC0) needs Joseph's OK and is credited in `docs/references/credits.md`. Blender source files (`.blend`) are kept in `assets/blender/` so models can be edited by hand.
- **Detail level:** the references are full of small details, so rooms must be too: bevelled edges, textured surfaces, and a **Small props** category (cups, books, bowls, pillows, appliances) that snaps onto tables, counters, shelves and beds. Detail is part of every model ticket, not an afterthought.
- **Rendering:** Godot Forward+ renderer. Directional sun with soft shadows, SSAO, screen-space reflections on floors, reflection probes, tone mapping, slight bloom on lamps. A Graphics setting (Low / Medium / High) so it runs well on Joseph's RX 590.
- **Background:** soft blue-grey gradient around the lot, like the references.
- **UI:** light, rounded, minimal. White panels with soft shadow, rounded-square item tiles, one accent color.
- **Audio:** see 6.1.

### 6.1 Sounds
| When | Sound |
|------|-------|
| Hover item in panel | Soft tick |
| Pick up / select item | Light "pop" |
| Drop placed object | Soft thud, by material (wood knock, fabric thump, metal clink, ceramic) |
| Invalid spot | Muted "bonk" |
| Rotate Q/E | Short click |
| Rotation wheel | Ratchet tick every 15° snap |
| Room placed | Low "whump" + quick wall build |
| Walls merge | Soft crumble/slide |
| Paint floor or wall | Brush swipe / roller |
| Delete | Short whoosh / poof |
| Undo / redo | Reverse swish |
| View toggle, half walls | Soft slide |
| Camera rotate | Faint air whoosh (only on large turns) |
| Client submit | Paper slide, then chime per star |
| Budget over | Gentle warning tone |
| Background | Calm lo-fi / acoustic music loop; outdoor birds when zoomed on the yard |

All sounds play with slight random pitch so repeats do not get annoying. Separate volume sliders for music, effects, UI.

## 7. References
| File | What to take from it |
|------|----------------------|
| `references/ref1_kitchen_living_dark.jpg` | Wall cutaway look: thick white wall caps, two back walls up, front hidden. Dark wood floor, arch doorway |
| `references/ref2_kitchen_dining_piano.jpg` | Light, warm lighting, lamp glow, rugs under tables, curtains on windows |
| `references/ref3_apartment_warm.jpg` | Multi-room layout with low front walls (the half-height view), warm wood palette |
| `references/ref4_apartment_dark_trim.jpg` | Dark wall-cap trim option, plants everywhere, balcony railing as an outdoor item |
| `references/ref5_studio.jpg` | Clean minimal studio, low front walls, good small-room density |

## 8. Out of scope (for now)
- More than 2 floors, basements, sloped/curved walls.
- Fully custom roofs (an automatic simple roof may come later).
- Characters walking around, day/night cycle, online sharing.

## 9. Open questions
- Should Q/E rotate 90° or 45°? (Spec says 90°; the wheel covers other angles.)
- (Answered) Camera has slight perspective, see the decisions log.
- Auto roof in exterior view: wanted, and if so flat or pitched?
- Final game name.

## 10. Decisions log (Joseph's decisions, with dates)
| Date | Decision |
|------|----------|
| 2026-12-16 | Game idea: isometric bird's-eye house builder; small (1×1) and big (2×2) rooms; 20×20 grid; right-side panel. Rooms have two back walls, the two front walls hidden while editing. |
| 2026-12-16 | Interior/exterior switch; auto wall merge between rooms, Ctrl keeps the wall; half-height wall toggle (far back walls stay full). |
| 2026-12-16 | Panel categories: furniture, floors, wall styles, walls, doors, plants, lighting, alternative rooms (driveway etc.), yard items (fences, fountains, planters, porches). |
| 2026-12-16 | Panel feel: hover floats and grows the tile with a highlighted outline; click-select then place, click-drag to place many, or drag straight out of the panel in one fluid motion; small drop animation (a few inches) on placing. |
| 2026-12-16 | Controls: Q/E rotate, scroll zooms, R opens a rotation wheel, bottom slider rotates the camera, custom room size by dragging tile to tile. Extra keybinds were left to Claude (spec 4.10). |
| 2026-12-16 | Objects can sit ON walls (lights, cabinets); windows and doors go IN walls. Sound effects wanted on placing and elsewhere (spec 6.1). |
| 2026-12-16 | Look: realistic 3D, reflective lighting, textured objects, small details, following the reference images. Real 3D models, not 2D sprites. |
| 2026-12-16 | Modes: Free Build, and Client Mode (budget and criteria like number of rooms). Up to 2 floors. |
| 2026-12-16 | Walls are placeable objects that divide rooms. |
| 2026-12-16 | Claude makes all 3D models in Blender (5.3.1 installed, path in CLAUDE.md). |
| 2026-12-16 | Plan is a kanban board of Markdown tickets. Joseph approves each ticket before it is committed. Repo: `C:\Users\josep\interior-design-game`, GitHub connected. Godot project "interior design game" already created. |
| 2026-12-16 | After every ticket the manual (`architecture.md` journal) explains in plain language what was done and why. |
| 2026-12-16 | Coding on Sonnet 5.5, brainstorming and design on Opus 5.5; one ticket at a time. |
| 2026-12-16 | Camera: slight perspective instead of flat; zoom goes to the screen center; right drag pans, Shift + right drag tilts, Ctrl + right drag turns. |
| 2026-12-16 | Camera controls changed: Ctrl + right drag only tilts; turning uses the slider, `,` and `.`, or Ctrl + scroll. Shift + right drag does nothing. |
| 2026-12-16 | Each tile shows a lighter 10 x 10 grid. Objects snap to those 0.4 m squares; a switch and a key (N) turn snapping on and off, on by default. |
