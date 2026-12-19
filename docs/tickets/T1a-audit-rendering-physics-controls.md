# T1a: Audit of the last big update: rendering, physics, controls

**Goal:** check every item below in the running game and fix what fails.

| # | Sub-item | Acceptance criteria | Test plan |
|---|----------|---------------------|-----------|
| 1 | MSAA 4x/8x black background | With MSAA 4x and 8x, with and without probe light, SSR, SSAO, the background is never black | Screenshot each mix; count near-black pixels |
| 2 | Zoom locked over UI | The wheel does not zoom while the pointer is on any panel or bar, or while a list scrolls; it does zoom over the world | Send wheel events at a grid of screen points |
| 3 | Collision boxes match visible height, jumpable | A walker is stopped by furniture at its drawn shape and height and can jump onto things up to about 0.75 m | Compare measured heights with each model; walk and jump into furniture |
| 4 | Plants have no collision | Every potted plant and bush is walked through; only tree trunks are solid | Check every plant item |
| 5 | No gap below windows | No window shows a hole between its frame and the wall under it | Compare each window model with its hole; screenshots |
| 6 | Auto exposure | Setting exists (`CameraAttributes.auto_exposure_enabled`), off by default | Read defaults; toggle and check the camera attributes |
| 7 | Floor lamps spread evenly | One OmniLight3D per lamp, an even round pool without hard beams | Night screenshots |
| 8 | Dense grass | MultiMeshInstance3D grass covers the ground with no bare floor showing through, and none inside rooms | Screenshots noon, sunset |
| 9 | Plot hidden on walks | No plot outlines, grid or tile highlight in walk mode, and they come back after | Walk, read shader values, screenshot |

## How it is built (read before changing)
- Walking collision is not Godot physics: `WalkShapes` measures each model into 8 cm columns and `WalkWorld` tests the walker against them. That already is a simplified, non-trimesh shape, so it stays.

## Results (2026-12-18)
| # | Sub-item | Result | Proof |
|---|----------|--------|-------|
| 1 | MSAA 4x/8x | Done, already right | 6 mixes of MSAA and light, no near-black pixels |
| 2 | Zoom over UI | Done, fixed | Wheel got through the hint and stats bars (18 of 360 points); now 0 |
| 3 | Collision and jumping | Done, already right | Walked and jumped into 14 pieces; sofa, armchair and nest table can be stood on |
| 4 | Plants no collision | Done, fixed | Flower bed, planter, herb planter and garden boxes were solid |
| 5 | Gap below windows | Done, fixed | No gap below; picture window and square porthole had slots at the sides |
| 6 | Auto exposure | Done, already right | Off by default, toggle reaches `CameraAttributes` |
| 7 | Floor lamps | Done, already right | One OmniLight3D each; night screenshot shows even pools |
| 8 | Grass | Done, fixed | Wild grass grew through the example house's floor where it passes your land |
| 9 | Plot hidden on walks | Done, already right | Shader values off on a walk and back after |

Also fixed: pressing G (grid lines) before it had ever been set raised a script error.

Tested: review by a separate agent (1 High, 1 Med fixed; 1 Low logged in bugs.md), then break-it: 12 quick undo/redo of the example house, G pressed 21 times, three window sizes, a wide window split by an upstairs wall. Replanting grass under a house past your land adds about 0.3 s on the background thread.
