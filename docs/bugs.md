# Bugs

Flow: To do -> Doing -> Review -> Done. Claude moves bugs up to Review. Only the user moves bugs to Done.

## To do

### [BUG-005] The wheel may zoom a timelapse while the pointer is on its controls
- Subsystem: Timelapse
- Priority: Low
- Reported: T1a review, from reading `scripts/timelapse/timelapse.gd` (not reproduced).
- Expected: The wheel does nothing to the view over the controls.

### [BUG-006] Street lamp shadows cannot be turned down on the Low preset
- Subsystem: Lighting
- Priority: Low
- Reported: T2 review. Four lit lamps cast shadows at night on every preset (about 1.5 ms a frame on the RX 590). T13 looked: the lamps cost about 1.5 ms and I left them, so this stays open.

### [BUG-007] Lamp light reaches into cut-away rooms in the building view
- Subsystem: Lighting
- Priority: Low
- Reported: T2. With walls or roof cut away, a street lamp lights the floor over the wall and its post can leave a thin shadow across it. Not the case on a walk.

### [BUG-008] A job reopened after quitting has a timelapse of only the later building
- Subsystem: Timelapse
- Priority: Low
- Reported: T3. The edits made before quitting are not saved.

## Doing

## Review

### [BUG-009] Frame time is well over 16.7 ms at High on the target PC
- Subsystem: Performance
- Priority: Medium
- Reported: T2 and T4.
- Fix (T13): measured driving through town at rush hour with the crowd doubled, High takes 11.3 ms (day) and 12.1 ms (night) of graphics card time, Ultra 12.9 and 15.6, so 60 fps holds. Epic is about 30 fps. See docs/tickets/T13-shadows-performance.md.
- To check: play on High and watch the frame rate.

### Things jump out or vanish in corners, windows are refused there
- Subsystem: Building (placement)
- Priority: High
- Reported: Moving objects into corners teleports them out or hides them; windows only go into corners after turning the view.
- Expected: Objects slide flush against the walls on the pointer's side. Windows slide along the wall until they fit.
- Acceptance criteria:
  - [ ] A chair can be placed and dragged into all four corners of a room.
  - [ ] A wide window goes to either end of a wall from any view.

### E stops turning things after rebinding a turn key
- Subsystem: UI & Input (key bindings)
- Priority: High
- Reported: "e doesnt rotate but q does". The saved keys had Turn left on Q, which Turn right also used, so both sat on Q and E did nothing.
- Expected: Giving an action a key another action holds swaps the two. Saved clashes fix themselves on load.
- Acceptance criteria:
  - [ ] Q turns one way and E the other.

### [BUG-001] Room names float over the roof in the outside view
- Subsystem: UI & Input (room labels)
- Priority: Low
- Reported: Found in the first playtest pass. With the example house and the Outside view on, "Kitchen · Bedroom · Dining room +5" hangs in the air over the roof, covering the house.
- Expected: Room names are an inside-view helper. They hide when the outside view is on and come back when it is off.
- Acceptance criteria:
  - [ ] Click Outside: no room names show.
  - [ ] Click Inside: the names are back (with Room names (B) on).
- Notes: `RoomLabels` (`scripts/client/room_labels.gd`) now listens to `HouseView.exterior_changed` and keeps the labels hidden while the outside view is on. Test: Show me an example house, then press Outside and Inside.

### [BUG-002] New furniture set pieces did not count as a sofa, bed or chair for room types
- Subsystem: Clients & rating (room rules)
- Priority: Medium
- Reported: Found in the final playtest. A bedroom with a Mid-century bed and credenza was not called a bedroom, so clients asking for a bedroom, living room or dining room were never satisfied by the new set pieces.
- Expected: A set sofa counts as a sofa, a set bed as a bed, a set dining chair as a chair, and so on.
- Acceptance criteria:
  - [ ] Place a Mid-century bed and credenza in a room: it counts as a bedroom.
  - [ ] Place a set sofa and coffee table: it counts as a living room.
  - [ ] Place set dining chairs with a dining table: it counts as a dining room.
- Notes: Added the 35 set item ids to the lists in `data/room_rules.tres` (bedroom, dining, living, study, games, media, music, porch) and to the sofa and chair wishes of the Okafor family (`data/clients/2_okafor.tres`). Test: Nia's job was completed in the playtest with a Mid-century bed.

### [BUG-003] The example house had a bathroom with no toilet
- Subsystem: Content (example house)
- Priority: Low
- Reported: Found in the final playtest. Handing the example house to a client always failed with "Still needed: A bathroom", because a bathroom needs a toilet and the example had a bathtub and vanity only.
- Expected: The example house has a working bathroom.
- Acceptance criteria:
  - [ ] Click "Show me an example house": the bathroom has a toilet between the vanity and the bathtub.
- Notes: Added a toilet to `data/example_house.tres`.

