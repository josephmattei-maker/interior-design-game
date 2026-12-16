# E1 — Camera and grid

---

### [101] Isometric camera with zoom
- Spec: 4.6 · Depends on: 001
- Why: Everything is seen through this camera; it must feel smooth from day one.
- Details:
  - Camera rig: a pivot node at the lot center, with a narrow-lens (20°) Camera3D on an arm, ~35° down, 45° yaw. (Was orthographic; changed 2026-12-16 so rotating looks natural.)
  - Scroll wheel changes orthographic size with smoothing (lerp). Min/max zoom in exported vars.
  - Zoom straight into the screen center (changed by Joseph, 2026-12-16; was: toward the cursor).
  - Right drag pans in any direction. Ctrl + right drag up/down tilts the view (no rotation); Shift + right drag does nothing (Joseph, 2026-12-16).
  - Shadows stay sharp at every zoom (Joseph, 2026-12-16).
- Acceptance criteria:
  - [ ] View looks like the references (diamond-shaped lot)
  - [ ] Scroll zooms smoothly, clamps at min and max, and zooms toward the screen center
  - [ ] Zoom speed, min, max are exported and listed in architecture.md
- Notes: Added `CameraRig` (center zoom, right/middle drag pan, Ctrl + drag tilt, slight perspective, sharp shadows), `LotSettings`, a plain ground and two temporary test boxes. Test: reload the project, press F5, scroll, right drag, Ctrl + right drag, check the shadows up close. Checked in a real run with simulated mouse input.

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
- Notes: Added the bottom slider, Shift corner snap, `,` `.` and Ctrl+scroll in 45 degree steps, and `camera_rotated(yaw)`. Test: reload, F5, try each and watch the handle follow. Checked with simulated input.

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
- Notes: Added WASD and arrow panning, a 4 m limit past the lot, and F focus (`set_focus_target()`, to be called by 308). Test: reload, F5, pan with each key at different rotations. Checked with simulated input, including F against a test object.

### [104] Lot grid and mouse-to-tile picking
- Spec: 4.1 · Depends on: 101
- Why: All placement needs to know which tile and sub-cell the mouse is over.
- Details:
  - Ground plane for a 20 × 20 lot of 4 m tiles (tile size and lot size exported).
  - Grid lines drawn with a shader on the ground (faint), G toggles them.
  - `GridService` (script): converts mouse position → world point → tile coords and 0.4 m sub-cell coords, and tile ↔ world.
  - Hovered tile gets a soft highlight.
- Acceptance criteria:
  - [ ] Hover highlight follows the mouse accurately at every zoom and rotation
  - [ ] G toggles the grid
  - [ ] Changing tile size or lot size in one place resizes everything
- Notes: Added the grid shader, G toggle, hover highlight and `GridService`. Test: reload, F5, move the mouse at different zooms and angles, press G. Checked: tile picking matched at four different views, and changing the lot and tile size resizes the ground and grid.

---

### [105] Lighter 10 × 10 grid inside each tile
- Spec: 4.1 · Depends on: 104
- Why: Asked for by Joseph: finer guide lines inside every building square.
- Details:
  - Each tile is split 10 × 10 by lines lighter than the tile lines. G hides both.
  - The snapping cell is also 0.4 m (Joseph, 2026-12-16), so furniture lands on these lines.
- Acceptance criteria:
  - [x] Every tile shows a lighter 10 × 10 grid
  - [x] Tile lines still stand out
- Notes: Added to the ground shader. Test: reload, F5, zoom in, press G twice. The snapping cell is now 0.4 m to match, and item footprints were converted.
