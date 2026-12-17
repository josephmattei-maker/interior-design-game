# E3 — Side panel, placing and editing

---

### [301] Side panel layout and categories
- Spec: 4.4 · Depends on: 002
- Why: The main way to get anything into the house.
- Details:
  - Right-side panel (about 22% of screen width) with category tabs from spec 4.4 and a search box.
  - Item grid of rounded-square tiles (thumbnail + name), built from `Catalog`. Scrolls.
  - Replace the temporary room buttons from 202.
  - Shortcuts panel (Joseph, 2026-12-16): a button that is always on screen, and F1, open and close a panel listing every shortcut. Key names are read from the Input Map; mouse drags (for example Ctrl + right drag to tilt) are listed too.
- Acceptance criteria:
  - [ ] Every category tab lists its catalog items
  - [ ] Search filters by name across all categories
  - [ ] Clicking a room tile starts room placement (same as 202)
  - [ ] The button and F1 show all shortcuts, including the mouse ones
- Notes: Built as scripts/ui/side_panel.gd with 13 tabs (spec 4.4 plus Kitchen, Bathroom, Small props) and search; scripts/ui/shortcuts_panel.gd for F1. Alternative rooms is empty until 402. Number keys 1 to 9 pick the first tiles. Test: press F5 in Godot. Open each tab, type lamp in search, click a room tile, press F1.

### [302] Item tile hover animation
- Spec: 4.4 · Depends on: 301
- Why: The small polish that makes the panel feel good.
- Details:
  - On hover: tile floats up ~4 px, scales to ~1.05, outline fades in with the accent color. Tween 0.12 s, eased. Reverse on exit.
  - Selected tile keeps the outline.
- Acceptance criteria:
  - [ ] Hover in and out is smooth with no jitter when moving fast across tiles
  - [ ] Selected tile stays outlined
- Notes: Built in scripts/ui/item_tile.gd; lift, scale and time are exports on SidePanel; a soft tick plays on hover. Test: press F5 in Godot. Sweep the mouse fast over the tiles.

### [303] Ghost preview, placement grid and valid/invalid check
- Spec: 4.4 · Depends on: 301, 201
- Why: Every placement type needs a preview and rules.
- Details:
  - `PlacementController` holds the current item and shows a ghost of its model: green tint if valid, red if not.
  - Placement grid (Joseph, 2026-12-16): while an object is being placed on a room floor (also when dragged from the panel or moved), the room floors show a grid with the same dimensions as the ground grid (tiles, each split 10 × 10, so 0.4 m squares; same settings as ticket 105). It shows even if G has the ground grid off, and goes away when placing ends.
  - Floor items snap to the 0.4 m sub-grid; Alt = free. Must be inside a room (or outdoors for outdoor items) and not overlap other objects' footprints.
  - Snap switch (Joseph, 2026-12-16): an on-screen switch and the N key turn snapping on and off. It is on by default and the two stay in sync. With it off, objects place freely. Alt still gives free placement while held. N goes in the Input Map and the shortcuts panel.
- Acceptance criteria:
  - [ ] Ghost follows the mouse and snaps; Alt removes snap
  - [ ] Red when overlapping or outside allowed area
  - [ ] Room floors show the placement grid only while placing, matching the ground grid
  - [ ] The snap switch and N turn snapping on and off; it starts on
- Notes: scripts/items/placer.gd and placement_rules.gd; BuildController does the PlacementController job. Test: press F5 in Godot. Pick a sofa: green on free floor, red over another object or a wall. Hold Alt, press N, use the switch.

### [304] Select-then-click placing and drag to paint copies
- Spec: 4.4 · Depends on: 303
- Why: Placement methods 1 and 2.
- Details:
  - Click a tile → item selected; click the grid → placed, still selected. Click-drag across the grid → places copies along the path, spaced by footprint, skipping invalid spots.
  - Right-click or Esc ends placing.
- Acceptance criteria:
  - [ ] Can place several sofas by clicking repeatedly
  - [ ] Click-dragging places a row of plants with no overlaps
