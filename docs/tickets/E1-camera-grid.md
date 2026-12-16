# E1 — Camera and grid

---

### [101] Isometric camera with zoom
- Spec: 4.6 · Depends on: 001
- Why: Everything is seen through this camera; it must feel smooth from day one.
- Details:
  - Camera rig: a pivot node at the lot center, with an orthographic Camera3D on an arm, ~35° down, 45° yaw.
  - Scroll wheel changes orthographic size with smoothing (lerp). Min/max zoom in exported vars.
  - Zoom toward the mouse cursor, not the screen center.
- Acceptance criteria:
  - [ ] View looks like the references (diamond-shaped lot)
  - [ ] Scroll zooms smoothly, clamps at min and max, and zooms toward the cursor
  - [ ] Zoom speed, min, max are exported and listed in architecture.md
- Notes:

### [102] Camera rotation slider
- Spec: 4.6 · Depends on: 101
- Why: Lets you see the corners that walls hide.
- Details:
  - Slider at the bottom center of the screen, 0–360°. Moving it rotates the pivot's yaw smoothly.
  - Shift while dragging snaps to the 4 corners (45°, 135°, 225°, 315°).
  - Ctrl + scroll and the `,` / `.` keys also rotate (in 45° steps), and move the slider to match.
  - Emits `camera_rotated(yaw)` so the wall system (ticket 205) can react.
- Acceptance criteria:
  - [ ] Slider rotates the view all the way around smoothly
  - [ ] Shift snaps to corners; keys and Ctrl+scroll work and keep the slider in sync
  - [ ] `camera_rotated` signal fires and is listed in the signal map
- Notes:

### [103] Camera pan and focus
- Spec: 4.6 · Depends on: 101
- Why: Big houses and yards need moving around.
- Details:
  - Middle mouse drag pans. WASD and arrows pan relative to the current camera rotation.
  - Pan is clamped to the lot plus a margin.
  - F smoothly moves the pivot to the selected object (does nothing if nothing selected yet).
- Acceptance criteria:
  - [ ] All three pan methods work and respect rotation (W always moves "up" on screen)
  - [ ] Can't pan the lot off screen
  - [ ] F focus is wired (tested once selection exists in 308)
- Notes:

### [104] Lot grid and mouse-to-tile picking
- Spec: 4.1 · Depends on: 101
- Why: All placement needs to know which tile and sub-cell the mouse is over.
- Details:
  - Ground plane for a 20 × 20 lot of 4 m tiles (tile size and lot size exported).
  - Grid lines drawn with a shader on the ground (faint), G toggles them.
  - `GridService` (script): converts mouse position → world point → tile coords and 0.5 m sub-cell coords, and tile ↔ world.
  - Hovered tile gets a soft highlight.
- Acceptance criteria:
  - [ ] Hover highlight follows the mouse accurately at every zoom and rotation
  - [ ] G toggles the grid
  - [ ] Changing tile size or lot size in one place resizes everything
- Notes:
