# T4 World: sprawling town

## Goal
A procedural, seeded town round your lot that reads like the reference images, walkable now and drivable in T5.

## Sub-items
1. Seeded road network: the same seed gives the same town
2. Gently curved, slightly random streets (Curve3D turned into road, sidewalk and curb meshes)
3. Intersections
4. Lots along the roads
5. Downtown
6. Suburbs
7. Power poles and lines
8. Trees
9. Mountain and city horizon
10. Performance: visibility ranges / HLOD, OccluderInstance3D, MultiMesh

## What is there now (read before coding)
- One straight street (`road.gd`), 12 plots along it (`neighbors.gd`), woods, mountains and a city skyline (`horizon.gd`).
- Walking stops at a 220 m box (`World.walkable()`), and `WalkWorld.push_out` tests every solid, so a town needs a grid lookup.
- `WorldLayout.taken()` is the one question trees and grass ask before planting.

## Plan
- `TownPlan` (data only): roads as `Curve3D`, building lots, paved ground, a taken-ground grid.
- `Road` draws every street from the plan, leaving sidewalks and lines out where another street crosses.
- `Town` draws the buildings: a few models each, repeated with MultiMesh in 64 m squares, a plain box stand-in far off, and box occluders.
- Your street and the plots along it stay exactly where they are, so saved houses are not moved.
- Buildings are shells: you cannot go inside town buildings.
- Vehicle collision shapes belong to T5.

## Acceptance
- Walk from your door to downtown and both suburbs without gaps, floating or buried things.
- No building, tree or grass on a road; no building on another or on your land.
- 60 fps at High on the RX 590 at 1080p, in build view and on foot downtown.
- Noon, sunset and night screenshots.

## Test plan
A script checks the plan for overlaps and repeatability; in game, screenshots from the air and at street level at three times of day, a walk along the streets, and frame times.

## Results
Tested in the running game in a throwaway user folder.

| # | Sub-item | Result |
|---|----------|--------|
| 1 | Seeded road network | Done: two builds of the same seed matched lot for lot. |
| 2 | Curved streets | Done in the suburbs and, gently, the two avenues. The streets through the middle are straight. |
| 3 | Intersections | Done: kerbs, pavements and lines stop at junctions, with striped crossings. |
| 4 | Lots along roads | Done: 93 lots. |
| 5 | Downtown | Done: shops, brick blocks, towers, town hall with fountain, filling station. All names are made up. |
| 6 | Suburbs | Done: two, one each side. |
| 7 | Power poles and lines | Done. |
| 8 | Trees | Done: none on a road (checked all of them). |
| 9 | Mountains and city | Done: the existing ones, seen over the town. |
| 10 | Performance | Done: MultiMesh in 64 m squares, plain boxes past 360 m, an occluder per building. |

Walking: the middle and both pavements of every street are clear, all 93 buildings are solid, and a walk saved in a suburb resumed there. Buying land rebuilt the ground and woods with no errors.

**Frame rate, short of the 60 fps goal.** The town costs about 2 to 4 ms a frame. The game was already over 16.7 ms a frame before it, and these runs had another copy of the game open on the same graphics card (32 to 42 ms in all), so the totals are not trustworthy. Left to T13 (BUG-009).

Not done: you cannot go inside town buildings. Vehicle collision shapes belong to T5.

Review: three High and two Medium, all fixed. Lows fixed too. Also found and fixed: the panes of the neighbours' windows were never drawn (they looked cream and did not light at night).
