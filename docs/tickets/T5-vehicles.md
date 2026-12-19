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
Other vehicles, buying, a visible rider (characters are T6), engine sounds.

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
