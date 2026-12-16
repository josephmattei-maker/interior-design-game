# E4 — Exterior and yard

---

### [401] Exterior wall styles and wall caps
- Spec: 4.3, 6 · Depends on: 313
- Why: The outside of the house is styled in exterior view.
- Details:
  - In exterior view, wall painting targets the outside face. Styles: paint, brick, siding, stone.
  - Wall cap color option: white (ref 1–2) or dark trim (ref 4).
- Acceptance criteria:
  - [ ] Outside faces paint independently of inside
  - [ ] Wall cap color is a setting per house
- Notes:

### [402] Alternative rooms: driveway, garage, porch, patio
- Spec: 4.2 · Depends on: 203
- Why: Houses need more than indoor rooms.
- Details:
  - Driveway and patio: floor only, no walls, outdoor surface. Porch/deck: raised wood floor with railing option. Garage: room with a garage door opening on one side.
  - They don't merge walls with indoor rooms, except garage (normal room rules).
- Acceptance criteria:
  - [ ] All four can be placed and resized with the custom drag
  - [ ] Outdoor items can be placed on driveway, patio and porch
- Notes:

### [403] Fence and path line tool
- Spec: 4.4 · Depends on: 304
- Why: Fences and paths are lines, not single objects.
- Details:
  - `line` items: click-drag draws a straight run along tile edges (fences, hedges) or sub-grid (path stones). Corners and end posts placed automatically. Gate is an in-line item like a door.
- Acceptance criteria:
  - [ ] Drawing a fence places posts at corners and ends
  - [ ] A gate can be dropped into a fence run
- Notes:

### [404] Yard items: fountain, planters, trees, benches
- Spec: 5 · Depends on: 303
- Why: Front and backyard decoration.
- Details:
  - Outdoor category items placed on lot tiles that have no room. Grass ground with a subtle texture.
  - Fountain has a simple animated water surface.
- Acceptance criteria:
  - [ ] Outdoor items only place outdoors (or on porch/patio/driveway)
  - [ ] Fountain water animates
- Notes:
