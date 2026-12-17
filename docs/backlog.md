# Backlog (kanban board)

This file is the **board**: one line per ticket. The full ticket (details and acceptance criteria) lives in the epic file in `docs/tickets/`. Claude reads this board, then opens only the one epic file it needs.

## Flow
**To do → Doing → Review → Done**

1. Claude takes the top ticket in **To do** (or the one Joseph names) and moves it to **Doing**.
2. Claude builds it, updates `docs/architecture.md`, fills in the ticket's Notes (what changed, how to test), and moves it to **Review**. **Nothing is committed yet.**
3. Joseph tests it in Godot. If it needs changes, Joseph says so and it goes back to Doing.
4. When Joseph approves, Claude **commits** (one commit per ticket, message starts with the ticket ID, e.g. `[203] Auto wall merge`) and moves it to **Done**.

One ticket at a time. Tickets are ordered so each one builds on the last and can be tested on its own.

## Epics
| Epic | File | Goal |
|------|------|------|
| E0 | `tickets/E0-setup.md` | Project, repo, render settings, item data |
| E1 | `tickets/E1-camera-grid.md` | Camera, zoom, rotation slider, grid |
| E2 | `tickets/E2-rooms-walls.md` | Rooms, walls, merging, wall views |
| E3 | `tickets/E3-panel-placement.md` | Side panel, placing, rotating, editing objects |
| E4 | `tickets/E4-exterior-yard.md` | Exterior styling, yard items, driveway |
| E5 | `tickets/E5-second-floor.md` | Second floor and stairs |
| E6 | `tickets/E6-look-audio.md` | Blender models, realistic lighting, sounds |
| E7 | `tickets/E7-save-menus.md` | Save/load, menus, settings |
| E8 | `tickets/E8-client-mode.md` | Clients, prices, budget, rating |

---

## To do
- [601] Lighting and environment pass (E6)
- [602] Placed lamps give real light (E6)
- [600] Blender pipeline and style kit (E6)
- [603] Models batch 1: living room and bedroom (E6)
- [607] Models batch 2: kitchen and bathroom (E6)
- [608] Models batch 3: doors, windows, lighting (E6)
- [609] Models batch 4: plants, decor, outdoor (E6)
- [610] Floor, wall and ground textures (E6)
- [611] Models batch 5: small detail props (E6)
- [604] Audio manager and buses (E6)
- [605] Sound effects set (E6)
- [606] Music and ambience (E6)

## Doing

## Review
- [401] Exterior wall styles and wall caps (E4)
- [402] Alternative rooms: driveway, garage, porch, patio (E4)
- [403] Fence and path line tool (E4)
- [404] Yard items: fountain, planters, trees, benches (E4)
- [501] Second floor switching and visibility (E5)
- [502] Stairs (E5)
- [701] Save and load houses (E7)
- [702] Main menu and mode select (E7)
- [703] Settings: graphics, audio, controls (E7)
- [801] Prices and budget bar (E8)
- [802] Automatic room type detection (E8)
- [803] Client brief data and client list (E8)
- [804] Live criteria checklist (E8)
- [805] Submit and star rating (E8)
- [806] Client progression and unlocks (E8)
- [202] Place small and big rooms (E2)
- [203] Auto wall merge and Ctrl to keep wall (E2)
- [204] Custom room size drag (E2)
- [205] Interior / exterior view switch (E2)
- [206] Cut walls in interior view (E2)
- [207] Placeable walls that divide rooms (E2)
- [208] Move and delete rooms (E2)
- [301] Side panel layout, categories and shortcuts panel (E3)
- [302] Item tile hover animation (E3)
- [303] Ghost preview, placement grid and valid/invalid check (E3)
- [304] Select-then-click placing and drag to paint copies (E3)
- [305] Drag straight out of the panel (E3)
- [306] Drop animation (E3)
- [307] Q / E rotation (E3)
- [308] Select, move, duplicate, delete placed objects (E3)
- [309] Rotation wheel (R) (E3)
- [310] Undo / redo (E3)
- [311] Wall-mounted objects (E3)
- [312] Doors and windows in walls (E3)
- [313] Floor and wall style painting (E3)
- [314] Eyedropper (E3)
- [315] Surface placement for small props (E3)

## Done
- [001] Project skeleton and repo setup (E0)
- [002] Item catalog data format (E0)
- [101] Isometric camera with zoom (E1)
- [102] Camera rotation slider (E1)
- [103] Camera pan and focus (E1)
- [104] Lot grid and mouse-to-tile picking (E1)
- [105] Lighter 10 x 10 grid inside each tile (E1)
- [201] House data model (tiles, walls, floors) (E2)
