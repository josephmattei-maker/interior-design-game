# T2 Lighting stability

## Goal
Room light stays steady: no rooms going black, and no light building up or draining away through windows, in the "Dynamic" and "Path-traced style" bounced light choices.

## Sub-items and acceptance criteria
1. Diagnose the global illumination in use (SDFGI cascades, use_occlusion, bounce_feedback, probe bias).
2. Check the alternatives (VoxelGI, LightmapGI) and say why they are or are not used.
3. Check CameraAttributes exposure and auto exposure.
4. Check Environment tonemap, ambient light and sky contribution.
5. Check ReflectionProbe interior mode and ambient.
6. A closed room and a windowed room keep the same brightness for 10+ minutes (mean brightness drifts by less than 3%).
7. Neither room is black, at day, sunset and night.
8. Turning away and back gives the same brightness.

## Test plan
Harness script on the real main scene: one closed and one windowed room, walking view and building view, both bounced light choices, all three times of day. Measure mean screen brightness over time and take screenshots. Then a 10 minute soak.

## Diagnosis
Measured on the RX 590 with Path-traced style and Dynamic, in one closed and one windowed room.

- **Building up and draining:** not reproduced. Brightness held to 0.001 over time, after turning, panning and zooming. Two earlier fixes already cover it: bounce feedback is scaled to 0.3 at most (`BOUNCE_FEEDBACK`), and SDFGI is off on a walk.
- **Real fault found:** street lamps had no shadows and lit rooms through the walls (closed room at night: 0.207, and 0.144 with the lamps off).
- **SDFGI:** 4 cascades (Dynamic) or 6 (Path-traced style), use_occlusion on, probe bias at its default. It stays for the building view. On a walk it leaves closed rooms black and leaks sun round the ceiling, so even ambient light and SSIL are used there.
- **VoxelGI and LightmapGI:** not used. Houses change while you play. LightmapGI bakes in the editor, and VoxelGI would need a new bake after every build step.
- **Exposure:** auto exposure is off by default. Turning it on in Settings changes brightness over time by design.
- **Environment:** tone map and ambient light are fixed for each time of day. Sky contribution is 0.35.
- **ReflectionProbe:** none in the game, so there is no interior mode to set.

## Results

| # | Sub-item | Result |
|---|----------|--------|
| 1 to 5 | Diagnosis | Done, above. |
| 6 | Steady for 10+ minutes | Partly tested. Building view (both rooms, day, Path-traced style) read 0.422 every minute for 8 minutes, then Joseph said that was long enough and the soak was stopped. The walking view was sampled over about 11 seconds in each room, with no long soak. |
| 7 | No black rooms | Day, sunset and night measured. At night with no lamps a room is dim blue (under 10% of the screen near black). |
| 8 | Turning away and back | Same brightness. |

**Fix:** street lamps cast shadows. The closed room now matches the lamps-off reading. Cost at night: about 1.5 ms a frame in the building view and 0.6 ms on a walk.

Review: no High or Medium. Two Low findings, logged as BUG-006 and BUG-007. Break-it: switched time of day and bounced light quickly, then checked the example house at night.
