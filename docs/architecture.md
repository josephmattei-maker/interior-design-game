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
  WorldEnvironment        sky light, reflections and camera effects, data/environment.tres
  Sun (DirectionalLight3D)  simple light and shadows until ticket 601, scripts/lighting/sun.gd
  LotGround               ground mesh with grid and highlight, scripts/lot/lot_ground.gd
  Grid                    finds the tile under the mouse, scripts/lot/grid_service.gd
  House                   draws the house data in 3D, scripts/house/house_view.gd
  Scenery                 trees and bushes around the lot, scripts/lot/scenery.gd
  Grass                   thick grass and flowers, scripts/world/grass.gd
  Horizon                 painted mountains and city skyline, scripts/world/horizon.gd
  Road                    road, pavements, lamps, poles and wires, scripts/world/road.gd
  Neighbors               finished client houses along the road, scripts/world/neighbors.gd
  World                   levels the land and rebuilds the above, scripts/world/world.gd (layout in world_layout.gd, heights in terrain.gd)
  Feedback                sounds and dust when the house changes, scripts/house/build_feedback.gd
  Ghost                   preview of what the tool will do, scripts/house/house_ghost.gd
  Objects                 shows placed things, scripts/items/object_view.gd
  BuildController         runs the building tools, scripts/tools/build_controller.gd
  CameraRig               pivot on the ground, scripts/camera/camera_rig.gd
    Camera3D              narrow-lens camera on an arm
  UI (CanvasLayer)        on-screen controls
    SidePanel             tabs, search and tiles, scenes/ui/side_panel.tscn
    ShortcutsPanel        every key, F1, scenes/ui/shortcuts_panel.tscn
    HintBar               one line of help about the tool in hand, scenes/ui/hint_bar.tscn
    StatsBar              floor area, rooms and wall length, scenes/ui/stats_bar.tscn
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
| `collection` | The furniture collection it belongs to, empty for the rest |
| `level` | Player level its collection opens at |
| `model_path`, `picture_path` | Used in place of `scene` and `thumbnail` by collection pieces, so they load only when shown |

**Furniture collections.** Twenty collections of 57 pieces each. `assets/blender/set_collections.py` holds one line per collection (its woods, cloths, legs, arms, backs, door fronts, handles, tops and shades), the level it opens at and its price factor. `make_collections.py` builds models, pictures and item files from it: `blender --background --python assets/blender/make_collections.py -- lookout` builds one collection. The side panel lists collections in a drop-down and makes tiles 60 at a time as you scroll.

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
| `tiles` | `Vector2i` cell (0.4 m) | `HouseTile`: `room_id`, `floor_style` |
| `walls` | `Vector3i(x, y, axis)` edge | `HouseWall`: `kind`, `style_inside`, `style_outside`, `openings` |

A wall exists exactly when its edge has an entry. An edge starts at grid corner (x, y) and runs one cell along x (`Axis.X`) or z (`Axis.Z`). `WallEdge` finds the edges of a tile or a group of tiles.

Only `change_tiles` and `change_walls` write to the house (a `null` value removes), and they send the signals. `HouseView` (the `House` node) listens and rebuilds only what changed: one floor object per room, and walls joined into straight runs with a post at each end. The house is kept on the small 0.4 m grid; the large 4 m squares are only what Small and Big rooms line up with.

### Building (spec 4.2)
```
mouse -> BuildController -> current BuildTool -> HouseEdit -> HouseHistory -> HouseData -> HouseView
                                     \-> GhostShape -> HouseGhost (preview)
```
- `BuildController` owns the current tool. Esc or a right click without dragging cancels.
- A `BuildTool` (`scripts/tools/`) turns mouse input into a preview and an edit.
- `RoomPlanner` (`scripts/house/room_planner.gd`) holds the rules for what a room action changes.
- `HouseEdit` is one reversible change. `HouseHistory` applies it and can undo it.
- With no building tool in hand, `SelectTool` selects, moves and deletes rooms.
- Wall pieces are `WallItemDef` files in `data/items/` (shape, height, color, price). A room wall has an empty `kind`.

### Wall views (spec 4.3)
`WallViewRules` picks a height for every wall. Exterior shows all walls in full. Interior cuts outer walls that face the camera, and walls with rooms on both sides or on neither, to `low_wall_height`. `HouseView` builds only the part below that height, so arches and glass are cut off, not squashed.

### Placing and editing objects (spec 4.4, 4.5, 4.7)
- A placed thing is a `PlacedObject` in `FloorData.objects`: item id, position, rotation, height, and for wall items the wall edge and side, for small props the parent object.
- `Placer` (`scripts/items/placer.gd`) turns the mouse ray into a spot on the floor, a wall face, a table top or the ceiling, and says whether it is allowed. `PlacementRules` has the footprint overlap math; `ObjectRules` moves or removes things that depend on a removed wall or a moved table.
- Tools: `PlaceTool` (click and drag to paint copies), `SelectTool` (select, box select, move, turn, wheel, delete), `PaintTool` (floor and wall finishes). All changes are `HouseEdit`s, so they undo.
- `ObjectView` (`scripts/items/object_view.gd`) shows the models, drops new ones in, hides wall items with their wall, lights lamps and tints the selection.
- Doors and windows: `HouseView` reads the door and window objects and leaves holes in the walls for them.
- Finishes are `StyleItemDef` files; `assets/shaders/style.gdshaderinc` draws the patterns.
- Models, thumbnails and most item files are generated by `assets/blender/make_models.py` (run Blender with `--background --python`). Editing a generated `.tres` by hand is lost on the next run.
- `SidePanel` (`scripts/ui/side_panel.gd`) lists the catalog; `ShortcutsPanel` lists keys from the Input Map.

### The world outside
`scripts/world/` draws everything past your walls. `world_layout.gd` says where the road and plots are and `terrain.gd` gives the ground height (flat under owned land, bumpy elsewhere). `world.gd` rebuilds `grass.gd`, `road.gd` and `neighbors.gd` when land changes. `flora.gd` models the trees, bushes and rocks in code and `grove.gd` plants them; `street_home.gd` is the suburban house on a plot nobody has filled. The painted sky, foliage and mountains are shaders in `assets/shaders/`, and `DayCycle` recolours them by time of day.

### Input actions (spec 4.10)
Defined in Project > Project Settings > Input Map. In use so far: zoom, camera rotate and pan, `snap_rotation`, `focus_selected`, `toggle_grid`, `select_place`, `cancel`, `keep_wall`, `delete_selected`, `undo`, `redo`, `toggle_view`, `toggle_help`, `rotate_left`, `rotate_right`, `rotation_wheel`, `free_place`, `toggle_snap`, `multi_select`, `duplicate` and `eyedropper`.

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
| `toggle_snap` | N |
| `zoom_in` / `zoom_out` | Scroll up / down |
| `camera_rotate_left` / `camera_rotate_right` | `,` / `.`, or Ctrl+scroll up / down |
| `camera_pan_drag` | Right or middle mouse (pan; add Ctrl to tilt) |
| `pan_up` / `pan_down` / `pan_left` / `pan_right` | W S A D, arrows |
| `focus_selected` | F |
| `toggle_view` | Tab |
| `toggle_grid` | G |
| `floor_up` / `floor_down` | Page Up / Page Down |
| `toggle_help` | F1 |
| `snap_rotation` | Shift (held on the slider) |

Note for later tickets: some keys overlap (Ctrl+scroll and scroll, Ctrl+D and D, Ctrl+S and S), so code must check them with `exact_match` turned on.

## 6. Signal map
| Signal | Emitted by | Listened to by | Meaning |
|--------|-----------|----------------|---------|
| `hovered_tile_changed(tile)` | Grid | LotGround | The mouse is over another tile |
| `camera_rotated(yaw)` | CameraRig | HouseView | The view turned; yaw is 0 to 360. Decides which walls face you |
| `tool_cleared` | BuildController | SidePanel | Esc or right click put the tool away |
| `hint_changed(text)` | BuildController | HintBar | Another line of help is needed |
| `building_changed(on)` | BuildController | HouseView, LotGround | Show or hide the small grid |
| `yaw_target_changed(yaw)` | CameraRig | Slider | Keys chose a new angle; move the handle |
| `yaw_requested(yaw)` | Slider | CameraRig | The player moved the slider |
| `view_depth_changed(far_distance)` | CameraRig | Sun | Zoom or tilt changed; sets how far shadows are drawn |
| `room_added(floor, room_id, tiles)` | HouseData | HouseView | Floor tiles were added |
| `room_removed(floor, room_id, tiles)` | HouseData | HouseView | Floor tiles were removed |
| `walls_changed(floor, edges)` | HouseData | HouseView | Walls were added, restyled or removed |
| `objects_changed(floor, ids)` | HouseData | ObjectView, HouseView | Things were added, changed or removed |
| `walls_rebuilt` | HouseView | ObjectView | Wall heights may have changed |
| `object_dropped(item)` | ObjectView | Feedback | A new thing landed; plays its sound |
| `item_picked(id)` / `snapping_changed(on)` | BuildController | SidePanel | Eyedropper used, or snapping switched |
| `focus_changed(node)` | SelectTool | CameraRig | What F should look at |

## 7. Tunable values
| Value | Where | Default | Effect |
|-------|-------|---------|--------|
| Collection levels and prices | `LEVELS` and `PRICES` in `assets/blender/set_collections.py`, then rebuild | 2 to 48 | When each collection opens and what it costs |
| `max_level`, `xp_scale` | `scripts/client/progression_rules.gd` | 50, 40 | Top level and experience per level |
| `collection_size` | FurnitureSets resource | 7 | Pieces that complete a collection's set bonus |
| `tile_batch` | SidePanel node | 60 | Tiles made at a time in the furniture list |
| Sky, sun warmth, shadow softness, glow | `data/environment.tres` and the Sun node | | Overall lighting |
| Antialiasing and shadow detail | Project Settings > Rendering | MSAA 4x, 4096 | Smooth edges and shadows; lower them on a slow PC |
| Base resolution | Project Settings > Display > Window | 1920 x 1080 | Size the screen layout is designed for |
| Window mode | same place | Maximized | How the game window opens |
| `min_size` | CameraRig node, Inspector | 8 | Closest zoom (meters of height on screen) |
| `max_size` | CameraRig | 90 | Farthest zoom |
| `start_size` | CameraRig | 46 | Zoom when the game starts |
| `zoom_step` | CameraRig | 1.15 | Zoom change per wheel notch (the zoom speed) |
| `zoom_smoothing` | CameraRig | 12 | Higher is snappier |
| `start_pitch_degrees` | CameraRig | 35 | How far the camera looks down at the start |
| `min_pitch_degrees` / `max_pitch_degrees` | CameraRig | 20 / 75 | Tilt limits |
| `tilt_degrees_per_pixel` | CameraRig | 0.2 | Tilt speed (negative reverses it) |
| `fov_degrees` | CameraRig | 20 | Lens: smaller is flatter, larger has more perspective |
| `rotate_step_degrees` | CameraRig | 45 | Turn per key press or Ctrl+scroll notch |
| `rotate_smoothing` | CameraRig | 12 | Higher turns faster |
| `road_row` | `data/lot_settings.tres` | 10 | Last row of land that can be bought; the road is past it |
| `verge_width`, `pavement_width`, `road_width`, `places` | WorldLayout | 1.5, 2, 7 | The street and where neighbours stand |
| `BUMP_HEIGHT`, `HILL_HEIGHT`, `BLEND` | `scripts/world/terrain.gd` | 0.55, 9, 4 | How bumpy the ground is |
| `near_density`, `far_density`, `lawn_height`, `wild_height` | Grass | 3, 0.45, 0.075, 0.3 | How thick and tall the grass is |
| `ranges`, `city_distance`, `city_angle` | `scripts/world/horizon.gd` | 520/800/1150 m, 470, 9 | Mountains and city |
| `clear_air`, `haze_depth` | DayCycle | 45, 480 | Where the far haze starts and how deep it is |
| `sky_top`, `sky_horizon`, `cloud`, `haze`, `mountain` | `data/time_*.tres` | | Painted colours for each time of day |
| `tree_count`, `far_tree_count`, `bush_count`, `rock_count` | Scenery | 150, 2200, 220, 90 | How much countryside is planted |
| `play_save_seconds` | ClientMode | 20 | How often play time is written down |
| `IN_SECONDS` / `OUT_SECONDS` | `scripts/ui/ui_fade.gd` | 0.16 / 0.12 | Menu and panel fades |
| `rise`, `in_seconds`, `base_seconds`, `height_share` | Toast | 18, 0.22, 1.6, 0.42 | How popup messages move, last and where they sit |
| `key_pan_speed` | CameraRig | 0.8 | WASD/arrow speed in screen heights per second |
| `pan_margin` | CameraRig | 4 | How far past the lot edge you can pan, in meters |
| `pan_smoothing` | CameraRig, Neighborhood | 10 | Higher follows drag, keys and F faster |
| `cell_size` | `data/lot_settings.tres` | 0.4 m | Furniture snapping cell |
| `line_color`, `line_width` | `data/lot_ground_material.tres` | faint blue-grey, 1.5 px | Grid lines |
| `highlight_color` | same file | soft blue | Hovered tile |
| `ground_color` | `assets/shaders/lot_grid.gdshader` | grass green | Ground |
| `subdivisions`, `sub_line_color`, `sub_line_width` | same file | 10, very faint, 1 px | Small lines inside each tile |
| `depth_margin` | CameraRig | 10 | Extra depth so tall things are not cut off |
| `start_yaw_degrees` | CameraRig | 45 | Starting turn |
| `lot_tiles`, `tile_size` | `data/lot_settings.tres` | 20 x 20, 4 m | Lot size |
| `wall_height`, `wall_thickness`, `floor_thickness` | `data/house_look.tres` | 2.8, 0.18, 0.1 m | Wall and floor sizes |
| `wall_color`, `floor_color` | same file | warm grey, wood brown | Plain colors until styles exist |
| `cap_height`, `cap_color` | `data/house_look.tres` | 0.1 m, white | Strip on top of walls |
| `valid_color`, `invalid_color`, `selected_color` | same file | green, red, blue | Preview colors |
| `low_wall_height` | `data/house_look.tres` | 1 m | Height of cut walls in interior view |
| `drop_height`, `drop_seconds` | same file | 0.5 m, 0.28 s | How a new room drops into place |
| Panel and button colors | `data/ui_theme.tres` | off-white, blue | Look of the build panel and help line |
| `arch_width`, `arch_spring_height`, `arch_slices` | same file | 2.2 m, 1.2 m, 20 | Arch opening |
| `siding_color`, `baseboard_color`, `baseboard_height` | `data/house_look.tres` | sage, white, 0.14 m | Outside walls and inside trim |
| `tree_count`, `bush_count`, `planting_seed` | Scenery node | 130, 160, 7 | The garden around the lot |
| `volume_db`, `dust_amount` | Feedback node | -8, 36 | Building sounds and dust |
| `drop_height`, `drop_seconds`, `squash`, `turn_seconds`, `light_range`, `light_limit`, `shadow_limit` | Objects node | 0.1 m, 0.12 s, 0.96, 0.12 s, 5 m, 24, 2 | How things land and how lamps light |
| `hover_lift`, `hover_scale`, `hover_seconds`, `drag_fade_seconds` | SidePanel node | 4, 1.05, 0.12 s, 0.15 s | Tile animation |
| `grow_seconds` | Ghost node | 0.15 s | Preview growing in |
| `history_limit`, `click_slop_pixels` | BuildController | 200, 6 | Undo depth; how far a right click may move |

## 8. Ticket journal (plain language, newest first)
Written for Joseph to read. One entry per completed ticket, added in the same commit as the work. Keep it short and avoid jargon; explain any term you must use.

### [Extra] Twenty furniture collections and more career: 2026-12-18
- **1,140 new objects** in 20 collections (Lookout, Lakeside, Scandi, Gatsby and more). Each collection has its own legs, arms, backs, doors, handles and lamps.
- **Collection drop-down** at the top of the furniture list, to see one collection at a time.
- **Levels go to 50.** A collection opens at its level, shown in the shop as one padlock. Matching pieces in a room earn the set bonus.
- **150 clients.** The 100 new ones sit between the old ones, ask for pieces from a collection and give one away early.
- **Career page** shows how many collections are open. New room icons.

### [Extra] Painted look and the suburban street: 2026-12-18
- **New sky, light and haze** for day, sunset and night, with painted clouds, three mountain ranges and a city down the road.
- **New trees, bushes and rocks** with painted colours (pines, birches, broadleaf, autumn). They are modelled in code (`scripts/world/flora.gd`).
- **Neighbour houses** with porches, garages and picket fences stand on plots you have not filled. Their windows light up in the evening.
- **Golden grass.** The far haze now stays on at every graphics preset; the Haze option only thickens it.
- Medium preset measured at about 12 ms a frame (over 60 fps) on your card.

### [Extra] The road, the neighbourhood and the ground: 2026-12-18
- **Your land starts against a road** and can only grow away from it (`road_row` in `data/lot_settings.tres`). Plots already in that spot keep working.
- **The neighbourhood view is gone.** Finished client houses now stand along the road, always visible, and you can walk out to the street from your house.
- **The ground is bumpy** away from your land, level under it, and covered in grass: short lawn on land you own or can buy, long grass beyond.
- **Street:** poles with sagging wires, street lamps that light up at sunset and night, pavements and a yellow centre line.
- **The example house** is built further back, with its front-garden things moved behind it.

### [Extra] Interface rework: 2026-12-18
- **Side panel:** no title; four tabs, Structure, Furniture, Outdoor and Colors (Wall styles and Paint). Plants moved to Furniture.
- **Gone:** the bottom rotate slider (turn with Q and E or Ctrl+scroll), the Dark trim switch, the Arch wall item (old saves that use it still load) and the Street button in the top bar.
- **Menu:** "Free build" is now "My home". A new Career page shows your level, clients completed and time played (counted from today).
- **Messages** now rise into the middle of the screen (`scripts/ui/toast.gd`). Menus and panels fade in and out (`scripts/ui/ui_fade.gd`).
- **Deleting a graphics preset** now asks: a Confirm delete button appears beside Delete.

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

### [Extra] Room requirements count every version of an item: 2026-12-18
- `ItemKinds` groups items into families (rug, toilet, tub or shower, basin, sofa and so on). A collection's piece counts like the plain one, so any rug meets a rug wish and any washstand is a sink.
- A bathroom now needs a toilet, a tub or shower, and a sink. A porch has to be an open room (Porch or Patio). A backyard is a new room type: something to use and something growing, anywhere behind the house. Garages work indoors or on a driveway.
- Made-up clients ask for garages, porches and backyards. In the written list, every third client from number 21 asks for a backyard, and every third from number 75 asks for a garage with a car (the car is $24,000 in the shop). Their budgets went up to match.
- **How to test it:** furnish a bathroom with a collection washstand, then put a picnic table and a flower bed behind the house.

### [Extra] Paint by the square or the whole house, and use the roof: 2026-12-18
- Floor coverings and wall styles have three sizes: **Small squares**, **Room or wall** (as before) and **Whole house** (both stories).
- The Roof tab has **Whole roof** and **Small squares**. With squares on, a covering becomes a brush (`RoofPaintTool`), and there is a new **Grass** covering. Picking a covering for the whole roof clears the painted squares.
- Furniture and props can stand on the roof in the outside view. They follow the roof when it changes and are hidden in the inside view. You cannot walk up there.
- **How to test it:** switch to Outside, paint some grass on the roof, then put a lawn chair on it.

