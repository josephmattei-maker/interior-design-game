# E8 — Client mode

---

### [801] Prices and budget bar
- Spec: 4.8 · Depends on: 313
- Why: Budget is the core pressure of client mode.
- Details:
  - Price on every `ItemDef`; rooms, floor, wall and paint priced per tile. `HouseData` can compute `total_cost()`. Deleting refunds 100% (tunable).
  - Budget bar on the top of the screen in client mode: spent / budget, turns amber at 90%, red when over.
- Acceptance criteria:
  - [ ] Total updates live on place, move, delete, paint, undo
  - [ ] Bar colors change at the thresholds
- Notes:

### [802] Automatic room type detection
- Spec: 4.8 · Depends on: 308
- Why: Clients ask for "2 bedrooms"; the game must know what a bedroom is.
- Details:
  - A "room" for detection = connected tiles inside the same walls (merged rooms count as one space). Type comes from item room-type tags: bed → bedroom, toilet → bathroom, stove/fridge/sink counter → kitchen, sofa + TV → living room, dining table → dining room.
  - Rules live in `data/room_rules.tres` (what tags make which type, minimum area). Label shown over each room in client mode.
- Acceptance criteria:
  - [ ] Adding or removing a bed turns a room into / out of "Bedroom" immediately
  - [ ] Rule changes need no code edit
- Notes:

### [803] Client brief data and client list
- Spec: 4.8 · Depends on: 802, 702
- Why: The clients themselves.
- Details:
  - `ClientBrief` resource: name, portrait, short story, budget, required criteria (bedrooms ≥ n, bathrooms ≥ n, kitchen, floors, must-have items, max lot tiles) and optional wishes (style tags, plants, etc.).
  - Client select screen lists briefs with locked state. 5 starter clients of rising difficulty. Brief panel shown in game.
- Acceptance criteria:
  - [ ] New clients can be added by making a `.tres` only
  - [ ] Starting a client loads a clean lot with the brief visible
- Notes:

### [804] Live criteria checklist
- Spec: 4.8 · Depends on: 803, 801
- Why: The player needs to see what is missing.
- Details:
  - Checklist panel: each required and optional criterion with ☐ / ☑ and current vs needed (e.g. "Bedrooms 1 / 2"). Updates live.
- Acceptance criteria:
  - [ ] Every criterion type updates immediately as the house changes
- Notes:

### [805] Submit and star rating
- Spec: 4.8 · Depends on: 804
- Why: The payoff of a client job.
- Details:
  - Submit enabled when all required criteria are met and under budget. Stars: 3 = required met, +1 for optional wishes met, +1 for 15% or more budget left (tunable). Result screen with a short client reaction line per star level.
- Acceptance criteria:
  - [ ] Can't submit with a missing requirement or over budget (button shows why)
  - [ ] Stars match the rules and the numbers are tunable in data
- Notes:

### [806] Client progression and unlocks
- Spec: 3 · Depends on: 805
- Why: A reason to keep going.
- Details:
  - Passing a client unlocks the next client and optionally new catalog items (`unlock` flag on `ItemDef`). Locked items appear greyed with the client that unlocks them. Progress saved.
- Acceptance criteria:
  - [ ] Completion persists after restart; unlocked items appear in the panel
- Notes:
