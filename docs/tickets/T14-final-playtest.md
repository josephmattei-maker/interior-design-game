# T14 Final playtest

## What was played (one scripted run in a real window, throwaway save, 2026-12-22)
1. Fresh account: $1,000, level 1, bicycle at the start.
2. Rode the bicycle 5 m, got off, walked to the first client's door ("Nia, the student"), knocked: she came to the door and the talk panel opened.
3. Talk money, counter-offer, deal, "Start building": the job's build view opened with her list (bedroom, bathroom, desk, door, plants, rug) and the budget bar.
4. Built the starter home plus a bed, wardrobe, nightstand, desk, two plants, a rug and a lamp. The list ticked as things went in.
5. Handed it in: rated 1 star (the bedroom was cramped, the bathroom dark, too many small rooms), paid $100 on a $3,464 spend against a $4,500 budget; the payment is in the bank ledger and a message arrived.
6. Replayed the build from the film: it plays through to the finished house.
7. Earned money, bought the hatchback at the dealer ($5,000, in the ledger), opened the tuning counter, opened the phone (home screen, $4,100 balance).
8. Saved, closed, reloaded: money, level, jobs done, the finished house and the hatchback all came back.
Also re-run after the T12 and T13 changes: driving, tuned speed, bicycle into car, garage store, call the car from the phone ($40), waypoint, photo mode, phone while driving (all passed).

## Found and fixed
- Tuning the free bicycle cost $4,000 and $3,000 after my T12 price change (more than the car). Cheap vehicles now pay a tenth: $400 and $300 (`tune_scale` in the garage).

## Found and logged (Low, in docs/bugs.md)
BUG-018 black room behind a client at the door, BUG-019 overlapping room labels on a tiny house, BUG-020 the sleeping bag is not a bed for the first client.
Characters are bare faceless mannequins at the moment (their faces and clothes are a later step), so nothing was wrong with which way a client faces; I could not tell.

## Final checklist, T1 to T13
Done and pushed: T0, T1a, T1b, T2, T3, T4, T6 (first NPC only; the rest is under Still open), T7, T8, T9, T10, T11, T11b, T12, T13, and from T5 the bicycle, skateboard and yellow hatchback with tuning, paint, lamps and hands on the wheel.

Still open:
- **T5 vehicle ladder**: dirt bike, motorbike, brown muscle coupe (Car 2), mid-tier cars, supercars. Also the hatchback **engine sound**, which waits for an example engine clip from Joseph (sounds are made as new versions of the clips he sends).
- **Characters** (T6, the restyle): faces, hair and clothes are later steps; the base mesh and its licence note are in the character memory and credits, with commits held for Joseph's decisions.
- **Late-game economy** (T12): by job 100 a 4-star player has about $128k and nothing to buy; the rest of the vehicle ladder is the fix. Epic's shadows (T13) are left as they are.
- Waiting for Joseph to move to Done: BUG-009 (frame time, fixed in T13) and the older Review items BUG-014, BUG-016 and BUG-017, plus the unchecked acceptance lists under Review in docs/bugs.md.
- Low items: BUG-005 to BUG-008 (lamp shadows on Low, lamp light in cut-away rooms, a reopened job replays only its later edits), BUG-010 to BUG-013, BUG-015, BUG-018 to BUG-020; rider hitbox for a car; build panels restore one by one after the start screen; Load Game replaces a free house; brake lamps stay lit if paused while braking; phone photos do not feed the portfolio; no route line along streets; jobs cannot be accepted from the phone.
