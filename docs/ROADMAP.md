# Roadmap: town, vehicles, clients

Joseph's prompt of 2026-12-18, saved as written. Art direction, working rules and hardware target are also in `CLAUDE.md`. Reference images are in `docs/refs/` (see its README).

## Status
- [x] T0 Setup
- [x] T1a Audit: rendering, physics, controls
- [x] T1b Audit: UI, menus, build tools
- [x] T2 Lighting stability
- [x] T3 Save system
- [x] T4 World: sprawling town
- [ ] T5 Vehicles (STOP after the first vehicle)
  - Done: bicycle, skateboard, red dirt bike, red motorbike, yellow hatchback (Car 1), brown muscle coupe (Car 2). Still open: brown muscle coupe (Car 2), mid-tier cars, supercars.
- [x] T6 Characters (STOP after the first NPC)
- [x] T7 Ambient NPCs and daily routines
- [x] T8 Client loop rework and starter home
- [x] T9 Portfolio, replays and menu
- [x] T10 Shops: furniture, dealership, paint and tuning
- [x] T11 Phone, minimap and UI polish
- [x] T11b Start screen and UI theme
- [x] T12 Economy and progression
- [x] T13 Shadows and performance
- [x] T14 Final playtest

## T1 Audit of last big update
Check each, fix failures.

**T1a (rendering, physics, controls)**
- MSAA 4x/8x black background (MSAA vs screen-space effects / transparent bg)
- Camera zoom locked while over UI (Control mouse_filter / gui focus) and when scrolling
- Simplified CollisionShape3D boxes matching visible height, jumpable (not trimesh)
- Plants have no collision
- Window gap below windows
- Auto exposure setting (CameraAttributes auto_exposure_enabled), default OFF
- Floor lamps spread evenly (OmniLight3D omni_range / attenuation / light_size, not SpotLight3D pairs)
- Dense grass via MultiMeshInstance3D hiding the floor
- Plot hidden / no highlight in walk mode

**T1b (UI, menus, build tools)**
- Graphics preset delete confirm (ConfirmationDialog)
- Dark Trim removed
- Esc in walk opens main menu, plus a Back option
- Rotate slider removed
- Popups centred with a short Tween fade-up
- Right click doesn't exit land buying
- Free Build renamed "My Home"
- Career screen (playtime, completed clients, level)
- Short Tween fades on menu and side panel
- Right panel: no title, 4 tabs Structure / Furniture / Outdoor / Colors
- Arch Wall removed
- Plants under Furniture
- Shift-drag multi-select

## T2 Lighting stability
Rooms go black and light builds up / drains through windows in Dynamic / path traced. Diagnose GI first: SDFGI (cascades, use_occlusion, bounce_feedback, probe bias), VoxelGI or LightmapGI; CameraAttributes exposure; Environment tonemap / ambient / sky contribution; ReflectionProbe interior mode and ambient. Light must be stable: test 10+ minutes in closed and windowed rooms, all times of day.

## T3 Save system
Save on quit (NOTIFICATION_WM_CLOSE_REQUEST, auto_accept_quit off), Timer autosave (interval setting) and manual save. Save EXACT player position/rotation and current vehicle; every owned vehicle's position/paint/tuning; NPC states; client jobs and which houses are done; all builds; money; level; time of day. Versioned save format (ResourceSaver/JSON) with migration from old saves. Test: quit mid-drive, mid-build, mid-conversation; reload matches exactly.

## T4 World: sprawling town
Procedural, seeded road network: gently curved, slightly random streets (Path3D/Curve3D to generated road, sidewalk and curb meshes), intersections, lots along roads, downtown and suburbs, power poles and lines, trees, mountain/city horizon. Performance: visibility ranges / HLOD, OccluderInstance3D, MultiMesh foliage.

## T5 Vehicles [STOP after the first vehicle for approval]
Physics: VehicleBody3D + VehicleWheel3D for cars/motorbikes (engine_force, brake, steering, suspension_stiffness, friction_slip); bikes/skateboard as simpler controllers if VehicleBody is overkill. Gas, brake, reverse, steer, handbrake, enter/exit, 1st/3rd person toggle, flip/reset, collisions with the world. Gas is free. Off-road vs on-road: per-vehicle grip by surface (PhysicsMaterial / surface detection). Off-road vehicles grip better on grass/dirt but are slightly worse on asphalt, and vice versa.

Ladder (prices start low, long progression):
- Bicycle: START vehicle, free (mountain-bike ref)
- Skateboard: must be bought, cheap
- Dirtbike (dirtbike ref; strong off-road)
- Motorbike (sport-bike ref; fast on-road, weak off-road)
- The 3 bikes each have a different default colour.
- Car 1: yellow 70s hatchback, $5k, slowest car
- Car 2: brown muscle coupe, first major upgrade
- Mid tier: the 70s refs (sedans, wagon, van, pickup, SUV, coupes)
- Top tier: the white/red supercar refs

