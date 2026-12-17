# E2 — Rooms and walls

---

### [201] House data model (tiles, walls, floors)
- Spec: 4.1, 4.2 · Depends on: 104
- Why: One clean data model under everything makes undo, save, merging and client checks easy.
- Details:
  - `HouseData` (pure data, no nodes): list of floors (max 2). Each floor has a dictionary of tiles (room id, floor style) and a dictionary of wall edges keyed by tile edge (exists, style inside, style outside, openings).
  - `HouseView` builds the 3D from `HouseData` and rebuilds only what changed. Data never reaches into nodes.
  - Signals: `room_added`, `room_removed`, `walls_changed`, `object_placed`, `object_removed`.
- Acceptance criteria:
  - [x] Writing tiles and walls into `HouseData` by code makes them appear in 3D
  - [x] Removing them makes them disappear
  - [x] Data model and signals documented in architecture.md
- Notes: Added `HouseData` (data) and `HouseView` (3D), plus a temporary `HouseDemo` node. A wall exists when its edge has an entry. Test: F5 and watch two rooms appear and disappear every 1.5 s. A headless check of adding and removing passed.

### [202] Place small and big rooms
- Spec: 4.2 · Depends on: 201
- Why: The first real building action.
- Details:
  - Temporary test buttons (real panel comes in 301) for Small 1×1 and Big 2×2.
  - Ghost shows the room footprint; red if it overlaps another room or leaves the lot.
  - Placing builds floor plus walls on every outside edge. Walls have a thick white cap on top like the references.
- Acceptance criteria:
  - [x] Small and big rooms place on the grid with floor and walls
  - [x] Can't overlap or go off the lot (ghost turns red, click does nothing)
- Notes: Temporary buttons place 1x1 and 2x2 rooms with a green or red preview. Test: F5, press a button, click the lot.

### [203] Auto wall merge and Ctrl to keep wall
- Spec: 4.2 · Depends on: 202
- Why: Core of the idea: rooms join into one space automatically.
- Details:
  - When a room is placed, any edge it shares with an existing room has its wall removed.
  - Holding Ctrl while placing keeps shared walls (the ghost shows them while Ctrl is held).
  - Works for partial overlaps (a small room next to one side of a big room only removes that one edge).
- Acceptance criteria:
  - [x] Two rooms side by side become one open space
  - [x] With Ctrl held, the wall between them stays
  - [x] Partial edges merge correctly
- Notes: Touching edges open up; Ctrl keeps them; partial edges work. Test: F5, place rooms side by side, then with Ctrl.

### [204] Custom room size drag
- Spec: 4.2 · Depends on: 203
- Why: Lets players make any rectangle size.
- Details:
  - Custom room tool: press on a small (0.4 m) square, drag, release. Live ghost rectangle with size label in meters.
  - Same merge rules and Ctrl rule as normal rooms. Invalid if it overlaps.
- Acceptance criteria:
  - [x] Dragging fills the rectangle with floor and outside walls
  - [x] Size label shows while dragging; Esc or right-click cancels
- Notes: Custom room button: drag a rectangle, size label, Esc or right click cancels. Same merge and Ctrl rules.

### [205] Interior / exterior view switch
- Spec: 4.3 · Depends on: 203, 102
- Why: See inside while building, see the outside when styling.
- Details:
  - Switch on the right side (and Tab). Interior: cut every wall whose face points toward the camera. Exterior: show all.
  - Which walls count as "front" is recalculated on `camera_rotated`, so it stays correct at any angle.
- Acceptance criteria:
  - [x] interior view shows only the two back walls full, at every camera angle
  - [x] Exterior view shows all walls
  - [x] Switch and Tab stay in sync
- Notes: Interior / Exterior buttons and Tab. Cut walls follow the camera. Test: F5, build, rotate, Tab.

### [206] Cut walls in interior view
- Spec: 4.3 · Depends on: 205
- Why: See many rooms at once (reference 3 and 5 look).
- Details:
  - No separate toggle. Interior view cuts camera-facing walls off at ~1 m with a cap. Far back walls stay full height.
  - Inner walls between rooms are cut too so you can see into every room.
- Acceptance criteria:
  - [x] Front walls are cut off at 1 m, not squashed or hidden
  - [x] Back outer walls stay full height
  - [x] Works correctly after camera rotation
- Notes: Changed after feedback: no switch or H key, Interior view always cuts. Test: F5, build, rotate, Tab.

### [207] Placeable walls (divide rooms)
- Spec: 4.2 · Depends on: 203, 002
- Why: Walls are items in the catalog, so you can split a big room, wall off part of an open space, or build rooms from walls alone.
- Details:
  - `ItemDef` placement type `wall_piece`. Starter pieces: full wall, half wall, glass partition, arch wall. Each has its own style and price.
  - Walls category tool: hover snaps to the nearest tile edge, click-drag along edges to draw a run of wall. Eraser tool (or Shift) removes any wall, including walls made by room placement.
  - Wall pieces sit in the same per-edge data as room walls, so doors, windows, wall-mounted items and painting (E3) work on them with no special cases.
  - Drawing a wall that closes off a region updates the room's connected-space result (used later by room detection, 802).
  - Ghost is red where a wall already exists or an object blocks it.
- Acceptance criteria:
  - [x] Can draw a wall across a big room and it becomes two spaces
  - [x] Can wall off part of two merged rooms, and erase a wall between rooms placed by 203
  - [x] Wall pieces undo/redo, and later accept doors and windows (verified in 312)
  - [x] All four starter wall pieces exist as catalog items
- Notes: Four wall pieces, drag to draw, eraser button or Shift, Ctrl+Z/Y. Doors and windows on them get checked in 312.

### [208] Move and delete rooms
- Spec: 4.2 · Depends on: 203
- Why: Rearranging without rebuilding.
- Details:
  - Click a room's floor (in room mode) to select it. Drag to move; walls re-merge at the new spot. Delete removes it and restores walls on neighbors.
  - Objects inside move with the room (wired up once objects exist in E3).
- Acceptance criteria:
  - [x] Moving a room re-merges walls correctly at the new place and restores them at the old place
  - [x] Deleting a room restores neighbor walls
- Notes: With no tool in hand: click selects, drag moves (walls re-merge), Delete removes and restores neighbor walls. Objects follow in E3.