### [Extra] Things block only where they really are: 2026-12-18
- `WalkShapes` now keeps which heights of each square of a model are filled, not just its tallest point. You walk under a pergola and between its posts, a table stops you unless you crouch under it, and things can be placed in each other's gaps (`WalkShapes.clash`).
- Things placed in a gazebo stand on its deck. Clicking through a gap in a pergola reaches what is behind it.
- Each model is measured the first time it is needed, which takes about 60 ms on average, twice as long as before.
- **How to test it:** walk through a pergola and into a gazebo through its opening, then put a lawn chair inside each.

### [Extra] Two wall delete tools: 2026-12-18
- **Delete full wall** takes every straight wall you click or drag across. **Delete wall piece** takes only the small pieces themselves (`WallTool.fine`).
- **How to test it:** Structure, then Walls, and try both on a room.

### [Extra] Stories join up: 2026-12-18
- Full walls are now one floor thickness taller, so a story upstairs sits on them with no gap and no cap line between.
- The roof of a single-story part no longer dips into the room where it meets the second story, or runs through a balcony floor, and walking shows a plain ceiling under every upstairs floor.
- **How to test it:** build upstairs over only part of the house, look from outside, then walk in and look up.

### [Extra] No invisible block at the top of stairs: 2026-12-18
- While on the stairs the walker bumped into the walls of the story below, so a downstairs wall under the landing stopped you. The upper half of a staircase now uses the upper story's walls (`WalkWorld.solid_story`).
- **How to test it:** put a wall downstairs just past where the stairs land, then walk up.

### [Extra] Pointing at walls picks the right piece: 2026-12-18
- The pointer was read 7 cm off along each wall (`HouseView.pick_face`), so paint often went to the piece next door or nowhere.
- **How to test it:** paint walls, clicking near the ends of pieces, from several angles.

### [Extra] The edge of your land works: 2026-12-18
- Big rooms slide back onto your land, furniture no longer hangs off it, and doors, windows and paint work on edge walls seen from outside.
- **How to test it:** buy nothing, and build right up to the edge from several camera angles.

### [Extra] Buying land no longer freezes: 2026-12-18
- Buying a plot stopped the game for about 2 s. The ground and grass are now worked out on a second thread (`world.gd`) and swapped in about 3 s later, one grass kind per frame.
- The side panel and shop only rebuild when the purchase changes what they list.
- **How to test it:** buy a plot and keep moving the camera.

### [Extra] Search no longer freezes the game: 2026-12-18
- Typing in the search box hit a script error (an untyped empty list in `side_panel.gd`), which pauses a game run from the editor.
- **How to test it:** type "sofa" in the search box.

### [Extra] Faster start, faster High: 2026-12-18
- **Start up** went from about 13.5 s to 8 s (launch to quit, on your PC). Items are read on several threads (`catalog.gd`), and the ground and grass measure their heights on every core (`Terrain.heights`). The land looks exactly the same.
- **High** is 58 to 69 fps in the building view: 2x edge smoothing and one step less shadow blur, which looked the same side by side. Ultra has the softer shadow step too.
- **How to test it:** press High again in the graphics settings (saved settings do not change by themselves).
- **Watch out for:** do not load items with plain worker threads. It froze the game when a window was open.

### [Extra] Dead code removed: 2026-12-18
- Removed five functions and one setting that nothing used. The game does not change.
- **How to test it:** play as usual.

### [Extra] Mirrored things no longer go dark: 2026-12-18
- Anything flipped with Alt+Q, and the second of a pair of doors, was lit inside out. `items/mirroring.gd` now rebuilds the shape flipped instead of using a negative scale. Double and French doors on a walk use it too.
- **How to test it:** place two doors touching and look at them in daylight; both halves are the same colour.

### [Extra] Mirroring, paired doors, command box and shadows: 2026-12-18
- **Alt+Q** flips the selection or the thing being placed left to right (`mirrored` on `PlacedObject`, saved with the house). Stairs are left alone.
- **Two single doors side by side** (two doors or two glass doors, touching) face their handles inwards, lose the jambs between them and open together (`items/door_pairs.gd`). It is worked out from where they stand, so deleting one restores the other.
- **F4** opens the command box (`ui/command_console.gd`): `playerspeed 2`, `fly on` / `fly off`, `cash +500` / `cash -500`. Flying passes through walls.
- **Shadow distance** (Settings, Lighting, Shadows) sets how far shadows reach on a walk, 30 to 250 m, default High (120 m). It was fixed at 45 m. Up to four lamps now cast shadows, not two.
- **Sky:** the clouds now join up all the way round (there was a seam due north). **Fullscreen** is on by default.
- **How to test it:** place two doors touching, walk up and open one. Press F4 while walking and type `fly on`.
- **Watch out for:** the far woods, grass and wires still cast no shadows, to keep the frame rate.

### [Extra] Black rooms on a walk: 2026-12-18
- **Rooms were nearly black inside** with Bounced light on Dynamic or Path-traced style. That light (SDFGI) takes over the even room light, gets very little into a closed room and leaks sun round the ceiling.
- **A walk now turns it off** and uses the even room light with screen-space bounce. It comes back when you leave (`graphics_applier.gd`, `_on_walk_changed`).
- **How to test it:** walk into a room with no windows. **Watch out for:** outdoors on a walk loses the probe bounce too.

### [Extra] Walking: jump on things, walk through plants, skateboard: 2026-12-18
- **Hitboxes now follow the model.** `walk_shapes.gd` measures each model square by square (8 cm), so a sofa's seat is low and its back is high. You can stand on anything your feet clear: jump height is 0.65 m and you step up 0.2 m (`jump_height`, `step_height` on the Walkthrough node).
- **Plants, bushes and flowers** are walked straight through (`SOFT` in `walk_world.gd` and the Plants category). Trees only block at the trunk.
- **X is a skateboard** while walking: faster, rolls on after you let go, leans into turns (`skateboard.gd`, speeds in the Skateboard group). It has no rolling sound yet.

### [Extra] Controls: pause menu, zoom lock, box selection: 2026-12-18
- **Escape on a walk** opens a pause menu (Keep walking, Back to building, Settings, Quit). F2 still leaves at once.
- **The wheel no longer zooms** while the pointer is on a panel or a menu is open (`camera_rig.gd`; menus are in the `modal_ui` group).
- **Right click in Land mode** no longer leaves it; only Escape or Done does.
- **Shift-drag** draws a box on the screen, even when it starts on a rug or table, and selects everything inside (`select_tool.gd`).
- **Walking hides** the plots, grid and highlight (`LotGround.set_walking`).

### [Extra] Smoothing, light, lamps and windows: 2026-12-18
- **MSAA 4x and 8x turned the picture black.** With screen effects on (reflections, corner shading or bounced light), the Vulkan driver on your RX 590 breaks. The game now uses Direct3D 12 again (`project.godot`, `rendering_device/driver.windows`), which draws all of them correctly. It costs 1 to 2 ms a frame.
- **Rooms getting brighter and brighter** (Dynamic and Path-traced style): the bounced light fed back into itself. The Bounce count slider is now scaled down (`BOUNCE_FEEDBACK` in `graphics_applier.gd`).
- **Auto exposure** is a new switch under Settings, Image. It starts off.
- **Floor lamps** threw two hard beams because the lamp's own shade cast shadows. Lamp models no longer block their own light (`object_view.gd`).
- **Gap under windows:** the hole in the wall was cut 10 cm lower than the window stood (`house_view.gd`, `_holes`).

### [Extra] My houses starts tucked away: 2026-12-18
- **What I did:** The My houses panel is now hidden when the game starts. A small house tab sticks out of the left edge; click it to open the panel, and Hide tucks it away again. The tab and panel now sit under the main menu and other windows instead of on top of them.
- **Files added or changed:** `saves_panel.gd`, `assets/icons/houses.svg` (new).
- **How to test:** Start the game, choose Free build, click the tab on the left.

### [Extra] Walking the neighborhood: 2026-12-18

- **What I did:** In the neighborhood view you can now walk the street in first person. Press F2 or the "Walk here" button. F2 or Esc takes you back up to the overview, over the spot you stopped.
- **How it works:** It is the same walker as inside your house (same keys, same feel). Instead of the house's walls it gets a list of solid things on the street: the houses, fences, trees, lamp posts, cars and garden furniture. You cannot go into the houses from the street, and the walk stops at the edge of the plots.
- **Files added or changed:** `street_world.gd` (new), `walkthrough.gd`, `neighborhood.gd`, `neighbor_house.gd`, `street.gd`, `yard.gd`, `walk_world.gd`, `shortcuts_panel.gd`. The room names from your house no longer show on the street.
- **How to change it by hand:** `SOLID_HEIGHT` and `TRUNK` in `street_world.gd` set what you bump into. `street_shadow_distance` on the Walkthrough node sets how far shadows reach outdoors.

### [Extra] Retro look is a switch: 2026-12-18
- **What I did:** RETRO is no longer a secret code. It is a switch called Retro look in Settings, Effects. Text and menus stay sharp.
- **How it works:** It is an ordinary graphics option that does not change your quality preset. If you had the code on, the switch starts on.
- **Files added or changed:** `graphics_options.gd`, `graphics_settings.gd`, `settings_panel.gd`, `misc_page.gd`.
- **How to test:** Settings, Effects, turn Retro look on and off.

### [Extra] Performance pass and stiffer panning: 2026-12-18
- **What I did:** Got High and Ultra close to 60 fps on your PC, and made the camera stiffness slider work on panning too. The full write-up is `docs/performance.md`.
- **Why I did it this way:** Measuring showed the graphics card was spending most of its time on grass and trees you could not see, and on Ultra's very wide shadow blur.
- **How it works:** `Foliage.plant` splits plants into squares (`chunk_size` on Scenery, PlotTrees and Street) that are skipped when out of view. The camera glides towards a target spot instead of jumping to it.
- **Files added or changed:** `foliage.gd`, `scenery.gd`, `plot_trees.gd`, `street.gd`, `camera_rig.gd`, `neighborhood.gd`, `house_view.gd`, `wall_view_rules.gd`, `graphics_options.gd`, `graphics_applier.gd`, `project.godot`.
- **How to test:** Reopen Godot, pick Ultra, then drag the view with the stiffness slider low and high.
- **How to change it by hand:** `pan_smoothing` on the CameraRig; the Ultra line in `graphics_options.gd`.

