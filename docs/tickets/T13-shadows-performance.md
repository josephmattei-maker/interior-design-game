# T13 Shadows and performance

## Method
`tools/town_bench.gd` drives the hatchback along the main road at rush hour (08:30) with the crowd doubled (density 2.0), at 1920x1080 in a real window on the RX 590, once by day and once at night per preset. Run: `godot --path . --windowed --resolution 1920x1080 -s tools/town_bench.gd -- Low Medium High Ultra Epic` (use a throwaway APPDATA). The monitor is 60 Hz, so frame time is capped at 16.7 ms; the graphics card time (`gpu`) is the number to read. The car is put back at the start when it stops against a building, so every figure is for a moving car.

## Results (graphics card ms per frame; 16.7 ms is 60 fps)
| Preset | Day | Night | Verdict |
|---|---|---|---|
| Low | 4.7 | 4.8 | fine |
| Medium | 9.4 | 9.5 | fine |
| High | 11.3 | 12.1 | holds 60 fps |
| Ultra | 12.9 | 15.6 | holds 60 fps, little room at night |
| Epic | 31.5 | 31.6 | about 30 fps, as before (it is the no limits tier) |
Processor time is 1 to 2.5 ms in every case. Draw calls are 400 to 3,000 depending on the view.

## What costs what (measured)
- Shadow distance while driving (30, 60, 120, 250 m): 10.8, 10.8, 11.0, 11.0 ms, so the distance barely matters in this town.
- Night costs about 1 ms more than day on High and 2.7 ms on Ultra. A separate still-camera test at night (14.3 ms in that view) found the street lamp shadows cost about 1.5 ms (4 lamps by the player's street cast cube shadows; the other lamps do not) and the two headlamps' shadows about 0.2 ms. Those runs were a different view from the table, so the figures do not add up exactly.
- Fading far street lamps out earlier gave nothing, so I did not do it.
- Epic: the 8192 shadow map with the softest edges costs about 7 ms of its 32; 8x smoothing about 4; probe light level 3 about 4.

## Changes
- The presets now set "Shadow distance": Low 30 m, Medium, High and Ultra 120 m, Epic 250 m. Before, only the slider chose it, so Low still drew 120 m of shadows.

## Checked, no change needed
- Shadows: houses, trees, cars, posts and nearby people cast shadows; the road surface, wires, lamp glass, far-away trees and buildings, the horizon, smoke, ghosts and far people do not, on purpose.
- Light culling: only the lamps by the player's street and the car's lamps cast shadows; the other lamps are unshadowed, and every second downtown lamp fades out at distance (the rest do not fade; fading them gave nothing).

## Open
- Epic stays at about 30 fps. Dropping its shadow map to the High size would give about 25 ms; I left it because Epic is meant to be the top end, and that is a choice for Joseph.
- Ultra at night has only about 1 ms of room; a slower card would drop below 60 there.
