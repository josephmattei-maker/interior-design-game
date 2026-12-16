# Architecture manual

How the code fits together, and how to change things by hand. Claude updates this after every ticket.

## 1. Folder layout
| Folder | What goes there |
|--------|-----------------|
| `scenes/` | `.tscn` files |
| `scripts/` | `.gd` files, mirroring `scenes/` where possible |
| `data/` | Resources (`.tres`): item catalog, sounds, room rules, client briefs, environment |
| `assets/` | Models (`.glb`), textures, audio, UI art, fonts |
| `docs/` | Spec, board, tickets, this manual, references |

## 2. Planned structure (from the design; update as built)
- **HouseData** (pure data) ← commands (undo/redo) change it → **HouseView** (3D) redraws from it. UI and tools never edit nodes directly.
- **PlacementController** runs the current tool (room, item, wall, paint) and the ghost.
- **Catalog**, **Audio**, **Settings** are autoloads.

## 3. Scene tree overview
`scenes/main.tscn` is the scene the game starts in.

```
Main (Node)
  WorldEnvironment        uses data/environment.tres (shows the 2D background behind the 3D world)
  Background (CanvasLayer, layer -1)
    Gradient (TextureRect) fills the screen with data/background_gradient.tres
  Sun (DirectionalLight3D)  simple light and shadows until ticket 601, scripts/lighting/sun.gd
  LotGround               flat ground with grid and highlight, scripts/lot/lot_ground.gd
  Grid                    finds the tile under the mouse, scripts/lot/grid_service.gd
  House                   draws the house data in 3D, scripts/house/house_view.gd
  HouseDemo               temporary, adds and removes rooms until ticket 202
  CameraRig               pivot on the ground, scripts/camera/camera_rig.gd
    Camera3D              narrow-lens camera on an arm
  UI (CanvasLayer)        on-screen controls
    RotationBar           the bottom slider, scenes/ui/rotation_slider.tscn
  TestMarkers             a sofa and a table to look at; temporary, removed once items can be placed
```

## 4. Autoloads
| Name | Script | Purpose |
|------|--------|---------|
| `Catalog` | `scripts/autoload/catalog.gd` | Loads every item in `data/items/` and lists them by category |

An autoload is a script Godot starts automatically, so any other script can use it by name.

## 5. Systems
_One subsection per system, matching spec.md section 4._

### Item catalog (spec 4.4, 5)
Every room, piece of furniture and style is one `ItemDef` file (`.tres`) in `data/items/`. `scripts/data/item_def.gd` defines what fields it has. `Catalog.get_by_category("Furniture")` returns the matching items in file name order.

| Field | Meaning |
|-------|---------|
| `id` | Unique name used by code and save files. Don't change it later. |
| `display_name` | Name shown to the player |
| `category` | Side panel tab, picked from a list |
| `thumbnail` | Picture for the panel tile (empty on placeholders) |
| `scene` | The 3D model (`.tscn` or `.glb`) |
| `footprint` | Width and depth in 0.4 m cells |
| `placement_type` | Floor, wall mounted, in wall, room, floor style, wall style or line |
| `price` | Used by client mode |
| `material_sound` | Wood, fabric, metal, ceramic or stone |
| `room_type_tags` | For example `bedroom` |
| `unlocked` | Whether the player can use it yet |

**Add an item by hand:**
1. In Godot's FileSystem dock, right-click `data/items` and pick Duplicate on an item such as `sofa.tres`.
2. Open the copy and change `id` (it must be unique), `display_name` and anything else.
3. Drag a model scene into `scene`. Press F5. No code changes are needed.

Placeholder models are in `scenes/items/`. A floor item's origin is at the middle of its footprint, on the floor. A wall light's origin is on the wall surface, and a window's is at its center.

### Camera (spec 4.6)
`CameraRig` is a point on the ground that starts at the middle of the lot. It starts turned 45 degrees, and the camera sits on an arm tilted 35 degrees down. The camera has a narrow lens (20 degrees), so far things look slightly smaller, which makes rotating look natural. Zoom is the number of meters that fit from top to bottom at the screen center (`size`); the camera moves closer or farther to match it.