- Notes: scripts/tools/place_tool.gd. Test: press F5 in Godot. Click several sofas, then drag a row of plants, then Ctrl+Z once.

### [305] Drag straight out of the panel
- Spec: 4.4 · Depends on: 304
- Why: Placement method 3, the one fluid motion.
- Details:
  - Press on a tile and drag: a copy of the tile follows the mouse; as it crosses the panel edge it shrinks and fades while the 3D ghost grows in at the cursor (0.15 s). Release on the grid places it. Release back over the panel cancels.
- Acceptance criteria:
  - [ ] Transition from tile to 3D ghost looks continuous
  - [ ] Release on grid places; release on panel cancels
- Notes: The tile picture shrinks and fades while the 3D preview grows in. Test: press F5 in Godot. Drag a tile onto the floor; drag another back onto the panel.

### [306] Drop animation
- Spec: 4.4 · Depends on: 304
- Why: Satisfying feedback on every placement.
- Details:
  - Placed object starts ~10 cm above its spot and falls with ease-in (0.12 s), then a tiny squash (scale y 0.96 → 1.0). Emits `object_dropped(item)` for sound (605).
  - Animation is visual only; the data is placed instantly.
- Acceptance criteria:
  - [ ] Every placed object drops and settles
  - [ ] Height, time and squash are exported values
- Notes: scripts/items/object_view.gd (drop_height, drop_seconds, squash exports); signal object_dropped plays a sound by material. Test: press F5 in Godot. Place anything.

### [307] Q / E rotation
- Spec: 4.5 · Depends on: 303
- Why: Basic rotating.
- Details:
  - Q rotates −90°, E +90° on the ghost while placing, or on selected objects (after 308). Short tween, not a snap.
  - Footprint rotates too, so validity re-checks.
- Acceptance criteria:
  - [ ] Q and E rotate the ghost and the footprint
  - [ ] Rotation stays applied for the next copies placed
- Notes: Test: press F5 in Godot. Q and E while placing or with something selected.

### [308] Select, move, duplicate, delete placed objects
- Spec: 4.7 · Depends on: 304
- Why: Editing after placing.
- Details:
  - Click object → outline highlight. Shift-click adds. Shift-drag on empty floor = box select.
  - Drag selected to move (with ghost rules). Delete/Backspace removes. Ctrl+D duplicates and starts placing the copy.
- Acceptance criteria:
  - [ ] Select, multi-select, move, delete and duplicate all work
  - [ ] F (ticket 103) focuses the selection
- Notes: scripts/tools/select_tool.gd. The highlight is a see-through blue tint, not a line outline. Test: press F5 in Godot. Click, Shift-click, Shift-drag a box, drag, Delete, Ctrl+D, F.

### [309] Rotation wheel (R)
- Spec: 4.5 · Depends on: 308
- Why: Precise angles for things like an angled armchair.
- Details:
  - R on a selected object shows a ring around it on the floor with a handle. Drag the handle to rotate; snaps every 15°, Shift = free. Shows the angle number.
  - Click outside, Esc or R closes it.
- Acceptance criteria:
  - [ ] Ring appears centered on the object at any camera angle
  - [ ] 15° snap and free mode both work; angle label correct
- Notes: Test: press F5 in Godot. Select a chair, press R, drag the white ball; hold Shift for free angles.

### [310] Undo / redo
- Spec: 4.7 · Depends on: 308, 208
- Why: Needed before the build gets bigger; easy if added now.
- Details:
  - Command pattern: each action (place, move, rotate, delete, paint, room add/move/remove, wall add/remove) is a command with do/undo on `HouseData`. Ctrl+Z / Ctrl+Y. History limit exported (default 200).
- Acceptance criteria:
  - [ ] Every action listed above undoes and redoes correctly
  - [ ] Drag-painting many copies undoes as one step
- Notes: Every object, paint and wall change goes through HouseEdit. Test: press F5 in Godot. Ctrl+Z and Ctrl+Y.