### [605] [606] All-new sound and music from your examples: 2026-12-18
- **What I did:** Replaced the game's audio with new versions of the clips you sent. Footsteps are now 12 single steps picked at random, the music is four slow pad songs played in random order with silence between, and day changes to night through a stretch of silence. The RETRO code no longer blurs any text.
- **Why I did it this way:** Your recordings are realistic already, so I reworked them (cut the dead space, shifted pitch, layered, reordered) instead of building sounds from scratch. The originals stay only on your PC. You asked to keep the fire and birds, so those are unchanged.
- **How it works:** Sound effects and music sit in separate folders and on separate volume sliders. Every effect changes pitch and level a little each time it plays. Buttons tick, main buttons sound fuller, setting furniture down thuds, money and unlocks shimmer, a new level plays your level-up clip, and a blocked action plays the rejection cue.
- **Files added or changed:** `assets/audio/make_audio.py` (makes the files), `assets/audio/sfx/` and `music/`, `scripts/audio/soundscape.gd` and `ui_sounds.gd`, `scripts/walkthrough/sfx.gd` and `footsteps.gd`, `scripts/effects/retro_text.gd`, `tools/decode_mp3.gd`, `docs/references/credits.md`, and small hooks in the scripts that trigger sounds.
- **How to test it:** Press F5. Click buttons, set a chair down, press Night and listen to the fade. Press Walk, move, jump, open a door, switch a lamp, light the fire.
- **How to change it by hand:** Levels of effects are in `VOLUME_DB` in `scripts/walkthrough/sfx.gd`. Music and outdoor levels, fade and silence length are on the Soundscape node. Step spacing is `stride` in `footsteps.gd`.
- **Watch out for:** Record players can't be used until you say which tunes go on them (`Records.ALL` in `records.gd`; the three tunes are already in `assets/audio/music/`). Night has no music of its own yet. The level-up clip will also serve achievements when those exist.

### [Extra] Neighborhood: 2026-12-17