The rig is always at the middle of the screen.
- **Scroll wheel:** sets a target zoom, and the camera eases towards it, straight into the middle of the screen.
- **Right drag (or middle drag):** pans in any direction. The ground stays under the mouse.
- **WASD or arrows:** pans relative to the way you are facing, faster when zoomed out. Ignored while Ctrl is held, so Ctrl+S and Ctrl+D stay free for shortcuts.
- **F:** glides to the selected object. Nothing can be selected until ticket 308, which will call `set_focus_target()` on the camera. Panning stops the glide.
- The middle of the screen can go at most 4 m past the lot edge.
- **Ctrl + drag:** up or down tilts the view, between 20 and 75 degrees (down looks more from above). It does not rotate. Shift + drag does nothing.

A right click is also `cancel`. When placing arrives, only a click without dragging should cancel.

The camera keeps its near and far limits tight around what it can see and tells the sun, which spreads its shadow detail over only that distance. That keeps shadows sharp at every zoom.

**Turning:** the slider, the `,` and `.` keys and Ctrl+scroll all turn the same camera. Keys and Ctrl+scroll go to the next 45 degree step. The camera eases to the new angle. Hold Shift on the slider to snap to the four corner views. The slider only sends requests (`yaw_requested`); the camera does the turning and tells the slider where the handle belongs.

### Lot (spec 4.1)
`data/lot_settings.tres` holds the lot size (20 x 20 tiles), tile size (4 m) and cell size (0.4 m). The ground, grid and camera limits read it, so changing it there resizes everything.

`GridService` (the `Grid` node) turns a screen point into a spot on the ground, then into a tile or a 0.4 m cell. Counting starts at (0, 0) in one corner of the lot. Every frame it checks which tile is under the mouse, and sends `hovered_tile_changed` when that changes. Over the slider or off the lot, the answer is `NO_TILE` (-1, -1).

The ground is drawn by `assets/shaders/lot_grid.gdshader` (a shader is a small program that colors a surface). It draws the tile lines, a lighter 10 x 10 grid inside each tile, and the highlight, so they stay sharp at any zoom. G shows or hides all the lines; the highlight stays.

### House data and view (spec 4.1, 4.2)
`HouseData` (`scripts/data/house_data.gd`) is the house as pure information, with no nodes. It has 2 floors (`FloorData`). Each floor has two dictionaries:

| Dictionary | Key | Value |
|------------|-----|-------|
| `tiles` | `Vector2i` tile | `HouseTile`: `room_id`, `floor_style` |
| `walls` | `Vector3i(x, y, axis)` edge | `HouseWall`: `style_inside`, `style_outside`, `openings` |

A wall exists exactly when its edge has an entry. An edge starts at grid corner (x, y) and runs one tile along x (`Axis.X`) or z (`Axis.Z`). `WallEdge` finds the edge on a side of a tile, and the outline of a group of tiles.

Change the house only through these, which send the signals: `add_room` (returns 0, `NO_ROOM`, if a tile is taken), `remove_room`, `set_walls`, `remove_walls`. Rooms and walls are separate, so the caller handles both. Lot limits are checked by the placing tool, not here.

`HouseView` (the `House` node) listens and rebuilds only the changed floor tiles, walls and corner posts. Walls are shortened by their thickness so they don't overlap the posts. Story height is wall height plus floor thickness.

```
var room := data.add_room(0, [Vector2i(3, 3)])
data.set_walls(0, {WallEdge.of_tile(Vector2i(3, 3), SIDE_TOP): HouseWall.new()})
```

Undo and redo: editing tools (starting with 202) wrap these calls in commands.

### Input actions (spec 4.10)
Defined in Project > Project Settings > Input Map. So far only `zoom_in`, `zoom_out`, `camera_pan_drag`, `camera_rotate_left`, `camera_rotate_right` `snap_rotation`, the four `pan_` actions, `focus_selected` and `toggle_grid` do anything.

| Action | Keys |
|--------|------|
| `select_place` | Left click (also used for click and drag) |
| `cancel` | Right click, Esc |
| `rotate_left` / `rotate_right` | Q / E |
| `rotation_wheel` | R |
| `keep_wall` | Ctrl (held) |
| `free_place` | Alt (held) |
| `multi_select` | Shift (held, with a click) |
| `delete_selected` | Delete, Backspace |
| `duplicate` | Ctrl+D |
| `undo` / `redo` | Ctrl+Z / Ctrl+Y |
| `save` | Ctrl+S |
| `eyedropper` | I |
| `zoom_in` / `zoom_out` | Scroll up / down |
| `camera_rotate_left` / `camera_rotate_right` | `,` / `.`, or Ctrl+scroll up / down |
| `camera_pan_drag` | Right or middle mouse (pan; add Ctrl to tilt) |
| `pan_up` / `pan_down` / `pan_left` / `pan_right` | W S A D, arrows |
| `focus_selected` | F |
| `toggle_view` | Tab |
| `toggle_half_walls` | H |
| `toggle_grid` | G |
| `floor_up` / `floor_down` | Page Up / Page Down |
| `toggle_help` | F1 |
| `snap_rotation` | Shift (held on the slider) |

Note for later tickets: some keys overlap (Ctrl+scroll and scroll, Ctrl+D and D, Ctrl+S and S), so code must check them with `exact_match` turned on.

## 6. Signal map
| Signal | Emitted by | Listened to by | Meaning |
|--------|-----------|----------------|---------|
| `hovered_tile_changed(tile)` | Grid | LotGround | The mouse is over another tile |
| `camera_rotated(yaw)` | CameraRig | nothing yet (walls, ticket 205) | The view turned; yaw is 0 to 360 |
| `yaw_target_changed(yaw)` | CameraRig | Slider | Keys chose a new angle; move the handle |
| `yaw_requested(yaw)` | Slider | CameraRig | The player moved the slider |
| `view_depth_changed(far_distance)` | CameraRig | Sun | Zoom or tilt changed; sets how far shadows are drawn |
| `room_added(floor, room_id, tiles)` | HouseData | HouseView | Floor tiles were added |
| `room_removed(floor, room_id, tiles)` | HouseData | HouseView | Floor tiles were removed |
| `walls_changed(floor, edges)` | HouseData | HouseView | Walls were added, restyled or removed |
| `object_placed(floor, object_id)` / `object_removed` | HouseData | nothing yet (E3) | Declared, not sent yet |

## 7. Tunable values
| Value | Where | Default | Effect |
|-------|-------|---------|--------|
| Background colors | `data/background_gradient.tres` | light blue-grey at top, darker at bottom | Color behind the lot |
| Base resolution | Project Settings > Display > Window | 1920 x 1080 | Size the screen layout is designed for |
| Window mode | same place | Maximized | How the game window opens |
| `min_size` | CameraRig node, Inspector | 8 | Closest zoom (meters of height on screen) |
| `max_size` | CameraRig | 90 | Farthest zoom |
| `start_size` | CameraRig | 78 | Zoom when the game starts |
| `zoom_step` | CameraRig | 1.15 | Zoom change per wheel notch (the zoom speed) |
| `zoom_smoothing` | CameraRig | 12 | Higher is snappier |
| `start_pitch_degrees` | CameraRig | 35 | How far the camera looks down at the start |
| `min_pitch_degrees` / `max_pitch_degrees` | CameraRig | 20 / 75 | Tilt limits |
| `tilt_degrees_per_pixel` | CameraRig | 0.2 | Tilt speed (negative reverses it) |
| `fov_degrees` | CameraRig | 20 | Lens: smaller is flatter, larger has more perspective |
| `rotate_step_degrees` | CameraRig | 45 | Turn per key press or Ctrl+scroll notch |
| `rotate_smoothing` | CameraRig | 12 | Higher turns faster |
| `first_corner_degrees` / `corner_step_degrees` | Slider in rotation_slider.tscn | 45 / 90 | Where Shift snaps |
| Slider size and look | `scenes/ui/rotation_slider.tscn` | 600 wide, dark rounded bar | Appearance |
| `key_pan_speed` | CameraRig | 0.8 | WASD/arrow speed in screen heights per second |
| `pan_margin` | CameraRig | 4 | How far past the lot edge you can pan, in meters |
| `focus_smoothing` | CameraRig | 10 | Higher glides faster with F |
| `cell_size` | `data/lot_settings.tres` | 0.4 m | Furniture snapping cell |
| `line_color`, `line_width` | `data/lot_ground_material.tres` | faint blue-grey, 1.5 px | Grid lines |
| `highlight_color` | same file | soft blue | Hovered tile |
| `ground_color` | same file | off-white | Ground |
| `subdivisions`, `sub_line_color`, `sub_line_width` | same file | 10, very faint, 1 px | Small lines inside each tile |
| `depth_margin` | CameraRig | 10 | Extra depth so tall things are not cut off |
| `start_yaw_degrees` | CameraRig | 45 | Starting turn |
| `lot_tiles`, `tile_size` | `data/lot_settings.tres` | 20 x 20, 4 m | Lot size |
| `wall_height`, `wall_thickness`, `floor_thickness` | `data/house_look.tres` | 2.8, 0.25, 0.1 m | Wall and floor sizes |
| `wall_color`, `floor_color` | same file | warm grey, wood brown | Plain colors until styles exist |
| `seconds_per_step` | HouseDemo node | 1.5 | Demo speed (temporary) |

