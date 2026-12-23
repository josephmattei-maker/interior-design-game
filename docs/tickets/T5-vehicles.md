# T5 Vehicles

## Goal
Vehicles to get round the town, bought up a long ladder. **Stop after the first one (the bicycle) for Joseph's approval.**

## Sub-items (whole ticket)
Gas, brake, reverse, steer, handbrake, enter and exit, 1st and 3rd person, flip and reset, collisions with the world, free fuel, road and off-road grip, the ladder (bicycle free, skateboard bought cheap, dirtbike, motorbike, two cars, 70s mid tier, supercars), and per vehicle a spec, a Blender model with bevels and LOD, side-by-side renders and in-game shots at three times of day.

## First vehicle: mountain bike (free)
Reference: `docs/refs/vehicles/bicycle_mountain.jpg` (shape and colour only, no badges).

**Size (26-inch full-suspension mountain bike):** wheels 0.66 m across, wheelbase 1.07 m, length 1.73 m, saddle 0.94 m, handlebar 1.05 m high and 0.66 m wide, cranks 0.17 m.

**Colours sampled from the reference:** frame #c40a08, tyres #454745, rims #868d8e, spokes #6f7476, metal parts #8a8d8f, saddle and grips #3f413f.

**Parts:** frame (twin down and top tubes, seat tube, swingarm, shock and coil spring, seatpost, saddle), fork with stem, handlebar, grips and levers, two wheels (knobbed tyre, rim, hub, 32 spokes), chainrings, rear cogs, chain, cranks and pedals. A bicycle has no glass, lights or interior. Separate nodes for what moves: fork, wheels, cranks, pedals.

**Handling:** a simple controller of its own on the walk's collision, not `VehicleBody3D`: two wheels do not balance on it. W pedals, S brakes and then walks it backwards, A and D steer, Space is the hand brake, Shift sprints, V swaps the view, R puts it back on the road, E gets on and off. About 27 km/h on tarmac (33 sprinting), three quarters of that on grass.

## Acceptance (bicycle)
- Get on near your door, ride to downtown and back, get off; it stays where you left it, also after quitting.
- Walls, buildings, trees and posts stop it; it cannot enter the house.
- Slower and looser on grass than on the road.
- Both views work; reset always brings it back to the road.
- Looks like the reference side by side.

## Not in this step
Other vehicles, buying, engine sounds. Character customisation and the full NPC pipeline (T6).

## Results
Bicycle built, waiting for Joseph's approval.

- [x] Spec with sizes, sampled colours and parts (above).
- [x] Blender model, 39k faces, moving fork, wheels, cranks and pedals; side-by-side render checked. LODs are the ones Godot makes on import.
- [x] Get on and off (E), pedal, sprint, brake, walk it back, steer, hand brake: scripted run, 7.5 m/s on the road, -1.2 m/s backing.
- [x] Grass: 5.6 m/s against 7.5 on tarmac.
- [x] Saddle and behind views (V), back to road (R).
- [x] Stops at a town building; never entered the house; 125 random input steps over five places stayed in town and out of the house.
- [x] Stays where left and resumes mid-ride after quitting; pausing holds it; leaving the walk stops it.
- [x] Screenshots at noon, sunset and night.
- [ ] Skipped: frame time with the bike (BUG-009 is for T13); visible rider and sounds (not in this step).

Review: 4 Medium (bike left inside a changed house, getting off through a fence, camera through walls, F1 list) and 5 Low. All fixed except: typing the fly command while riding only takes effect after getting off (Low, logged).

## Joseph's feedback: hands, turning bars, spinning wheels
"I should see my hands on the bike's handlebars. The handlebars should actually rotate and the wheels should rotate and the front wheel should turn. Hands and arms should follow the reference people's arms, with mesh, rig, skeleton, skinning, UV mapping, texture maps, shaders, hitbox, inverse kinematics. Very basic for now; customisation comes later."

Cause: the bars turned only 7 degrees at speed, and fine spokes look still at that rate (nothing on the wheel to follow).

Acceptance: hands stay on the grips in both views while steering and riding; the bars and front wheel visibly turn; each wheel visibly goes round; feet stay on the pedals.
Test plan: scripted ride measuring hand-to-grip and ankle-to-pedal distance, screenshots from the saddle, behind, side and front.

- [x] Bars and front wheel turn 24 degrees either way at any speed.
- [x] An amber reflector on each wheel shows the spin.
- [x] `make_rider.py`: 17-bone skeleton, skinned arms, body and head, UVs, albedo and normal atlas, `painted_person.gdshader`.
- [x] Own two-bone inverse kinematics in `rider.gd`: hands and ankles within 0.02 mm of grips and pedals while pedalling and steering.
- [x] Hitbox capsule on the rider (nothing uses it yet).
- [x] Screenshots from the saddle (ahead, looking down, turning), behind, side and front. From the saddle the shoulders are drawn a little low and back so they do not fill the view.
- [x] Review: 3 Medium (body shadow missing from the saddle, eye could lean through a wall, these records) and 3 Low (mipmaps, normal map direction, hitbox left on), fixed.
- [ ] Skipped: walking hands (only asked for on the bike), frame time (BUG-009, T13).