- **What I did:** A Street button in the top bar (or F3) zooms out to a street with a road, pavements and lamp posts. Your own home stands on the first plot and every client house you finished (at least one star) follows on the plots after it, so the street grows as you work. Each house has a name label, and the next free plot says "Empty plot". Fly with W A S D or drag, zoom with the wheel, Esc or F3 goes back.
- **Why:** To give finished jobs a place to live and show progress at a glance. Houses are rebuilt from their saved text each time, so nothing extra is stored.
- **How it works:** `Neighborhood` (scripts/neighborhood/neighborhood.gd) puts the editor away, builds a `Street`, and makes one `NeighborHouse` per saved house (its own copy of the house drawing code with the roof on, turned so the front door faces the road and scaled down if bigger than a plot). `StreetLayout` holds the spacing numbers. The street is built 700 m away from the lot so the two never overlap. `ClientMode` gained `home_text()` and `finished_houses()`.
- **How to test:** Finish a client job (or give a client a star), press Street. Your home and that house are on the road.
- **How to change by hand:** spacing and plot size are in the StreetLayout resource on the Neighborhood node; camera limits and speed are exports on the same node.
- **Watch out for:** Random clients are not shown (their houses aren't kept). Labels overlap when zoomed far out. Houses drawn here have no interior lamps.

### [Extra] Walkthrough mode: 2026-12-17

- **What I did:** A Walk button in the top bar (or F2) puts you inside your finished house in first person, just inside the front door. W A S D walks, Shift runs, the mouse looks around, stairs can be climbed, and E or a click opens and closes the door you are looking at. Esc or F2 takes you back to the editor exactly as it was.
- **Why:** So you can feel the house instead of only seeing it from above. Doors needed real moving parts, so I made separate frame and leaf models for every door type (single, glass, double, french, gate swing; garage rolls up; sliding glass slides). The editor keeps its normal models.
- **How it works:** `Walkthrough` (scripts/walkthrough/walkthrough.gd) switches to full walls and the roof, hides the panels, turns off the build tools and drives a first-person camera. `WalkWorld` turns the house into boxes seen from above (walls, furniture, stairwell railings, closed doors) and handles stairs as ramps. `WalkDoors` swaps each door for a frame and a moving leaf. `WalkCeiling` adds a plain ceiling under the roof.
- **Files:** scripts/walkthrough/*.gd, assets/blender/make_door_parts.py, assets/models/doors/, plus small changes to view_bar.gd, house_view.gd (is_exterior), build_controller.gd (put_tools_away), build_feedback.gd (tone is public), shortcuts_panel.gd, project.godot (toggle_walkthrough F2, interact E) and main.tscn (Walkthrough node).
- **How to test:** Show an example house, press Walk. Walk to a door, press E. Build stairs and a second floor and climb them. Esc to leave.
- **How to change by hand:** speeds, eye height, mouse sensitivity and reach are exports on the Walkthrough node; door swing angle and speed on WalkDoors. Rebuild door models with Blender: `blender --background --python assets/blender/make_door_parts.py`.
- **Watch out for:** The open door leaf has no collision. Fence gates were only checked by eye. Nothing can be edited while walking.

### [Extra] Second round: closed jobs, new sets, trees and a finished street

- A handed-in job is closed for good. Its timelapse is kept (`film_file.gd`, one `.film` file per
  client) and "Watch build" in the client list replays it at any time. Random clients are not listed.
- Walls are 3.4 m by default. Ceiling items now follow the ceiling, so houses saved with 2.8 m walls
  do not end up with lamps floating under it.
- Settings, Misc has a field of view slider for walking (60 to 110 degrees).
- Trees come in small, normal and large. Each has four models, and `ItemDef.instance` picks one, turns
  and sizes it from the spot it stands on, so it is the same after loading. Build them with
  `assets/blender/set_trees.py`.
- All 35 set pieces were redrawn after real furniture classics, so sets differ by shape, in natural colors.
- The street has verges, crossings, turning circles, a park, woods and hills (`street.gd`), and each
  plot gets a boundary, path, drive, car and planting that keeps clear of the house (`yard.gd`).

### [Extra] Build timelapse
After you hand a house in to a client, the result card has a "Watch the build as a timelapse" button. The undo history now also keeps a plain list of every edit still in force (`HouseHistory.timeline()`), so the game can replay how the house was built. `ClientMode` takes a copy of that list, plus the house the job started from, at the moment you hand in. The `Timelapse` view (`scripts/timelapse/timelapse.gd`) builds a separate copy of the house far from the lot, applies the edits one after another while a camera circles it, and has a slider so you can drag back and forth through the build (going back uses each edit's undo). Space plays or pauses, the arrow keys step, the speed button cycles 1x/2x/4x, and Esc returns to the editor. The film lasts 8 to 40 seconds however long the build took. Because the history is kept in memory only, a job reopened after quitting the game replays just the edits made since it was reopened.

### [Extra] Furniture sets
Matching furniture now earns a style bonus. There are five sets: Mid-century, Nordic, Loft, Cabin and Deco. Each has seven pieces (sofa, armchair, coffee table, a storage piece, bed, floor lamp and dining chair), so 35 new models made in Blender in `assets/blender/set_styles.py` in the same look as the rest. When two or more pieces of one set stand in the same room, the bottom bar shows something like "Mid-century set 3/7", and the client counts it as style points (one per extra piece, plus a bonus for the full set, at most 8). Those points go toward the bonus stars and the client mentions it when you hand in the house. The sets and the points are tunables in `scripts/client/furniture_sets.gd`. The new items also got search tags (`set`, `mid-century`, `nordic`, `loft`, `cabin`, `deco`).

### [Extra] Stairs of every kind, stairwell railings and click-to-buy plots: 2026-12-17

- **What I did:** Plots are now bought by clicking them. A buyable plot glows, a click opens a small prompt "Buy this plot for $X?" with Buy and Not now, and the old toggle button is gone. The lot starts with a 3x3 block of plots. There are now ten kinds of stairs in their own "Stairs" tab: straight, compact, loft ladder, wide glass, L-shaped, U-shaped, spiral, curved marble, floating and marble. Every stair model is stretched to the real height of its story, so taller or lower walls still meet the floor above. The hole in the upper floor gets a railing on every side except the side people step off on, and that open side turns with the stairs.
- **Why:** The one straight staircase was the only way up, its hole had no railing so people could fall in, and it ignored wall height.
- **How it works:** `Stairs` (scripts/house/stairs.gd) lists the openings: the hole cells and the exit direction of each stair on the story below. `StairRails` builds the railing for those openings with a few MultiMeshes, and `HouseView` rebuilds it only when the hole or the story height changes. `ObjectView` stretches stairs vertically. Each stair item has a `stairs_exit` direction in its .tres file. The models come from assets/blender/set_stairs.py.
- **How to test:** Build a big room, add a second floor room over it, and put each stair from the Stairs tab in the lower room. Switch to Floor 2: the floor is open over the stairs and a white railing surrounds the hole except the exit side. Rotate the stairs with R and the open side follows. Change the wall height and the stairs still reach the floor above. Click a glowing plot and answer the prompt.
- **Also:** Q now turns things to the left and E to the right (they were swapped), and a cheap wall-mounted Wall sink ($45, free from the start) sits in the Bathroom tab.
- **Also:** Every checklist line on a client sheet has a ? button that shows what to build (for a room type, the items it needs). Every item has hidden search tags (data/item_tags.tres, written by tools/make_tags.gd, for example a cactus is found by "plant"); name matches show first, tag matches after, in both the build search and the shop.
- **Also:** Plots that are not yours and not next to your land get trees as sparse as the ones outside the lot (scripts/lot/plot_trees.gd). Half walls are 0.8 m instead of 1.0 m. Tiles for items you do not own, greyed or not, can be clicked and ask "Buy?" with a green check and a red cross right on the tile.
- **Also:** Land is now a mode: the main menu has a Land button, and only while it is on do buyable plots glow yellow and clicks open the buy prompt. A "Done" button or Esc ends it.
- **Watch out for:** Stairs are not yet required for a client to count a second floor reachable. The stairwell railing is plain white for every stair type.

### [Extra] Land, experience, fifty clients and a random client: 2026-12-17

- **Land:** the lot still has 20 by 20 tiles, but you only own a 2 by 2 block in the middle at first (`Plots`). Everything else is dimmed, and the edge of your land has a gold line. The "Buy land" button (top, left of the view bar, `LandBuyer`) makes the plots next to yours glow, and a click buys one. The first costs $500 and each one after costs $40 more (`ProgressionRules.plot_price`). Building outside owned land is refused: the pointer sees nothing there, and `HouseHistory.commit` turns down any edit that reaches it (`HouseEdit.leaves`). The land is saved with the account, and the account reset gives it back.
- **Experience:** a finished job gives experience, budget / 50 times stars / 5, and a repeat without a better rating gives a fifth of that. Levels need 40 times (level − 1) squared in total, up to level 30. Everything is in `ProgressionRules`. The result screen shows "+54 XP" and announces a new level. A "Lv" chip sits beside the money in the side panel.
- **Shop by level:** an item opens at a level that grows with its price (`level_for_cost`). The shop shows too-high items with a "Level N" button. The build panel hides anything for sale that you cannot yet afford, by money or by level.
- **Fifty clients:** the first five are by hand. Clients 6 to 50 are made by `tools/make_clients.gd` from `ClientFactory`: each asks for more rooms and pays more than the one before, with a budget that swings up or down, and gives one item, always dearer than the last. A client's item is yours the first time they are happy, and is locked until then, in free build too. It is never sold in the shop. The scene lists the first five, and every other file in `data/clients/` joins them (`ClientMode._load_clients`).
- **Client work:** the menu page is now called "Client work", scrolls, and shows how many plots each client roughly needs. The "Random client" card beside it rolls a made-up client who only asks for rooms you can build with your items and land. They give no item and are not kept, but they pay and give experience.
- **Complaints:** while building, the job sheet no longer says it is dark or rooms are too small. The client says it after you hand in the house, under the stars: "What I didn't like:", then what they liked (`ClientMode.submit`).
- **How to test it:** open Client work and take Nia. Press "Buy land" and click a glowing plot. Hand in the house, and see the XP. Open the shop and see the level buttons. Press "Find a client" for a random one. Tests: `land` (new), `client`, `quality` and `settings` were updated.
- **Watch out for:** old saves keep working, but houses built outside the 2 by 2 block are still there. Only new building is limited. The example house ignores the land limit.

### [Extra] Turning rooms, small rooms, porch and garage, reset buttons: 2026-12-17

- **Turning rooms:** select a room and press Q or E to turn it a quarter turn about its middle, with its walls, doors, windows and furniture (`RoomTransform` works out where everything lands; `RoomPlanner.move` now takes one). It does not turn if it would hit something or has a room above it.
- **Room sizes** (`HouseQuality`): a room of 36 small squares (40 cm each) or fewer is small, anything bigger is normal (`small_cells`). The biggest normal room may be at most 3 times the smallest. A small room with no type is labelled "Small room", and one is allowed for every 3 normal rooms; more costs a star. Rooms with a type, like a bathroom, are judged on their own minimum size.
- **Room types:** porch (a seat plus a lamp or plant) and garage (a car or motorbike) in `data/room_rules.tres`.
- **Clients:** Vale and Rosa now ask for a two-storey home (a new wish kind, `STOREYS`).
- **Items:** the hedge line is gone. Concrete floor now has slabs with joints and cracks, gravel now looks like pebbles.
- **Settings:** each card has a Reset button, each graphics page has "Reset this page", and Sound and Keys have their own reset.
- **Frame rate and looks:** an "Unlimited frame rate" switch next to Target frame rate (no limit, V-Sync off). Motion blur now spans a gentle range, 100% is only a twentieth of the old strength (`MOTION_SCALE` in `GraphicsApplier`). The code `horror` in Misc sets a dark, grainy, low-contrast look (`CheatCodes.LOOKS`); Reset graphics undoes it.
- **Hedges and camera:** the hedge model is now square-ended and slightly longer than its place, so hedges set end to end grow into one long hedge. Misc has a Camera card with a Stiffness slider (`CameraRig.stiffness` scales all the smoothings; default 1.5, a little snappier than before but still glides). It is kept in settings.cfg.
- **How to test it:** select a room and press Q. Build four big rooms and one small one. Open Settings, change a slider, press the card's Reset.
- **Watch out for:** 36 squares is 5.8 m², so a 6 by 6 room is still small.

### [Extra] Selection, wall items, rotation wheel and roof height fixes: 2026-12-17

- **What I did:** fixed the rough edges Joseph found after the roof work.
- **Rotation wheel:** R now shows the wheel for every floor object. Things with a square footprint turn in 90 degree steps only, so they still fit the grid; everything else turns every 15 degrees, or freely with Shift. The ring is now drawn at the right height upstairs.
- **Doors and windows on walls:** when you grab one it keeps the spot you grabbed instead of jumping to its middle, and a small move along or up the wall now counts (before, it was ignored if the mouse had barely moved on the ground).
- **Selecting:** Shift+click, or Ctrl+click, adds things to the selection. Shift+click on a floor adds a room, and several rooms can be moved or deleted together (`RoomPlanner` now takes a list of rooms).
- **Roof height:** a slider from 50% to 200% in the Roof tab, saved with the house as the fourth roof value (older saves count as 100%).
- **Small windows:** 2x3, 2x4, 3x4 and 1x3 cell windows (`set_build.py`).
- **How to test it:** press R on a chair, a sofa and a lamp. Drag a window by its corner a little way along the wall. Shift+click two rooms and drag. Move the roof height slider and undo.
- **Watch out for:** I could not reproduce the report that snap to grid is not working. In tests objects land on the grid.

### [Extra] Real roofs, wall height, windows at any height and stone fences: 2026-12-17

- **What I did:** rebuilt the roofs from scratch (gable, hip, Dutch gable, gambrel, pyramid, saltbox, shed, flat) with the real slope of each type, so a roof is no longer a block that stops growing. Walls can be taller or shorter per floor, windows can sit at any height on a wall, and there are new full-height windows, glass walls, French doors, stone fences, wall styles and terrace steps.
- **Roofs** (`RoofProfile`, `HouseRoof`): `RoofProfile` works out the height of the roof at every grid corner from a table of slopes (`PITCH`). `HouseRoof` builds the sheets, a white board along every low edge, and a rim around a flat roof. There is a new Green roof covering. Chimneys still sit on top because they ask the roof for its height.
- **Wall height** (`HouseData.wall_heights`): one number per floor, 0 means the standard 2.8 m. A slider per floor is under the wall pieces in the Walls tab. Changing it is one undo step, is saved with the house, and lifts everything on the floors above.
- **Windows at any height** (`Placer`): while placing or moving, the middle of the window follows the mouse height in 10 cm steps (snapping off or Alt for free). The `]` and `[` keys raise and lower a selected window or picture by 10 cm. Doors and arches stay on the floor.
- **New models** (`assets/blender/set_build.py`): picture, slim, clerestory and porthole windows, floor-to-ceiling window, two glass walls, French doors and terrace steps. `make_new.py` builds only these in two minutes, so the big `make_models.py` rebuild is not needed.
- **Stone fences** (`WallItemDef.Shape.STONE`): low and tall dry-stone walls with a capping slab and thicker, taller pillars wherever walls end, turn or meet. Also a glass balustrade and five wall styles (wood slats, stone cladding, poured concrete, black brick, cedar boards).
- **How to test it:** Roof tab: try each shape from Outside view. Walls tab: drag a floor slider and undo. Place a window and move the mouse up and down the wall, then press `]`. Outdoor: draw a tall stone fence in a square.
- **How to change it by hand:** slopes in `RoofProfile.PITCH`, fascia and rim sizes in the `HouseRoof` exports, stone sizes in `data/house_look.tres`.
- **Watch out for:** the interior stairs and terrace steps are a fixed 2.9 m high, so very tall or short floors will not match them. Roof shapes on L-shaped or very irregular plans use the same rules and can look odd.

### [Extra] Fairer ratings, bigger pay and the shop: 2026-12-17

- **What the client notices** (`HouseQuality`): every room needs a minimum size for its type (`min_area` on each room rule), the rooms must be within 2.5 times each other's area, half of every floor must be free of furniture, and each room needs a window or a lamp. Each kind of problem costs one star, and a house with any problem cannot get five. The client says what they saw in the review and the job sheet lists it while you build.
- **What helps:** windows, fine wood floors, walls and furniture, and working appliances and electronics add points, ten points make a bonus star (at most two). Gold items give a chance of one more star when you hand in, more gold means better odds.
- **Pay:** one star pays 2% of the budget, five stars pay 24% (`star_pay` in `ClientRating`). A better rating later pays the difference.
- **Shop:** only basics start unlocked (`data/shop_rules.tres`: free categories, items under $120 and a short list of essentials). Everything else costs three times its price and is bought in the new Shop screen in the main menu, or with a second click on its tile.
- **How to test it:** hand in a house with no windows or lamps and read the review. Open Menu then Shop and buy something.
- **Watch out for:** the lists of wood, functional and gold items are plain id lists in `HouseQuality`; add new items there.

### [Extra] UI revamp: 2026-12-17

Asked for off the ticket list. The aim: one consistent look, less clutter, the most-used controls close at hand.

- **Design system.** `data/ui_theme.tres` holds the colours (cream surfaces, navy text, one blue accent, green for money), the type scale (12 to 24) and the shapes of every control. Variations: `Chip`, `Segment`, `Primary`, `Heading`, `Title`, `Body`, `Caption`, `MoneyChip`, `Bar`. Screens pick a look by name instead of styling themselves.
- **Side panel.** Three groups (Build, Furnish, Outside) show only their own labelled category chips instead of 21 small icons. The money sits beside the title, search is under it, display switches are chips at the bottom.
- **Top bar.** New `ViewBar`: undo and redo, inside or outside, floor, and time of day. Tab still switches inside and outside.
- **Other.** Hints sit bottom-left and hide when empty, the turn slider is light and slim, menu and client sheet use the same look, room names are smaller and show at most three types.
- **How to change it by hand:** colours and sizes are the tokens at the top of the theme; the .tres was written from them, so edit values there.

### [Extra] Money, roofs, room types and 31 new items: 2026-12-17

Asked for off the ticket list, so it is not on the board.

- **Money.** Finishing a client job now closes it: the house is kept, the free house comes back and you are paid 8% of the budget for each star. Beating an old rating pays the difference, repeating one pays 15%. Cash starts at $1,000 and lives in `progress.cfg` next to the stars (`ClientProgress`, `ClientMode.payout`).
- **Shop.** Every tile shows its price. 18 premium items (`premium = N` in the item file) show "Buy $N" until bought with a second click. Prices are made by `make_models.py` from `set_extra.py`.
- **Room types.** `RoomRule.needs` lists alternatives per need, so a kitchen needs a stove, a fridge and a sink. One room can be several types and the label shows all of them. B toggles names: off means a name only appears briefly when first made, then fades.
- **Roofs.** The Roof tab sets shape (hip, gable, flat, shed), covering (8) and chimney (5). It is part of the house, saved and undoable (`HouseData.roof`).
- **Outdoors.** New patterns 17-22 in `style.gdshaderinc` (asphalt, pavers, flagstone, slab, pebbles, cobbles) with new floor styles. The driveway is concrete slabs, the patio grey pavers. The garage room is gone; the garage door stays. 650 far trees fill the land to the grass edge.
- **Other.** Glass door, rename box reworked (Enter/click away keeps, Esc cancels), Ctrl+F focuses search.
- **How to test it:** finish Nia's job, see "You earned $...", open Kitchen and click a "Buy" tile twice. Open the Roof tab, switch to Exterior and click shapes.
- **Watch out for:** spec.md not updated yet; nothing committed.

### [Extra] Later tickets built ahead: 2026-12-17

At Joseph's request the work went off the ticket list, so tickets 402-404, 501-502, 701-703 and 801-806 were built in one go. How to try each: **Alternative rooms** tab (drag a driveway, patio, porch or garage; fences and hedges are in Outdoor, the garage door in Doors and windows). **Floor 2** button or Page Up. **Menu** button or Esc twice for the main menu, with Clients, My houses and Settings. In a client job the left sheet shows the brief, the budget bar and the checklist, and Hand it in turns on when everything required is met. Objects with a square footprint never get the R rotation ring; they turn in quarter turns with Q and E. The Colours tab dyes the main material of any object (swatches, a picker for any colour, an eyedropper on I, and Original colour to undo; it saves with the house). Stars: 3 for a valid job, +1 when every wish is met, +1 when at least 15% of the budget is left, and the checklist now shows that last line. New cheap items: mini fridge, microwave, coffee maker, desk fan, trash bin, stool and bean bag. Doors, windows and arches can be placed in walls the view has cut low, and the Half walls inside switch (V) keeps inner walls full height while outer camera-facing walls stay cut. Wall caps can be switched to dark trim with the panel switch (ticket 401; it is part of the house and saves with it). Saved houses can be renamed and deleted from My houses. Known gaps: the stairs are one straight shape, and exterior wall styles still use the normal paint tool.

### [Extra] Visual and feel pass: 2026-12-16

Asked for off the ticket list, so it is not on the board and is kept apart from the ticket work.

- **Textures.** `assets/blender/make_textures.py` makes tileable wood, fabric, leather, stone, metal and other surfaces. `data/surface_looks.tres` says which material name wears which, and `Surfaces.dress` puts them on each model as it appears.
- **Models.** 232 items. The catalog is split into `set_home.py`, `set_decor.py` and `set_outdoor.py`, with the shared shape helpers in `kit.py`.
- **Time of day.** `DayCycle` eases between `data/time_day.tres`, `time_golden.tres` and `time_night.tres` (T, or the three panel buttons). Lamps shine harder in the evening.
- **Atmosphere.** A miniature lens blur and vignette (L), butterflies and birds by day, fireflies at night, and music, birdsong and crickets made in code (M mutes).
- **Feel.** New things spring into place with sparkles, deleted things shrink away, and many things arriving at once ripple in.
- **Interface.** Picture tabs, a category title with a count, H hides the panels, P saves a photo to Pictures/House Builder.
- **Roof.** Exterior view now puts a tiled hip roof over any floor plan (`house_roof.gd`). The spec leaves flat or pitched open; pitched was picked and can be changed.
- **Patterns.** 23 more floor and wall finishes: chevron, parquet, hex, checks, terrazzo, stripes, dots, florals, diamonds, subway tile and more.
- **Saving.** Ctrl+S or Save keeps the house as JSON with a picture in the user data folder; My houses lists them and opens one as an undoable edit (`house_file.gd`, `saves_panel.gd`). This covers part of spec 4.9 ahead of ticket 701.
- **Outdoor areas (ticket 402).** Driveway, patio, porch and garage drag out from Alternative rooms (`room_item_def.gd`). The first three are "open" tiles: no roof, no shared walls taken, outside for siding and view cuts.
- **Fences and hedges (ticket 403).** Line pieces drawn with the wall tool; gates and the garage door cut into them like doors.
- **Client mode (801 to 806), menus and settings (702, 703).** `scripts/client/` holds the briefs, room rules, costs and rating (data in `data/clients/`, `data/room_rules.tres`); `main_menu.gd` and `settings_panel.gd` are the menu, pause menu and settings.
- **Second floor (tickets 501, 502).** Page Up and Page Down (or the Floor buttons) change story. Upstairs rooms need house underneath, stairs cut the floor above (`stairs.gd`), and roofs and saves cover both stories.
- **Chimneys and totals.** Every fireplace gets a smoking chimney in exterior view, and the corner totals count the things placed and their cost.
- **Moving things.** Water ripples, flames sway and firelight flickers.
- **Older models.** Doors, wardrobe, tables, desk, fridge, arch, mirror, plates and picture frames were rebuilt in more detail.
- **Example house.** On an empty lot the Rooms tab offers a furnished house (`data/example_house.tres`), added as one edit so one undo removes it.

### [301-315] Side panel, furniture and editing: 2026-12-16
- **What I did:** Added a panel on the right with tabs and search, 67 furniture, fixture, door, window and plant models made in Blender, floor and wall finishes, and the tools to place, turn, move, copy, delete and paint them.
- **Why I did it this way:** Everything placed is plain data with undo, so saving (ticket 701) and second floors can build on it. All models and patterns are made by code here, so nothing was downloaded. This covers parts of the E6 model tickets early.
- **How it works:** The panel picks a tool, the tool shows a green or red preview, and a click writes one undoable change that the 3D view then draws.
- **Files added or changed:** `scripts/items/` (placing rules and the object view), `scripts/tools/`, `scripts/ui/side_panel.gd`, `item_tile.gd`, `shortcuts_panel.gd`, `assets/blender/`, `assets/models/`, `assets/thumbnails/`, `data/items/`, `scripts/house/house_view.gd`. The old bottom build buttons are gone.
- **How to test it:** Reload the project, press F5, make a room, then try each tab. F1 lists every key. Ticket notes in `docs/tickets/E3-panel-placement.md` give one check per ticket.
- **How to change it by hand:** Sizes and prices are in the Blender script; drop, hover and light values are in the Inspector on Objects and SidePanel.
- **Watch out for:** Only two lamps cast shadows, to keep the frame rate. Openings are worked out from door and window objects, not stored on the wall. Paint colors are presets. Sounds and real mouse use still need your ears and hands.

### [202-208] Realism pass: 2026-12-16
- **What I did:** Real-looking surfaces (grained oiled wood, textured plaster, lapped siding, clearer glass, patchy grass), warmer sunlight with softer shadows and reflections, trees and bushes made of thousands of leaves that sway, grass tufts, flowers and paving stones around the lot.
- **Why I did it this way:** All textures are made by code inside the project, so nothing was downloaded. This covers part of tickets 601 and 610 early.
- **Files added or changed:** `assets/shaders/`, `scripts/lot/scenery.gd`, `foliage.gd`, `data/environment.tres`, `project.godot`, `scenes/main.tscn`. The old flat background is gone.
- **How to test it:** Reload the project, press F5, zoom in and out. On this PC it ran at about 70 to 90 frames per second at full screen size.

### [202-208] Second polish pass: 2026-12-16
- **What I did:** The lot is now a lawn with trees and bushes around it, and the camera starts closer. Outside walls have sage siding and rooms have white baseboards. The panel has icons and number keys 1 to 8. The top-right shows floor area, rooms and wall length. Building makes a sound and kicks up a little dust.
- **Why I did it this way:** You asked for it to feel much better. Sounds and icons are made inside the project, so nothing was downloaded.
- **Files added or changed:** `scripts/lot/scenery.gd`, `scripts/house/build_feedback.gd`, `scripts/ui/stats_bar.gd`, `scenes/ui/stats_bar.tscn`, `assets/icons/`, `assets/shaders/lot_grid.gdshader`, `scripts/house/house_view.gd`, `scripts/ui/build_bar.gd`.
- **How to test it:** Reload the project, press F5 with sound on. Press 1 and click. Press 8 to erase. Zoom out to see the garden.

### [202-208] Feedback pass: 2026-12-16
- **What I did:** Custom rooms and walls now work on the small 0.4 m squares. Interior view cuts walls off at 1 m instead of squashing or hiding them, and the Half walls switch is gone: just Interior and Exterior (Tab). The eraser turns the wall red before you click. Holding Ctrl+Z keeps undoing. The test sofa and table are removed. New wood floor, softer lighting, rounded panel with Undo and Redo buttons, and a help line in the top-left corner.
- **Why I did it this way:** The house now remembers floor and walls square by small square, which lets rooms be any shape and size. Straight walls are drawn as one piece so this stays fast.
- **Files added or changed:** `scripts/data/`, `scripts/house/house_view.gd`, `house_ghost.gd`, `wall_view_rules.gd`, `scripts/tools/`, `scripts/ui/`, `assets/shaders/wood_floor.gdshader`, `data/ui_theme.tres`, `data/environment.tres`, `scenes/main.tscn`. `wall_piece.gd` is gone.
- **How to test it:** Reload the project and press F5. Drag a Custom room. Press Tab. Pick Erase walls, point at a wall and click. Hold Ctrl+Z.

### [208] Move and delete rooms: 2026-12-16
- **What I did:** With no build button pressed, click a room's floor to select it (blue), drag to move it, or press Delete.
- **Why I did it this way:** Moving is a delete plus a place in one step, so walls close up at the old spot, merge at the new one, and one Ctrl+Z reverses it.
- **How it works:** `RoomPlanner.move` and `.remove` work out the walls. Walls drawn inside a room move with it.
- **Files added or changed:** `scripts/tools/select_tool.gd`, `build_controller.gd`, `build_tool.gd`, `scripts/house/room_planner.gd`, `house_edit.gd`.
- **How to test it:** F5, place two rooms side by side, press the pressed button again (or Esc), drag one away, then drag it back. Select one and press Delete.
- **How to change it by hand:** The preview colors are in `data/house_look.tres`.
- **Watch out for:** A wall kept with Ctrl stays when one of its rooms leaves. Furniture will move with rooms once furniture exists (E3).

### [207] Placeable walls: 2026-12-16
- **What I did:** Added four wall pieces (full, half, glass, arch) you draw by dragging along tile edges, an "Erase walls" button (or Shift), and Ctrl+Z / Ctrl+Y.
- **Why I did it this way:** Drawn walls are stored exactly like room walls, so later doors, windows and painting work on them too.
- **How it works:** The tool finds the edge nearest the mouse. `HouseData.get_spaces` can tell which floor areas are now separate.
- **Files added or changed:** `scripts/tools/wall_tool.gd`, `scripts/data/wall_item_def.gd`, four files in `data/items/`, `house_wall.gd`, `house_view.gd`, `house_data.gd`, `wall_edge.gd`, `build_controller.gd`, `build_bar.gd`.
- **How to test it:** F5, make a big room, pick Glass partition and drag across its middle. Try Erase walls, then Ctrl+Z.
- **How to change it by hand:** Each piece's color, height and price are in its `.tres` file. Arch shape is in `data/house_look.tres`.
- **Watch out for:** Walls drawn on empty ground have no floor. The arch curve is made of thin slices until the E6 models. A run is straight; draw corners as two drags.

### [206] Half-height walls toggle: 2026-12-16
- **What I did:** Added a "Half walls" switch, also on H. Front walls show about 1 m high instead of disappearing. Back walls stay full.
- **Why I did it this way:** It is one more choice inside the same view rules.
- **How it works:** Walls shrink and grow smoothly to the chosen height.
- **Files added or changed:** `scripts/house/house_view.gd`, `scripts/ui/build_bar.gd`.
- **How to test it:** F5, build rooms, press H, turn the view.
- **How to change it by hand:** `low_wall_height` in `data/house_look.tres`.
- **Watch out for:** It does nothing in exterior view.

### [205] Interior / exterior view switch: 2026-12-16
- **What I did:** Added an "Exterior" switch on the right, also on Tab. In interior view the walls facing you fade away, and they update as you turn the camera.
- **Why I did it this way:** A wall kept between two rooms (Ctrl) is drawn low and not hidden, so you can still tell it is there. At straight-on angles I still hide two walls per room, as the ticket asks.
- **How it works:** `WallViewRules` looks at which side of each wall has a room and which way the camera faces.
- **Files added or changed:** `scripts/house/wall_view_rules.gd`, `wall_piece.gd`, `house_view.gd`, `scripts/ui/build_bar.gd`, `scripts/data/house_look.gd`, `scenes/ui/rotation_slider.tscn` (no keyboard focus, so Tab works).
- **How to test it:** F5, build a room, turn the view, press Tab.
- **How to change it by hand:** `fade_seconds` and `low_wall_height` in `data/house_look.tres`.
- **Watch out for:** The preview always shows full walls.

### [204] Custom room size drag: 2026-12-16
- **What I did:** Added a "Custom room" button. Press on a tile, drag, and release to fill the rectangle. A label shows the size while you drag.
- **Why I did it this way:** It reuses the normal room rules, so merging and Ctrl work the same.
- **How it works:** The tool remembers where you pressed and previews the rectangle up to the mouse.
- **Files added or changed:** `scripts/tools/custom_room_tool.gd`, `scripts/ui/build_bar.gd`.
- **How to test it:** F5, press Custom room and drag. Press Esc or right click mid-drag to cancel.
- **How to change it by hand:** The label text is in `custom_room_tool.gd`.
- **Watch out for:** A rectangle that overlaps a room or leaves the lot is refused whole.

### [203] Auto wall merge and Ctrl to keep wall: 2026-12-16
- **What I did:** Rooms placed side by side now open into one space. Holding Ctrl while placing keeps the wall between them.
- **Why I did it this way:** Each wall belongs to one tile edge, so merging just removes the touching edges, and a partly touching side only opens where it touches.
- **How it works:** `RoomPlanner.place` decides edge by edge, and the preview shows the result before you click.
- **Files added or changed:** `scripts/house/room_planner.gd`, `scripts/tools/room_tool.gd`, `scripts/data/wall_edge.gd`.
- **How to test it:** F5. Place two rooms touching. Then hold Ctrl and place another: its wall stays.
- **How to change it by hand:** The merge rule is in `room_planner.gd`.
- **Watch out for:** The floor grid lines are hidden under room floors.

### [202] Place small and big rooms: 2026-12-16
- **What I did:** Added temporary "Small room" and "Big room" buttons on the right. A green or red preview follows the mouse, and a click builds the floor and walls, with white caps on the walls. The demo from 201 is gone.
- **Why I did it this way:** Every building action now makes one "edit" that can be reversed, so undo later works for all of them the same way.
- **How it works:** A tool watches the mouse and describes the change; the house data applies it; the view redraws it.
- **Files added or changed:** `scripts/tools/` (controller, tools, preview shape), `scripts/house/room_planner.gd`, `house_history.gd`, `house_ghost.gd`, `wall_piece.gd`, `scripts/data/house_edit.gd`, `scripts/ui/build_bar.gd`, `scenes/ui/build_bar.tscn`.
- **How to test it:** F5. Press Small room or Big room and click the lot. Try to overlap a room or go off the edge: the preview turns red and nothing happens.
- **How to change it by hand:** Colors in `data/house_look.tres`; room sizes on the BuildBar node.
- **Watch out for:** The buttons are replaced by the side panel in 301.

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
- **How to change it by hand:** `key_pan_speed`, `pan_margin` and `pan_smoothing` (was `focus_smoothing`) on the CameraRig node.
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
- Using things while walking: only the record player and speaker, pool table, mailbox, lamps and fireplaces
  (`KINDS` in `scripts/walkthrough/interactions.gd`). Walking never changes the house.
- Audio: `assets/audio/sfx/` holds sound effects (Effects bus), `assets/audio/music/` holds music
  (Music bus). `assets/audio/make_audio.py` (needs numpy) makes them from the examples in
  `docs/references/audio/`; `tools/decode_mp3.gd` turns those MP3s into WAV first. `Sfx`
  (`scripts/walkthrough/sfx.gd`) lists each effect's takes and level and varies pitch and volume.
  `scripts/audio/soundscape.gd` plays the songs listed in its `SONGS` (one at a time, never over each other), birds or night sounds and the room tone;
  `scripts/audio/ui_sounds.gd` plays button, refusal, set-down and reward sounds through the
  `ui_sounds` group; `scripts/walkthrough/footsteps.gd` plays the steps.
- The mailbox always has a letter. In a client's house it is mostly their post; at home it is
  thank-you notes from finished clients. Letters are data in `data/mail_book.tres`.
- The gazebo is solid only at its rails and posts, so you can walk in through its open side.
- Fresh post sometimes holds money or a parcel, and beating the computer at pool pays a prize; both
  have a wait between payouts, kept in the progress file.
- Shop items open from level 2 (`data` numbers in `progression_rules.gd`). Locked things are left
  out of the build menu and show as a padlock in the shop. A client's promised item is revealed
  right after hand-in (`scripts/ui/unlock_reveal.gd`).
- Secret codes (Settings, Misc): TINYPLAYER halves your size for the next walk and PICKYCLIENT makes the
  next random client very demanding with double pay. The pixelated, few-colour retro look is a switch
  in Settings, Effects (`scripts/effects/retro_filter.gd`, option `retro` in `graphics_options.gd`).
- Graphics presets of your own are saved by name in the settings file (Settings, Graphics, My
  presets). Reset all graphics lives there now.
- Placement previews draw models solid with a colour wash. Doors and windows also show through the
  wall, since it is not cut until they are down.
- Pointing at tiles is silent. Setting an object down thuds. The mailbox and pool table make no
  sound. Movement is plain: no springing, squashing or sparks (Joseph wants it realistic).
- The retro look leaves all text sharp: `scripts/effects/retro_text.gd` draws the 3D labels again on top.
- Walking: Space jumps and holding Ctrl or C crouches. The heights and speeds are exports on the
  Walkthrough node (Body group). Jumping gets you onto seats, beds and counters, not over walls.
  Plants can be walked through. X rides a skateboard.
- Menus: Land is a button on the top bar. My houses is a panel down the left in free build. It
  starts hidden behind a tab on the left edge (the tab, the Houses button and Hide all toggle it;
  `scripts/ui/saves_panel.gd`). The main menu has Career. The street is part of the same
  world as your plots, so you walk out to it from your house.

### T1a: checking the last big update (rendering, physics, controls)
- **What:** nine items checked in the running game; five small problems fixed. Full table in `docs/tickets/T1a-audit-rendering-physics-controls.md`.
- **Wheel over the bottom bars:** `hint_bar.tscn` and `stats_bar.tscn` now use mouse filter Pass instead of Ignore, so they count as interface.
- **Plants:** `WalkWorld._soft()` decides what you walk through. Add an id to `SOFT` to make something else walk-through.
- **Windows narrower than their cells:** `HouseView._hole_parts()` fills the wall beside them. `FRAME_TUCK` sets how far the fill reaches behind the frame.
- **Grass under floors:** `World` keeps grass short under and beside any ground floor, and replants when a floor is laid out past your land.
- **How to test:** place a picture window and look from inside; walk through a planter; show the example house and look for grass indoors.

## T1b: menus and build tools

- **Popups:** `UiFade.pop()` fades a popup in while it moves up. Panels in the `popup` group get this from `UiFade.open()` by themselves. `UiFade.rise()` is the movement alone, for the contents of a full-screen popup. It uses `offset_transform_position`, which containers do not override.
- **Slow panels:** the shop builds its tiles first and arrives two frames later, or the long frame swallows the fade.
- **Delete dialog:** a borderless `ConfirmationDialog` in `PresetsPage`, styled by `AcceptDialog/styles/panel` in `ui_theme.tres`.
- **How to test:** Settings, My presets, Delete; open the menu, shop and buy-plot prompt and watch them come up.

## T2: lighting stability

- **Street lamps cast shadows** (`road.gd`), so their light stops at house walls.
- **Bounced light** was steady in measurements. The limits that keep it so are `BOUNCE_FEEDBACK` and switching SDFGI off on a walk, both in `graphics_applier.gd`.
- **How to test:** at night, walk into a closed room beside the road. It should not be tinted orange.

## T3: save system

- **`SaveGame`** (`scripts/client/save_game.gd`, a node in `main.tscn`) writes `user://save.json`: the My Home house, the job in hand, view, floor, time of day and a walk. The last good file is kept as `save.json.bak`.
- **Still written as they change:** money, XP, stars, purchases and land (`progress.cfg`), job houses, and "My houses".
- **A new version of the format:** raise `VERSION` and add the step to `_migrate()`.
- **Vehicles and characters:** the file has empty `vehicles` and `people` lists for T5 and T6 to fill.
- **Test scripts:** the game now restores the last save on start, so delete `save.json*` in the throwaway folder first.
- **How to test:** quit in the middle of a walk, start again and press "Continue your walk".

## T4: sprawling town

- **`TownPlan`** (`scripts/world/town_plan.gd`): data only. Streets as `Curve3D`, building lots, and which ground is taken. Seeded by `WorldLayout.town_seed`.
- **`Road`** draws every street from the plan. **`Town`** draws the buildings and town trees. **`BuildingKit`** models shops, blocks, the hall and the filling station; houses are `StreetHome`.
- **To change the layout:** edit the street points in `TownPlan._init`. A street ending on another must share that exact point.
- **Walking:** outdoor solids are looked up by 8 m square (`WalkWorld._near`).
- **For T5:** `Town.add_solids` has every building footprint, which is what vehicle collision needs.
- **How to test:** take a walk, cross your street and go straight on; downtown is ahead.

## T5 (first step): the bicycle
- `scripts/vehicles/bicycle.gd` moves it by hand on the walk's collision (two circles, at the axles), with its own speed, turn, lean and road or grass handling from `TownPlan.paved`.
- `walkthrough.gd` owns mounting, both cameras, back to road, and moves it out if the house was changed around it. The save file's `vehicles` list holds where it stands.
- `assets/blender/make_vehicles.py` makes the model; moving parts are separate nodes with their origins on the axles.
- The rider: `assets/blender/make_rider.py` builds the skeleton, skinned meshes and texture atlas; `scripts/vehicles/rider.gd` poses it each frame with two-bone inverse kinematics to grips (children of the fork) and pedals. From the saddle the body and head only cast shadows. T6 can reuse the skeleton (built standing, arms out).

- 2026-12-19, T6: one master body (`assets/characters/base_body.blend`, never edited by later steps); people are built from it by `make_person.py`; the model has one shape, and `PersonShape` can resize a copy of its meshes later.
- 2026-12-19, T6: Joseph's plain white model is the character. `make_white_person.py` exports it from `assets/characters/eliber.blend`. `scripts/people/person.gd` holds the skeleton, the made-in-code idle and walk clips and the finger grip; `rider.gd` poses it on the bicycle; `townsperson.gd` walks one along your street. The painted person and the old rider are gone, so the lines about them above are history.
- 2026-12-20, T7: the town has residents. `townsfolk.gd` runs a clock (only while you are out, 1 hour = 2 minutes; it picks Day, Sunset or Night), gives everyone a routine from `data/schedules/`, and lends up to 24 bodies to whoever is near. `walk_map.gd` builds the navigation mesh from the streets. How busy the town is: Settings > Misc > Townspeople.
- 2026-12-20, T7: everyone has a name. `data/cast.tres` lists the 148 people (120 residents, then passers-by), one `CharacterProfile` each; clothes, hair, skin and size go on that record later.
- 2026-12-20, T8a: `StarterHome` lays the 4 x 4 m starter home on a first game, or with the console command `starterhome` (the old house is kept in My houses). New item: sleeping bag.
- 2026-12-20, T8b: clients are called on at their houses (`Visits`); the fee is agreed at the door (`ClientTalk`). A job moves the town so the client's lot sits under the build grid (`World.site`). The Client work page is gone; build films are on the Career page. Minimap: `Minimap`.
- 2026-12-20: no passers-by. Everyone is a resident with a `DailySchedule` (added `night`); strollers roam the town. `data/cast.tres` now lists 300.
- 2026-12-20: how many are out follows `data/crowd.tres` (80% at 7-9 and 17-19, 5% at night). Measured over a running clock: 80% at rush, 6% by 11 pm.
- 2026-12-20, T9: Portfolio (3 works, `data/portfolio.tres`, formula in the T9 ticket) changes offers at the door; Replays page with favourite and delete. The score replaces the old jobs-done and rich bonuses.
- 2026-12-20, T10: four walk-in shops across the road (`scripts/world/shops.gd`) and a garage post at home. Vehicle prices, paint and tuning in `data/garage.tres`. The Shop left the main menu; the skateboard is now bought. Cars and motorbikes still to be modelled (T5).
- 2026-12-20, T5 car 1: the hatchback drives and sells for $5,000. `Vehicle` (`scripts/vehicles/vehicle.gd`) is what the bicycle and `Car` share; parked cars are solid through `WalkWorld.cars`. The red and blue car items are gone.
- 2026-12-22, T11: the phone (`scripts/ui/phone.gd`, Tab, slides up with a tween) with Messages, Jobs, Portfolio, Bank, Map (`town_map.gd`), Garage (call to me, fee in `data/garage.tres`), Camera and Settings. `ClientProgress` keeps a bank list and messages; every money change gives a reason. `Visits.waypoint` shows on the minimap (dashed line) and as a marker in the street. T11b (start screen, theme) is still to do.
- 2026-12-22, T11b: Montserrat bundled as the theme font, one orange accent, and a start screen with the menu on the right over a slowly turning view (`MainMenu`, `CameraRig.drift`). Later: hilltop vista, New and Load Game pages added; a dark theme is not done.
- 2026-12-22, T12: economy pass (`tools/economy_sim.gd`, `tools/shop_sum.gd`, ticket T12). Hatchback stays $5,000 (the roadmap's price), tuning $3,000 to $40,000, land dearer; shop level gates unchanged. At an assumed 15 min per job, a 4-star player gets the hatchback at about 1.5 h and the full tuning at about 18 h (a lower bound). The late game needs the rest of the T5 vehicle ladder. The late game has money and nothing to buy.
- 2026-12-22, T13: town benchmark (`tools/town_bench.gd`). High and Ultra hold 60 fps while driving at rush hour with the crowd doubled (graphics card 11 to 16 ms), Epic about 30 fps. Presets now set the walking shadow distance. See `docs/tickets/T13-shadows-performance.md`.
- 2026-12-22, T14: scripted full-loop playtest passed (bike, client, deal, build, hand in, replay, dealer, phone, save and reload). Fixed bicycle tuning price; three Low bugs logged. Final checklist in `docs/tickets/T14-final-playtest.md`.
- 2026-12-22, T5 ladder step 1: the dirt bike (`DirtBike`, `assets/blender/make_dirtbike.py`). $1,500, red, 40 km/h, little lost on grass; fork, bars and front wheel turn together, rider on grips and pegs. Added `Rider.seat_at` for the hip height. New vehicles go in `Garage.VEHICLES` and the walkthrough `_vehicles` list.
- 2026-12-22, T5 ladder step 2: the motorbike (`SportBike extends DirtBike`, `assets/blender/make_sportbike.py`). $3,000, 58 km/h, poor on grass. `DirtBike` now takes its model, grips, pegs and seat from variables so another bike is a small subclass.
- 2026-12-22, T5 ladder step 3: the brown muscle coupe (`MuscleCar extends Car`, `assets/blender/make_muscle.py` on the hatchback's body tools). $12,000, 65 km/h. `Car` takes model and lamp points from variables. Not in the showroom (no room); bought from the dealer list.
