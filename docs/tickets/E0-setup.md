# E0 — Setup

Ticket format: Spec section · Depends on · Why · Details · Acceptance criteria · Notes (Claude fills Notes when moving to Review).

---

### [001] Project skeleton and repo setup
- Spec: 6 · Depends on: none
- Why: Clean folders, renderer and git before any gameplay.
- Details:
  - Joseph already created the Godot project "interior design game" and the repo `C:\Users\josep\interior-design-game`. Do NOT create a new project: find the existing Godot project (`project.godot`), confirm with Joseph where it sits relative to the repo if it is not obvious, and work in it. Make sure it uses the Forward+ renderer (needed for reflections and good shadows).
  - Folders: `scenes/`, `scripts/`, `data/`, `assets/models/`, `assets/textures/`, `assets/audio/`, `assets/ui/`, `docs/`.
  - Godot `.gitignore` (ignore `.godot/`, exports). `.gitattributes` with Git LFS for `.glb`, `.png`, `.jpg`, `.wav`, `.ogg` so big assets do not bloat the repo.
  - Copy `CLAUDE.md` and `docs/` into the repo.
  - Input Map: add every action from spec 4.10 now (names like `rotate_left`, `rotate_right`, `rotation_wheel`, `undo`...), so later tickets only bind behavior.
- Acceptance criteria:
  - [ ] Project opens in Godot with no errors; Main scene runs at 1920×1080 with the blue-grey background
  - [ ] Renderer is Forward+
  - [ ] Folders, `.gitignore` and `.gitattributes` exist
  - [ ] All input actions from spec 4.10 exist in the Input Map
  - [ ] `docs/architecture.md` lists the main scene, folders and input actions
- Notes: The project was in `OneDrive\Documents\interior-design-game`, so it was copied into the repo (original untouched). Test: import `project.godot` from the repo in Godot, press F5, expect the blue-grey gradient with no errors; check the Input Map. Checked in a real run: Forward+ on the RX 590, no errors.

### [002] Item catalog data format
- Spec: 4.4, 5 · Depends on: 001
- Why: Every room, furniture piece, style and yard item comes from one data format, so adding content never needs code.
- Details:
  - `ItemDef` resource (`scripts/data/item_def.gd`): id, display name, category, thumbnail, scene (3D model), footprint in sub-grid cells, placement type (`floor`, `wall_mounted`, `in_wall`, `room`, `style_floor`, `style_wall`, `line` for fences), price, material sound (`wood`, `fabric`, `metal`, `ceramic`, `stone`), room-type tags (e.g. bed → `bedroom`), unlock flag.
  - `Catalog` autoload loads every `.tres` in `data/items/` and can list by category.
  - Make 6 placeholder items (colored boxes): small room, big room, sofa, table, wall light, window.
- Acceptance criteria:
  - [ ] Adding a new `.tres` in `data/items/` shows up in `Catalog` with no code change
  - [ ] `Catalog.get_by_category("Furniture")` returns the placeholder furniture
  - [ ] architecture.md explains how to add an item by hand
- Notes: Added `ItemDef`, the `Catalog` autoload and six box items in `data/items/`. Test: reload the project, open `data/items/sofa.tres`, press F5 and expect no errors. Checked: the catalog lists the items by category, and an extra `.tres` shows up with no code change.