## 8. Ticket journal (plain language, newest first)
Written for Joseph to read. One entry per completed ticket, added in the same commit as the work. Keep it short and avoid jargon; explain any term you must use.

Entry template:

```
### [ID] Ticket title: date
- **What I did:** 2-4 sentences, plain language.
- **Why I did it this way:** the reasons and any choice I made (and what I rejected).
- **How it works:** how the pieces fit together, in a few lines.
- **Files added or changed:** list, one line each saying what it is for.
- **How to test it:** exact steps in Godot.
- **How to change it by hand:** which value or file to edit for the most likely tweaks.
- **Watch out for:** limits, known rough edges, things later tickets will change.
```

### [105] Lighter 10 x 10 grid: 2026-12-16
- **What I did:** Split every tile into 10 by 10 smaller squares with lighter lines.
- **Why I did it this way:** It is drawn by the same ground shader as the main grid, so it costs almost nothing.
- **How it works:** The shader draws the small lines first and the tile lines on top. G hides both.
- **Files added or changed:**
  - `assets/shaders/lot_grid.gdshader`: draws the small lines
  - `data/lot_ground_material.tres`: their color, width and count
- **How to test it:** Use Project > Reload Current Project, press F5, zoom in, and press G twice.
- **How to change it by hand:** In `data/lot_ground_material.tres` edit `subdivisions`, `sub_line_color` or `sub_line_width`.
- **Watch out for:** The snapping cell was changed from 0.5 m to 0.4 m to match these lines, and item footprints were converted (rounded up). If you change `subdivisions`, change `cell_size` in `data/lot_settings.tres` to match.

### [201] House data model: 2026-12-16
- **What I did:** Made the part of the game that remembers your house (which tiles have floor, which edges have walls) and the part that draws it in 3D. A temporary demo adds and removes two rooms so you can watch it work.
- **Why I did it this way:** The house is kept as plain information, separate from the 3D shapes, so undo, saving, wall merging and client checks only have to read and change that information. Each wall belongs to a tile edge, so two rooms side by side share one edge and can never stack two walls there.
- **How it works:** You change `HouseData` through its functions. It sends a signal saying what changed, and `HouseView` rebuilds only those pieces. A small square post fills each corner where walls meet.
- **Files added or changed:**
  - `scripts/data/house_data.gd`: the house, its functions and signals
  - `scripts/data/floor_data.gd`, `house_tile.gd`, `house_wall.gd`: one story, one tile, one wall
  - `scripts/data/wall_edge.gd`: names tile edges and finds the outline of a room
  - `scripts/data/house_look.gd`, `data/house_look.tres`: wall and floor sizes and colors
  - `scripts/house/house_view.gd`: draws the house
  - `scripts/house/house_demo.gd`: temporary demo, removed in 202
  - `scenes/main.tscn`: adds `House` and `HouseDemo`
- **How to test it:** Use Project > Reload Current Project, then press F5. Every 1.5 seconds: a big room appears near the middle, then a small room next to it, then the small one goes, then the big one. Zoom in and turn the view while it runs.
- **How to change it by hand:** Open `data/house_look.tres` for wall height, thickness and colors. Click `HouseDemo` in `main.tscn` to change the demo speed.
- **Watch out for:** Walls have no white cap yet (202) and all walls show at every angle (205). Wall and floor styles are stored but not drawn until 313. The sofa is partly hidden behind the big room.

### [104] Lot grid and mouse-to-tile picking: 2026-12-16
- **What I did:** Added faint grid lines on the lot, G to hide them, a soft highlight on the tile under the mouse, and the code that works out which tile or small cell the mouse is over.
- **Why I did it this way:** Drawing the lines in a shader keeps them the same thickness at every zoom and costs almost nothing. All the position math is in one place, so room placing can reuse it.
- **How it works:** `Grid` finds the tile under the mouse and tells the ground, which colors that square.
- **Files added or changed:**
  - `scripts/lot/grid_service.gd`: screen, tile and cell conversions
  - `assets/shaders/lot_grid.gdshader`, `data/lot_ground_material.tres`: ground, lines and highlight
  - `scripts/lot/lot_ground.gd`: sizes the ground, handles G and the highlight
  - `scripts/data/lot_settings.gd`: adds `cell_size`
  - `scripts/camera/camera_rig.gd`: now uses the shared ground math
  - `scenes/main.tscn`: adds `Grid`
- **How to test it:** Reload the project, press F5. Move the mouse over the lot: the tile under it lights up. Zoom, rotate and tilt, and check it still matches. Press G twice.
- **How to change it by hand:** Colors and line width are in `data/lot_ground_material.tres`. Sizes are in `data/lot_settings.tres`.
- **Watch out for:** The camera zoom limits do not change by themselves if you make the lot much bigger. The two test boxes are still there.

### [103] Camera pan and focus: 2026-12-16
- **What I did:** Added panning with WASD and the arrow keys, a limit so the lot can't be lost off screen, and the F key to glide to a selected object.
- **Why I did it this way:** Keys move relative to the view, so W is always "up" on screen. Speed follows zoom so it feels the same close up and far away. Right and middle drag panning already existed from 101.
- **How it works:** All panning goes through one function that moves the camera's pivot and applies the limit.
- **Files added or changed:**
  - `scripts/camera/camera_rig.gd`: key panning, focus and the limit
- **How to test it:** Reload the project, press F5. Hold W, A, S, D and the arrows, rotate the view and try again. Hold one until it stops at the edge. F does nothing yet because nothing can be selected.
- **How to change it by hand:** `key_pan_speed`, `pan_margin` and `focus_smoothing` on the CameraRig node.
- **Watch out for:** F can only be tried once selection exists (ticket 308).

### [102] Camera rotation slider: 2026-12-16
- **What I did:** Added a slider at the bottom that turns the view all the way around, Shift to snap to the four corners, and 45 degree turns with `,` `.` or Ctrl+scroll.
- **Why I did it this way:** There is one camera angle and every control changes that one value, so the slider can't disagree with the view. Keys and the slider ease smoothly.
- **How it works:** The slider asks the camera to turn. The camera turns and, when you used keys, tells the slider to move its handle.
- **Files added or changed:**
  - `scripts/ui/rotation_slider.gd`, `scenes/ui/rotation_slider.tscn`: the slider
  - `scripts/camera/camera_rig.gd`: smooth turning, key turns, signals
  - `scenes/main.tscn`: adds the slider and connects it
  - `project.godot`: new `snap_rotation` action (Shift)
- **How to test it:** Reload the project, press F5. Drag the slider end to end. Hold Shift and drag: the view jumps between corners. Press `,` and `.`, and Ctrl+scroll: the handle follows.
- **How to change it by hand:** See the tunable values table (section 7).
- **Watch out for:** The slider's two ends are the same view. It has no labels, and its look is temporary until the side panel sets the style.

