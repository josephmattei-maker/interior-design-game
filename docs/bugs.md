# Bugs

Flow: To do -> Doing -> Review -> Done. Claude moves bugs up to Review. Only the user moves bugs to Done.

## To do

## Doing

## Review

### [BUG-001] Room names float over the roof in the outside view
- Subsystem: UI & Input (room labels)
- Priority: Low
- Reported: Found in the first playtest pass. With the example house and the Outside view on, "Kitchen · Bedroom · Dining room +5" hangs in the air over the roof, covering the house.
- Expected: Room names are an inside-view helper. They hide when the outside view is on and come back when it is off.
- Acceptance criteria:
  - [ ] Click Outside: no room names show.
  - [ ] Click Inside: the names are back (with Room names (B) on).
- Notes: `RoomLabels` (`scripts/client/room_labels.gd`) now listens to `HouseView.exterior_changed` and keeps the labels hidden while the outside view is on. Test: Show me an example house, then press Outside and Inside.

## Done

## Playtest pass 1: what was checked and found fine
- Game starts, all scripts compile, no errors in the log. The example house builds, undoes and redoes.
- Real mouse-driven fuzz test (random rooms, furniture, walls, doors, stairs, undo/redo, floor switching, roof and wall height edits): no script errors, and undoing everything always returns to an empty lot. Save text round-trips.
- All 50 clients start, show their brief and rate a house. Random clients work.
- Every catalog item loads with a model and a price (swatch items use colours, so no thumbnail is expected).
- Screens opened without errors: main menu, settings, shop, keys, my houses, client panel.

## Seen but left alone (design questions for Joseph)
- Shop lists locked Level 5 items first; unlocked ones may be easier to find at the top.
- Saved-house thumbnails are screenshots of the whole window including the side panel.
- Stats bar shows whole-house totals while Floor 2 is selected.