### [BUG-004] The neighborhood opened looking at an empty stretch of road
- Subsystem: Neighborhood
- Priority: Low
- Reported: Found in the final playtest. With only your own home on the street, the view opened over the middle of a long empty street and your home was in the top-left corner.
- Expected: The street opens over the houses that exist.
- Acceptance criteria:
  - [ ] Press F3 with no finished clients: "Your home" is in the middle of the screen.
- Notes: `Neighborhood._enter` now centres on the occupied plots.

## Done

## Playtest pass 1: what was checked and found fine
- Game starts, all scripts compile, no errors in the log. The example house builds, undoes and redoes.
- Real mouse-driven fuzz test (random rooms, furniture, walls, doors, stairs, undo/redo, floor switching, roof and wall height edits): no script errors, and undoing everything always returns to an empty lot. Save text round-trips.
- All 50 clients start, show their brief and rate a house. Random clients work.
- Every catalog item loads with a model and a price (swatch items use colours, so no thumbnail is expected).
- Screens opened without errors: main menu, settings, shop, keys, my houses, client panel.

## Playtest pass 2 (final): what was checked and found fine
- Furniture sets: all 35 pieces placed with the real mouse flow in a big room; the bottom bar showed "Mid-century set 7/7", and undo updated it. Set pieces look right in the editor and in the walkthrough.
- A real client job: two rooms built with the mouse, furnished, handed in. Checklist, rating, set praise, pay, XP and level-up all worked, and the "Watch the build as a timelapse" button replayed the job.
- Timelapse: play, scrub to the middle, scrub back, replay and leave; the editor came back untouched.
- Walkthrough: set pieces collide and render; the fence gate opens (looking down at it) and you can walk through.
- Neighborhood: opens, flies, closes; the free-build lot is untouched afterwards.
- Land and shop: plots cost $500 and the shop shows the set pieces with level gates (Deco sofa is level 11).

## Seen but left alone (design questions for Joseph)
- Shop lists locked Level 5 items first; unlocked ones may be easier to find at the top.
- Saved-house thumbnails are screenshots of the whole window including the side panel.
- Stats bar shows whole-house totals while Floor 2 is selected.
- In the neighborhood the road runs a little past the pavement on the left end.
- The timelapse history is kept in memory, so a job reopened after quitting replays only the edits made since reopening.

## BUG-010 (Low, open): fly command while on the bicycle
Turning fly on from the command box while riding does nothing until you get off.

## BUG-011 (Low, open): first-person arms have open ends
Looking straight down from the saddle shows where the arms are cut from the body.

## BUG-012 (Low, open): the townsperson and solid things
They walk through a parked bicycle, and being pushed out of their way is not checked again against walls.

## BUG-013 (Low, open): townsfolk loose ends
The first neighbour is out all night. Moving the Townspeople slider places everyone again, so people nearby jump. A clock jump can drop one frame to about 47 ms. The last steps from pavement to door are a straight line. Stroll direction is not saved. Long commutes can swallow a worker's lunch hour.

## BUG-014 (High, Review): only one person to be seen at any crowd setting
Residents sleep at night and live far from your lot, so near home there was only the neighbour. Fixed with passers-by kept about you (14 at 100% by day, 28 at 200%, fewer in the evening and at night).

## BUG-015 (Low, open): twelve houses for all the clients
From the thirteenth client on, a new house takes the place of an older one on the street. The next client's marker can stand at an older client's house until their job starts. Older build films are on the Career page.

## BUG-016 (High, Review): finished client house with no door and no furniture
Street houses were filled before their object view existed, so nothing in them was drawn. Fixed; the door now also swings open for the client.

## BUG-017 (High, Review): people only walked about near you
The passers-by are gone. 150 residents at 100% (300 at 200%) follow their days across the whole town; strolls head anywhere in it, and some are night owls.

## BUG-018 (Low, open): a client's doorway is a black void
With the client at the door, the room behind them is solid black: the street houses have no inside to see.

## BUG-019 (Low, open): room labels overlap on a small house
In the starter-size house the "Small room" and "Bath room" labels sit on top of each other in the build view.

## BUG-020 (Low, open): the sleeping bag is not a bed for clients
A client who asks for a bedroom does not count the starter home's sleeping bag; they want a bed and storage, so the starter home alone cannot finish their first job.

- BUG-021 (Low, in Review, fixed 2026-12-23: the list sits in a scroll container sized to the screen, checked at 1080p and an emulated 720p with every vehicle owned): the tuning counter panel has no scroll. With every vehicle owned it is 947 px tall, fine at 1080p, but the Done button would fall off a 720p screen. Fix: wrap the list in a scroll container.

- BUG-022 (Low, in Review, fixed 2026-12-23: lamp spots are now per-car spec values that match each car script, and the bumper, grille and side strip scale with the body): mid-tier cars build lamps, bumpers, grille and side strip at fixed sizes in `make_midtier.py`, so the pickup, SUV and coupe headlight/taillight lights sit a few cm off their lamp meshes and the van/pickup trim is not scaled to the body. Found by the T5 mid-tier review.
