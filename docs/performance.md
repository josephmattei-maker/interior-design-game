# Performance pass, 2026-12-18

Your PC: RX 590, Ryzen 5 2600X, 1080p, 60 Hz. 60 fps means each frame has 16.7 ms.

## Result

| View (example house) | Before | After |
|---|---|---|
| Medium | 19.4 ms (52 fps) | 13.1 ms (76 fps) |
| High | 23.5 ms (43 fps) | 17.2 ms (58 fps) |
| Ultra | 35.2 ms (28 fps) | 17.3 ms (58 fps) |
| Ultra, zoomed all the way out | not measured | 21.3 ms (47 fps) |
| Neighborhood street, Ultra | not measured | 17.1 ms (58 fps) |
| Epic | not measured | 33 ms (30 fps) |

Measured at 1920×1080 with the Godot editor open in the background and no frame limit. It is
close to 60 on High and Ultra, not a locked 60. Zoomed far out it still dips.

**Do this once:** close and reopen the Godot editor, then press **Ultra** (or High) in the game's
graphics settings. Your saved settings are Custom (close to Epic) with a **frame rate limit of
10 fps**, and they do not change until you pick a preset.

## 1. What was slowing it down

The processor was fine (about 2 ms a frame). The graphics card was the limit.

1. **Plants drawn when you could not see them.** Each kind of grass, bush and tree was one
   map-wide batch, so every one of them was drawn every frame, again for the shadows: about
   11 million triangles. This was the biggest cost.
2. **Soft shadows on Ultra.** The largest shadow map (8192) with the widest blur cost about 7 ms.
3. **4x edge smoothing plus SMAA on Ultra**, about 1.5 ms for very little.
4. **The D3D12 graphics driver**, 1 to 2 ms slower than Vulkan on your card.
5. **A small stutter while turning the camera:** the game checked every wall again on every frame
   of a turn.

## 2. What changed in the code

- `scripts/lot/foliage.gd` has one `plant` function that splits plants into 32 m squares, so
  squares out of view are skipped. `scenery.gd`, `plot_trees.gd` and `street.gd` use it. The same
  plants stand in the same places. Triangles went from about 11.4 million to 2.7 million.
- `project.godot` used Vulkan on Windows. **Changed back on 2026-12-18:** with 8x edge smoothing
  plus bounced light, Vulkan drew a black background on your card, so it uses D3D12 again.
- `graphics_options.gd`: Ultra now uses 2x edge smoothing (with SMAA), and the same shadow map
  and shadow blur as High. It keeps its bounced light, fog, reflections and corner shading.
- `house_view.gd` and `wall_view_rules.gd`: walls are only rebuilt when a turn changes which
  walls face you.
- `camera_rig.gd` and `neighborhood.gd`: the stiffness slider now works on panning (drag, keys
  and F), as well as turning and zooming.
- A frame rate limit from 10 to 20 now counts as 30, so the slider cannot make the game look broken.

## 3. Godot techniques: what fits and what does not

| Technique | Used? | Why |
|---|---|---|
| Instancing (MultiMesh) | Yes, already, now in squares | This is what lets culling work |
| Shadow cascades | No | The view is narrow and far away, so one shadow map is sharper and cheaper |
| LODs | No new ones | Everything is about the same distance from the camera, so there is little to swap |
| Occlusion culling | No | You look down at the house, so very little hides behind anything |
| Object pooling | No | Nothing is created and destroyed constantly; walls are already reused |

## 4. Trade-offs

- **High looks the same.** Screenshots before and after match.
- **Ultra** has very slightly harder edges and shadow edges. I could not see it side by side.
- **Memory** is about the same. Draw calls went up a little (about 1,360 to 1,540), which your
  processor has plenty of room for.
- **D3D12** is 1 to 2 ms slower than Vulkan was, and does not go black with 8x edge smoothing.
- **Epic** was left alone. It is the "screenshot" setting and will not hold 60 on this card.
- With screen sync set to **V-Sync**, a frame that takes just over 16.7 ms drops to 30 fps.
  **Adaptive** or **Off** avoids that.
