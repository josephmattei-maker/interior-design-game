# T7: ambient people and daily routines

**Goal:** people live in the town and follow a day of their own.

**Sub-items and acceptance**
- [x] Pedestrians in town and the suburbs on a navigation mesh (`NavigationRegion3D`), pavements preferred over the road, avoiding each other (`NavigationAgent3D`).
- [x] Bodies are pooled; far ones animate less and very far ones are only a position.
- [x] Everyone has a home and a schedule (data resources) driven by the clock: sleep, work, lunch, errands, shopping, strolling, home.
- [x] One density value with a slider in Settings > Misc.
- [x] Positions and the clock are saved.
- [x] A way to ask whether someone is at home at an hour (`Resident.is_home(hour)`; clients use it in T8 and are not on the map yet, so nothing calls it).

**Plan**
- The game had three looks (Day, Sunset, Night) and no clock. A clock now runs only while you are out walking or riding (1 game hour = 2 real minutes) and picks the look; the time key still jumps.
- `scripts/people/`: `daily_schedule.gd` (resource, `data/schedules/`), `resident.gd` (one person as data), `walk_map.gd` (the navigation mesh), `townsfolk.gd` (clock, routines, pool), `townsperson.gd` (a body).

**Test plan:** count who is out at several hours; paths stay on pavements; frame time with the slider at 200%; save and reload; walk and ride into people.

**Results (2026-12-20)**
- Out of doors with 60 residents: 1 at 3:00, 24 at 7:48, 39 at 9:30, 49 at noon, 34 at 15:00, 44 at 17:18, 23 at 22:00. At most 4 on a carriageway (crossing).
- Every home can reach its workplace. Two causes of failed trips were fixed: gaps of a row in the mesh, and the search stopping after a few thousand squares.
- Frame time (windowed, vsync off) with 0, 100% and 200%: 17.66, 17.71, 17.75 ms. The town's own cost is about 0.1 ms; the scene itself is above 16.7 ms in this downtown view, a matter for T13.
- Jumping the clock at 200% takes about a second to fill the streets again; worst frame 47 ms.
- Save and load: 120 of 120 back where they were. Pause and the build view hold the clock; only strollers move then.
- Walking into someone stops at 0.48 m. Bicycle hands and feet still on the grips and pedals.
- Review: paused clock, people moving on a stopped clock, a hitch on clock jumps, the at-home query and unchecked save entries fixed; the rest logged.