Per vehicle: spec in docs/tickets (real dimensions, sampled hex colours, part list: body, glass, chrome, tires, emissive lights, interior), modelled in Blender matching the ref silhouette/proportions closely, no badges; bevels applied; LOD; side-by-side ref vs render; in-game screenshots noon/sunset/night.

## T6 Characters (NPC pipeline) [STOP after the first NPC for approval]
Original stylized characters in the spirit of the NPC ref: Blender mesh, UV map, texture maps, Armature + weight painting/skinning to .glb to Skeleton3D. AnimationTree (idle, walk, run, knock/open door, talk, gestures), LookAtModifier3D/SkeletonIK3D for head/hands, capsule collision. Variety via swappable heads/hair/clothes/colours.

## T7 Ambient NPCs and daily routines
Pedestrians in town and neighbourhoods: NavigationRegion3D + NavigationAgent3D with avoidance, object pooling, animation LOD. Each NPC (ambient AND clients) has a home and a daily schedule driven by time of day: sleep at home, leave, work/shop/park, lunch, errands, home in the evening. Simple state machine per NPC; data-driven schedule Resources. Off-screen NPCs simulate cheaply (advance along schedule, no physics). Clients answer the door only during their home hours. ONE density variable and a settings slider, designed so time of day can drive it. Save NPC states.

## T8 Client loop rework and starter home
Clients live at houses on the map; job markers on the minimap. Drive/ride there, knock, the NPC walks to and opens the door. Simple Resource-based dialogue with subtitles and response buttons; negotiation (offer, counter, "ask for a fair price", walk away); acceptance depends on budget, client type and portfolio. BUILD ON THE CLIENT'S LOT on site; the finished house stays in the world. Remove the client page from the main menu.

Starter home: the player starts in a tiny 10x10-tile house on a cheap lot with only a bathroom, kitchen and bedroom, cheapest possible items: sleeping bag on the floor, basic toilet, small shower, tiny sink, mini fridge, hot plate, one cheap lamp. Bicycle parked outside. Fully editable like any player build.

## T9 Portfolio, replays and menu
Main menu: client build replays with favorite and delete. A portfolio of 3 chosen works; its score affects deals (impressive work scares cheap clients, attracts wealthy ones and raises what they'll pay). Document the formula.

## T10 Shops: furniture, dealership, paint and tuning
Walk-in furniture shop (remove Shop from the main menu); vehicle dealership for cars and bikes; paint shop (any colour, per vehicle); tuning shop: engine and brake tiers, pricier = faster / better braking. Home garage to store and spawn owned vehicles.

## T11 Phone, minimap and UI polish
Phone UI matching the phone ref (key to pull up, slides up with a Tween; pause-or-not as a setting). Apps:
- Map: fullscreen map with markers (clients, shops, home, vehicles); set a waypoint shown on the minimap with a route line
- Jobs: available clients (budget, brief, location, home hours, rating), accept/decline, active job checklist
- Portfolio: pick the 3 showcase works, see the score and its effect on clients
- Messages: texts from clients (offers, reviews, follow-ups)
- Bank: balance, income/expense log
- Garage: owned vehicles, location, "call to me" for a fee
- Camera: photo mode for builds (feeds portfolio and replays)
- Settings shortcut and clock/time of day

Top-left minimap (SubViewport + orthographic Camera3D). Short Tween fades on all menus, panels, popups and the phone.

## T11b Start screen and UI theme (part of T11)
Start screen in the spirit of the start-screen ref (layout/mood only, no copied logo, name or art): a live 3D shot of OUR world (e.g. the starter home or a hilltop view of the town) under a deep clear blue sky with soft clouds and distant mountains, slow subtle camera drift; menu stacked on the right under our own game title/logo: Continue (highlighted accent colour), New Game, Load Game, Settings, Replays, Quit. Hover = accent colour with a soft fade. Global UI theme (one Godot Theme resource used by ALL UI, including phone, panels, popups, HUD): clean geometric sans-serif in caps with wide letter spacing (open-licence font such as Montserrat or Josefin Sans, bundled), off-white text, warm orange/amber accent for selected/hover, minimal or no button boxes, subtle drop shadow for legibility, consistent sizes and spacing. Replace all hard-coded fonts and colours with the Theme.

## T12 Economy and progression
Long progression: rebalance levels, unlocks, client pay, furniture and vehicle prices, tuning costs, portfolio effect. Simulate the curve; report time-to-each-vehicle.

## T13 Shadows and performance
directional_shadow_max_distance per quality preset (High = default), cast_shadow on all objects, light culling; whole-town fps on High/Ultra while driving fast and with max NPC density.

## T14 Final playtest
Full loop: bike to a client, negotiate, build on site, deliver, buy/tune/paint vehicles, phone apps, save/quit/reload, replays. Final checklist covering T1 to T13.