### [311] Wall-mounted objects
- Spec: 4.4 · Depends on: 303
- Why: Lights, cabinets, shelves, art, TVs on walls.
- Details:
  - Items with placement type `wall_mounted` snap to the wall face under the mouse, facing out of the wall, with an exported mount height. Slide along the wall on the sub-grid.
  - Placement grid on walls (Joseph, 2026-12-16): while a wall object is being placed or moved, visible wall faces show a grid with the same dimensions as the floor grid (0.4 m squares).
  - Hidden walls (interior view) can't take mounts; objects on a wall hide with it.
- Acceptance criteria:
  - [ ] Wall faces show the grid only while placing, with squares the same size as on the floor
  - [ ] A wall light snaps onto any visible wall face at the right height
  - [ ] Mounted objects hide and show with their wall
  - [ ] Removing a wall removes (or asks to remove) its mounted objects
- Notes: Grid on wall faces while placing. Items on a removed wall are removed with it (undo restores both). Test: press F5 in Godot. Hang art, a wall light and an upper cabinet on a tall wall.

### [312] Doors and windows in walls
- Spec: 4.4 · Depends on: 311
- Why: Openings are what make rooms feel real.
- Details:
  - `in_wall` items snap into a wall and cut a real opening (wall built as segments around the gap, or CSG). Door needs free floor on both sides. Window has a sill height.
  - The wall placement grid from 311 also shows while placing doors, windows and archways.
  - Opening data is stored on the wall edge in `HouseData`.
- Acceptance criteria:
  - [ ] Doors, windows and archways cut clean holes with no z-fighting
  - [ ] Can't place two openings that overlap on one wall
- Notes: Deviation: openings are worked out from the door and window objects (which remember their wall edge) instead of being stored on the wall edge. Test: press F5 in Godot. Place a door, window and archway; try to overlap two.

### [313] Floor and wall style painting
- Spec: 4.4 · Depends on: 312
- Why: Styling is half the fun.
- Details:
  - Floor style: click a room to paint all its tiles, click-drag for single tiles. Wall style: click a wall face to paint that side only; Shift-click paints the whole room's inside.
  - Inside and outside faces of a wall are separate styles.
- Acceptance criteria:
  - [ ] Painting floors and wall faces works and undoes as one step per drag
  - [ ] Inside paint never changes the outside face
- Notes: Floor drag paints single 0.4 m cells. Wall click paints the whole straight stretch of that face; dragging adds more. Paint colors are presets, not a color picker. Test: press F5 in Godot. Paint a room floor, a wall face, Shift-click a face.

### [314] Eyedropper
- Spec: 4.10 · Depends on: 313
- Why: Quality of life: copy what you see without hunting for it in the panel.
- Details:
  - I picks the item, floor style or wall style under the mouse and makes it the current placing item.
  - The shortcuts panel already exists (built in 301); add the eyedropper to it.
- Acceptance criteria:
  - [ ] Eyedropper works on objects, floors and walls
  - [ ] The shortcuts panel lists the eyedropper
- Notes: Test: press F5 in Godot. Hover an object, a floor or a painted wall and press I.

### [315] Surface placement for small props
- Spec: 4.4, 5, 6 · Depends on: 304, 308
- Why: The references are full of small details on tables, counters and shelves.
- Details:
  - Items with placement type `surface` (cups, books, bowls, laptops, pillows) snap onto the top of the object under the mouse (table, counter, shelf, bed, dresser). Each furniture `ItemDef` lists its surface areas (rectangles at a height).
  - Props move and delete with their parent object. Several props can share one surface if they do not overlap.
  - Add 3 placeholder props to test (cup, book, bowl).
- Acceptance criteria:
  - [ ] A prop snaps onto a table, counter or shelf at the correct height and not onto the floor beside it
  - [ ] Moving or deleting the table moves or deletes its props, and undo restores them
  - [ ] Surfaces are defined in data, not code
- Notes: Surfaces are listed in each item's .tres. 13 small props. Test: press F5 in Godot. Put a cup on a table, move the table, delete it, undo.