## Car 1: the yellow 70s hatchback (2026-12-20)
`assets/blender/make_cars.py` makes it: 3.75 m long, 1.57 wide, 1.37 high, body and four wheels as
separate nodes. Joseph approved it beside the reference and asked for the original red and
blue cars to go.

**Handling:** a controller on the walk's collision, shared with the bicycle (`vehicle.gd`), not
`VehicleBody3D`, because the town has no physics bodies. W goes, S brakes then reverses, A and D
steer, Space is the hand brake, V swaps the view, R puts it back on the road, E gets in and out.
50 km/h on tarmac (70 with the engine fully tuned), 60% of that on grass, with slower steering.

- [x] $5,000 at the dealership, one in the showroom; paint, engine, brakes and garage as for the bicycle.
- [x] Driver's seat (left-hand drive) and behind views. Parked, it is solid to walkers and the bicycle.
- [x] Stops at buildings and people, never enters the house, stays where left, resumes mid-drive.
- [x] Red and blue cars removed: items, models, thumbnails, neighbours' drives, example house, Marco's
  unlocks, tags, garage room rule (now a motorbike only). A saved house holding one loads without it.
- [ ] Not done: no driver figure or hands on the wheel, the steering wheel does not turn, no engine
  sound, no lights.

Review: 1 High (getting on or off across a fence), 2 Medium (getting out inside the car; the garage rule
needing a paid motorbike) and 1 Low (walls pushing twice). All fixed and retested. The garage rule now takes
a motorbike or a bicycle, and the 25 briefs say "A garage for a bike".

## Hands on the wheel (2026-12-22)
Joseph asked for hands on the steering wheel. The wheel is its own node ("helm"; Godot turns names ending in wheel into suspension). It turns three times the front wheels, up to 109 degrees. A driver sits in the left seat (`Rider.seat`), arms and legs by inverse kinematics; hands follow the wheel round for 0.7 rad then slide, so they stay near nine and three. Seats were lowered 0.21 m so a head fits under the roof. Hand and foot misses under 0.05 m at full lock; bicycle rider unchanged (0.000001).
Review: no High or Medium. Low, not done: the rider hitbox capsule is still placed for the bicycle (nothing uses it yet).

## Hatchback lamps (2026-12-22)
- Headlamps (two spot lights at the grille lamps, warm white) and tail lamps come on while someone drives the car at sunset and night (`DayCycle.index >= 1`); the lamp glass glows. Parked cars keep them off.
- Brake lamps: the tail lamps and a small red glow go bright whenever the brake or hand brake is held, day or night (`Vehicle.braking_lamps`).
- Tested in game: day (no beams, brakes light), night (beams on, tail dim, brake bright), dismounted (all off); night screenshots from the seat and from outside.
- Engine sound is NOT done. Joseph's rule is that audio is made as new versions of the example clips he sends, and there is no engine clip among them. Waiting for one.

