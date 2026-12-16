# E5 — Second floor

---

### [501] Second floor switching and visibility
- Spec: 4.1 · Depends on: 310
- Why: Up to 2 floors.
- Details:
  - Page Up / Page Down (and two small buttons by the view switch) change the active floor. Floor label shows "Floor 1 / 2".
  - Editing floor 2: floor 1 shows walls at half height and dimmed; objects on floor 1 can't be selected. Editing floor 1: floor 2 is hidden.
  - Floor-2 rooms must sit fully over floor-1 rooms (or a porch). Their floor acts as floor 1's ceiling.
  - Exterior view shows both floors stacked.
- Acceptance criteria:
  - [ ] Can build rooms and furnish on floor 2 above floor-1 rooms only
  - [ ] Visibility rules above work in interior and exterior views
  - [ ] Undo/redo and data model handle both floors
- Notes:

### [502] Stairs
- Spec: 4.1 · Depends on: 501
- Why: Connects the floors (and client briefs with 2 floors require it).
- Details:
  - Straight stair item (and L-shaped later). Placing on floor 1 reserves its footprint on floor 2 and cuts a hole in the floor-2 floor.
  - Rotates with Q/E like other items.
- Acceptance criteria:
  - [ ] Stairs cut a matching hole on floor 2
  - [ ] Nothing can be placed in the stair hole on floor 2
- Notes:
