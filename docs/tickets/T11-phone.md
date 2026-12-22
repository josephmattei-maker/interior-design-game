# T11 Phone, minimap and UI polish

Reference: `docs/refs/phone/phone_ui.jpg` (layout and style only: a rounded dark phone, coloured rounded-square app icons with labels, a status bar with the time). Our own apps and icons.

## Goal
A phone you pull up on foot or in a vehicle, with the things you need out in town; a minimap that can show a waypoint. T11b (start screen and one UI theme) follows as its own step.

## Plan
- **Phone:** Tab opens it (walk only, rebindable). It slides up from the bottom with a tween and slides down again; Esc steps back from an app, then puts it away; a click beside it puts it away. The town carries on behind it unless a setting says it waits.
- **Apps:**
  - Messages: what clients said when they rated a house, kept in the save.
  - Jobs: clients with a house to build (budget, brief, your best stars, distance and direction), a waypoint button for each, and the checklist of the job in progress.
  - Portfolio: the page already in the career menu.
  - Bank: balance and the last 40 things that came in and went out.
  - Map: the whole town from above with home, clients, shops, garage, vehicles and you; click to set a waypoint.
  - Garage: each car and bicycle with where it is, a waypoint button and Call to me for a fee ($10 bicycle, $25 hatchback), which brings it to the nearest road.
  - Camera: clears the screen; click or Enter saves a picture to Pictures, Esc leaves.
  - Settings: the town clock, "the town waits while the phone is open", and a shortcut to the game's settings.
- **Minimap:** the waypoint shows on it with a dashed line towards it and the distance, and as a marker in the street. It clears itself within 6 m.

## Acceptance
- Tab slides the phone up on foot and in a car, the clock shows town time, Esc and the click beside it put it away.
- Every app opens and goes back; nothing shows when there is nothing to show.
- A waypoint set from Jobs, Garage or Map shows on the minimap and in the street and clears on arrival.
- Call to me takes the fee and brings the vehicle; it never goes in a house.
- Money in and out appears in the bank; messages appear after a rating; both survive a save and reload.
- Photos land in Pictures.

## Not in this step
Route lines that follow the streets (the line is straight), accept and decline from the phone (a job is still taken at the client's door, where the fee is agreed), photos going into the portfolio and replays, T11b.

## Results
(see below)

## Results
Tested in game with an isolated profile: every app opens, Esc steps back, the map sets a waypoint that shows on the minimap, Call to me charges $25 and parks the car at the road, the camera hides the screen and saves a picture, the phone opens while driving, and the driving, save and garage regression still passes. Review: no High; fixed no map or waypoint at a job site, camera hiding toasts and 3D markers, camera blocking use and skateboard keys, wheel and middle click closing the phone, release event for the photo action.
Not done: the route line is straight, not along streets; jobs are still accepted at the door; photos do not feed the portfolio or replays yet; the phone does not pause a moving vehicle differently from other menus (it stops while the phone is up).