## Dirt bike (2026-12-22, ladder step 1)
Reference: `docs/refs/vehicles/dirtbike.jpg` (local only). Shape and proportion only; no badges.
- Size: 2.1 m long, wheelbase 1.50 m, front wheel 0.67 m (21"), rear 0.63 m, seat 0.93 m, bars 1.12 m high and 0.81 m wide, steering axis leaning back about 27 degrees.
- Colours sampled from the reference: plastics #a10707 to #af0909 (game uses #b00a0a), tyre #1b1c1e, rims and forks silver and dark grey, seat dark grey. Factory paint is blue (#1f5fbf), a deliberate departure from the red reference because the roadmap wants the three bikes in different colours (the bicycle is red, the motorbike orange-red); the paint button recolours the plastics.
- Parts (nodes): `frame` (twin spar, cradle, engine, chain, exhaust, shock, plastics, seat, pegs), `fork` (legs, clamps, front guard, number plate, stem, crossbar bars, grips, levers; turns with the bars), `wheel_front` (turns with the fork), `wheel_rear`. 29k faces, no LOD.
- Handling: 11 m/s (40 km/h) on tarmac, 92% of that on grass with strong grip, quick steering, leans into turns. Rider holds the grips and stands feet on the pegs (Rider IK, same as the bicycle).
- Price $1,500, brought to you for $25, tuning at 30% of the car's tuning prices ($1,200 / $900 and up).
- [x] Model, game class (`DirtBike`), dealer showroom, garage and tuning rows, save and reload, phone call-a-vehicle.
- [x] Tested: buy, get on, ride, turn, brake, get off, save, reload, tuning panel.
- [ ] Not done: engine sound (no clip yet). Side-by-side: seat and rear plastics are simpler than the reference; no radiator mesh detail.

## Motorbike (2026-12-22, ladder step 2)
Reference: `docs/refs/vehicles/sportbike.jpg` (local only), a road sport bike; shape and proportion only, no badges.
- Size: 2.1 m long, wheelbase 1.45 m, wheels 0.60 and 0.62 m (17"), rear tyre 0.18 m wide, seat 0.80 m, clip-on bars 0.95 m, windscreen to 1.2 m, steering rake 24.7 degrees.
- Colour from the reference: orange-red (#d0300f). Separate nodes `frame`, `fork`, `wheel_front`, `wheel_rear`; 13k faces; no LOD. The class `SportBike` extends `DirtBike` (same fork, bars, lean and rider) with its own numbers and crouch.
- Handling: 16 m/s (58 km/h) on tarmac, half of that on grass with poor grip, strong brakes. Rider holds the clip-ons, feet on the rear-set pegs.
- Price $3,000 in the showroom (left, behind the hatchback), $35 to call, tuning at 50% of the car's.
- [x] Model, class, dealer, garage and tuning rows, save and reload; ride, turn, brake, get off tested.
- [ ] Not done: engine sound; the fairing is a smooth blob compared with the reference's sharp panels; no lights.

## Brown muscle coupe, Car 2 (2026-12-22, ladder step 3)
Reference: `docs/refs/vehicles/muscle_brown.webp` (local only), a two-door coupe; shape and proportion only, no badges or plates.
- Size: 4.72 m long, 1.88 m wide, 1.37 m tall, wheelbase 2.72 m, wheels 0.67 m (18") with deep tyres, five-spoke silver alloys.
- Colour sampled from the reference body: #8f734a to #907555 in shade; game paint #7a4c22 (it renders lighter in the sun). Glass dark, trim near-black, alloys light grey.
- Parts: `body` (shell with wheel wells, fastback greenhouse, interior, grille, lamps, hood scoop, side scoop, bumpers, mirrors), `helm`, four wheel nodes, built on the hatchback's tools in `make_cars.py` (`assets/blender/make_muscle.py`). 14k faces, no LOD.
- Handling: 18 m/s (65 km/h) on tarmac, 55% on grass, strong brakes. Same cabin and driver (hands on the wheel) as the hatchback; `MuscleCar extends Car`, which now takes its model and lamp points from variables.
- Price $12,000, $60 to call, tuning at the car's full prices ($4,000 to $40,000).
- [x] Tested: get in, drive, brake, get out, save and reload, tuning rows, view from the driver's seat.
- [ ] Not done: no showroom car (the dealer's room is full with the hatchback and two bikes; it is bought from the list), engine sound, the front corners and the A-pillar are blunter than the reference.

## Mid tier 1: the 70s sedan (2026-12-22)
Reference: the dark four-door at the right of `docs/refs/vehicles/cars_70s_van_suv_pickup_coupes.jpg` and the cream sedans in `cars_70s_lineup.jpg` (local only); shape and proportion, no badges or plates. The mid tier uses one shared builder, `assets/blender/make_midtier.py`, with a spec per car, on the hatchback's body tools.
- Size: 4.54 m long, 1.70 m wide, 1.38 m tall, wheelbase 2.62 m, wheels 0.62 m with plain steel wheels and chrome hub caps, narrow tyres.
- Colour: the reference body is a dark grey-brown (the sampled pixels read #89817f in the light, the shaded panels darker); game paint #5b4a47. Chrome bumpers and a belt strip (`car_chrome`), dark glass, black trim.
- Parts: `body` (shell, notchback greenhouse, interior, grille with round lamps, bumpers, tail lamps, door gaps, handles, mirrors), `helm`, four wheels. 19k faces; no LOD.
- Handling: 19 m/s (68 km/h), 55% on grass. Same cabin and driver as the hatchback (`SedanCar extends Car`).
- Price $20,000, $70 to call, tuning at full car prices.
- [x] Tested: get in, drive, brake, get out, save and reload, tuning rows, driver's view.
- [ ] Not done: no showroom model (room full), engine sound.

## Mid tier 2: the 70s wagon (2026-12-22)
Reference: the white wagon in `cars_70s_lineup.jpg` and the white-roofed estate in the other group photo (local only). Same builder spec as the sedan (`WAGON` in `make_midtier.py`), stretched to 4.70 m with a tailgate glass, a third side window and a chrome roof rack. Colour off-white (#d8d4c8, sampled roof #ececec and body #cdd4cb in the light). 19.5 m/s, 60% on grass, $26,000, $80 to call. `WagonCar extends SedanCar`. Tested like the sedan (drive, get out, save/reload, tuning rows). Not done: showroom model, engine sound, the reference's wood-grain side panel.

## Mid tier 3: the 70s van (2026-12-22)
Reference: the orange van in the group photo and the blue van in `cars_70s_lineup.jpg` (local only). `VAN` spec in `make_midtier.py`: 4.32 m long, 1.72 m wide, 1.72 m tall, wheelbase 2.53 m, cab-forward with a short flat nose, windscreen set far forward, four side windows and a vertical rear window, roof rails. Colour ochre orange (#d39a3e; the reference van reads #f3e7d5 in strong light, but its shaded body is this ochre). 18 m/s (65 km/h), 70% on grass with firm grip, $32,000, $90 to call. `VanCar extends SedanCar`. Tested like the sedan. Not done: sliding door, showroom model, engine sound.

## Mid tier 4: the 70s pickup (2026-12-22)
Reference: the brown pickup in `cars_70s_van_suv_pickup_coupes.jpg` (local only). `PICKUP` spec in `make_midtier.py`: 4.92 m long, 1.80 m wide, 1.38 m tall, bigger 0.68 m wheels, two-seat cab (front seats only), open load bed with side walls, headboard, tailgate and a spare wheel lying in it. Colour brown (#9a6a3c; reference samples #b6a08b in the light). 19 m/s (68 km/h), 80% on grass, $40,000, $100 to call. `PickupCar extends SedanCar`. Tested like the sedan. Not done: the bed carries only a spare wheel (no load), showroom model, engine sound.

## Mid tier 5: the 70s SUV (2026-12-22)
Reference: the green-grey SUV with the white roof in `cars_70s_van_suv_pickup_coupes.jpg` (local only). `SUV` spec in `make_midtier.py`: 4.10 m long, 1.72 m wide, 1.62 m tall, big 0.74 m wheels, ride height raised, wheel arch flares, roof rack, three side windows. Colour sage green-grey (#8a9a86; reference sampled #cdd4cb in the light). The white roof of the reference is not modelled (the game paints the body one colour). 20 m/s (72 km/h), 92% on grass, $55,000, $120 to call. `SuvCar extends SedanCar`. Tested like the sedan.

## Mid tier 6: the 70s coupe (2026-12-22)
Reference: the pale-blue two-door coupe in `cars_70s_van_suv_pickup_coupes.jpg` (local only). `COUPE` spec in `make_midtier.py`: 4.78 m long, 1.70 m wide, 1.28 m tall, long low nose, one big side window, two doors. Colour pale blue (#7d8fb5 in the model; the reference samples #a7b4cf in the light). 24 m/s (86 km/h) top, 50% on grass, $70,000, $140 to call: the quickest of the mid tier, still short of the supercars. `Coupe70Car extends SedanCar`. Tested like the sedan (brake test ran for a fixed time and the car was still at 4.5 m/s, expected from the higher top speed). Not done: the rear quarter window of the reference, showroom model, engine sound.

## Top tier: the red and white supercars (2026-12-23)
References: `supercar_red.webp` (red two-door coupe with a low black mesh intake and slim angled lamps) and `supercar_white_1/_2/_3` (white mid-engine car with a long low nose); local only, shape and proportion, no badges or logos (the red ref carries a stock-model watermark that is not copied). `SUPER_RED` / `SUPER_WHITE` specs in `make_midtier.py` use a dedicated body path: a smooth lofted body with wheel arches cut by boolean, a glass bubble with a red roof panel and pillars, a low black intake, angled lamp slabs, splitter, diffuser, tail lamp bar and five-spoke alloy wheels on wide tyres.
- Size: 4.50 m long, 1.96 m wide, 1.18 m tall, wheelbase 2.73 m, wheels 0.69 m. 10k faces.
- Colours: red #e0302a (the reference reads about #e84a45 in light), white #ece8de. Both paints change in the tuning shop like the other cars.
- Handling: 34 m/s (122 km/h), grip 8.5 on road but only 35% speed and weak grip on grass. Red $120,000 / $200 to call; white $150,000 / $250 to call. `SupercarCar extends SedanCar`, home spots x 71 and 79.
- White has its own wedge body (long low nose, forward cabin, side scoops with louvres, nose vent, rear wing); red keeps the smooth coupe body with an LED strip on each lamp, side slits and a mesh intake. Both are still cruder than the references (no sculpted wheel arches, no multi-element lamp, simple five-spoke wheels). Not done: showroom models, engine sound.
- [x] Tested (both): get in, accelerate, brake, get out, save/reload, noon shot. Review fix: driver seat lowered for the supercars (HIPS is now a per-car variable).