### [101] Isometric camera with zoom: 2026-12-16
- **What I did:** Added the angled camera, scroll-wheel zoom to the middle of the screen, right-drag panning, Ctrl+right-drag tilting, sharp shadows, and a plain ground the size of the lot so there is something to look at.
- **Why I did it this way:** A flat (orthographic) camera made the lot seem to change shape while rotating, because nothing showed depth, so I switched to a narrow lens with slight perspective, close to your references. You asked for zoom to go straight to the center instead of following the mouse, and for the right button to pan and rotate. I put the lot size in its own file because the grid ticket needs the same numbers.
- **How it works:** The wheel changes a target zoom and the camera eases there. Dragging moves or turns the pivot, which is the middle of the screen.
- **Files added or changed:**
  - `scripts/camera/camera_rig.gd`: camera angle, zoom, pan, tilt and rotate
  - `scripts/lighting/sun.gd`: keeps shadows sharp
  - `scripts/data/lot_settings.gd`, `data/lot_settings.tres`: lot size
  - `scripts/lot/lot_ground.gd`: sizes the ground
  - `scenes/main.tscn`: ground, camera, sun, test sofa and table
  - `project.godot`: right mouse added to `camera_pan_drag`, and better soft-shadow filtering
  - `data/environment.tres`: soft fill light, and a fix to the background setting from ticket 001, which would have hidden everything 3D
- **How to test it:** Project > Reload Current Project, then F5. You should see a diamond-shaped lot with a blue sofa and a brown table. Scroll: the view zooms into the middle of the screen and stops at both ends. Right drag to pan. Hold Ctrl and right drag up and down to tilt. Zoom in on the sofa: its shadow should have a clean edge.
- **How to change it by hand:** Click `CameraRig` in `main.tscn` and edit the values in the Inspector.
- **Watch out for:** The rotation slider and Ctrl+scroll (102) and WASD and arrow panning (103) are not done yet. The grid lines come in 104.

### [002] Item catalog data format: 2026-12-16
- **What I did:** Made one file format that describes any item, a catalog that loads all of them, and six placeholder items: small room, big room, sofa, table, wall light and window.
- **Why I did it this way:** Adding content should never need code, so the catalog reads whatever is in the folder. It skips a file with a missing or repeated `id` and warns you, so one bad file doesn't break the game.
- **How it works:** When the game starts, `Catalog` loads each `.tres` in `data/items/`. Later tickets (the side panel, placing) ask it for items.
- **Files added or changed:**
  - `scripts/data/item_def.gd`: the item format
  - `scripts/autoload/catalog.gd`: the catalog
  - `data/items/*.tres`: the six items
  - `scenes/items/*.tscn`: colored box models
  - `project.godot`: registers `Catalog` as an autoload
- **How to test it:** Use Project > Reload Current Project. Open `data/items/sofa.tres` to see its fields, and `scenes/items/sofa.tscn` to see its box. Press F5: still the plain background, with no errors or warnings.
- **How to change it by hand:** See "Add an item by hand" in section 5.
- **Watch out for:** Nothing shows in the game yet. The prices are placeholders until client mode.

### [001] Project skeleton and repo setup: 2026-12-16
- **What I did:** Put your Godot project into the repo, added the folders, set up git, added a start scene with a blue-grey background, and registered every control from the spec.
- **Why I did it this way:** Your project was in OneDrive\Documents and the repo was empty, so I copied the project into the repo. The original is untouched. I used a flat 2D gradient behind the 3D world because it looks the same from any camera angle, which a 3D sky would not.
- **How it works:** Godot opens `main.tscn`. Its environment is told to show whatever is drawn on the layer behind the 3D world, and that layer is the gradient.
- **Files added or changed:**
  - `project.godot`: main scene, 1920x1080, input actions
  - `scenes/main.tscn`: the start scene
  - `data/environment.tres`, `data/background_gradient.tres`: background
  - `.gitignore`: keeps Godot's cache, exports and the reference images (other artists' work, kept only on your PC) out of git
  - `.gitattributes`: stores big files (models, images, sounds) with Git LFS, a git add-on for large files
  - `docs/.gdignore`, `assets/blender/.gdignore`: tell Godot not to import those folders
- **How to test it:** In Godot's Project Manager choose Import and pick `C:\Users\josep\interior-design-game\project.godot`. Press F5. You should see the blue-grey gradient and no errors in the bottom panel. Check Project > Project Settings > Input Map for the actions.
- **How to change it by hand:** Open `data/background_gradient.tres` in Godot and edit the two colors.
- **Watch out for:** The controls do nothing yet. Open the project from the repo folder, not the old OneDrive one.
