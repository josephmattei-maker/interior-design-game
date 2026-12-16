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
```

## 4. Autoloads
| Name | Script | Purpose |
|------|--------|---------|

## 5. Systems
_One subsection per system, matching spec.md section 4._

### Input actions (spec 4.10)
Defined in Project > Project Settings > Input Map. No code reacts to them yet.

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
| `camera_pan_drag` | Middle mouse |
| `pan_up` / `pan_down` / `pan_left` / `pan_right` | W S A D, arrows |
| `focus_selected` | F |
| `toggle_view` | Tab |
| `toggle_half_walls` | H |
| `toggle_grid` | G |
| `floor_up` / `floor_down` | Page Up / Page Down |
| `toggle_help` | F1 |

Note for later tickets: some keys overlap (Ctrl+scroll and scroll, Ctrl+D and D, Ctrl+S and S), so code must check them with `exact_match` turned on.

## 6. Signal map
| Signal | Emitted by | Listened to by | Meaning |
|--------|-----------|----------------|---------|

## 7. Tunable values
| Value | Where | Default | Effect |
|-------|-------|---------|--------|
| Background colors | `data/background_gradient.tres` | light blue-grey at top, darker at bottom | Color behind the lot |
| Base resolution | Project Settings > Display > Window | 1920 x 1080 | Size the screen layout is designed for |
| Window mode | same place | Maximized | How the game window opens |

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
