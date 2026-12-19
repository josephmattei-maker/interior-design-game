# T1b Audit: UI, menus, build tools

## Goal
Check every UI item from the last big update in the running game, and fix what fails.

## Sub-items and acceptance criteria
1. Deleting a graphics preset asks in a ConfirmationDialog. Cancel and Esc keep the preset; OK deletes it.
2. Dark Trim is gone from the item list.
3. Esc on a walk opens the menu, which has "Keep walking" and "Back to building".
4. There is no rotate slider anywhere.
5. Every popup is centred and arrives with a short Tween fade-up: menu, settings, shop, shortcuts, buy-plot prompt, job result, letter, parcel, music menu, delete confirm.
6. Right click does not end land buying (the right button moves the view). Esc and Done do.
7. Free build is called "My Home" everywhere the player can read it.
8. Career screen shows playtime, completed clients and level.
9. Menu and side panel fade with short Tweens.
10. Right panel has no title and four tabs: Structure, Furniture, Outdoor, Colors.
11. Arch Wall is not offered.
12. Plants are under Furniture.
13. Shift-drag draws a box that selects several objects.

## Root causes found by reading the code
- 1: `presets_page.gd` showed a second "Confirm delete" button instead of a dialog.
- 5: `UiFade` only fades alpha, and the buy-plot prompt, job result and walk popups did not use it.
- 7: two strings in `misc_page.gd` and `saves_panel.gd` still said "free build".

## Plan
- `UiFade.pop` / `UiFade.rise`: move with `Control.offset_transform_position`, which containers do not override.
- Use them for every popup above.
- ConfirmationDialog for preset delete.
- Fix the two strings.

## Test plan
Harness script on the real main scene at 1920x1080 in a throwaway user folder: drive each sub-item with input events, take screenshots, sample positions mid-tween.

## Results
Checked in the running game at 1920x1080 on the RX 590.

| # | Sub-item | Result |
|---|----------|--------|
| 1 | Preset delete confirm | Fixed. Cancel and Esc keep the preset, Delete removes it, also from the pause menu. |
| 2 | Dark Trim removed | Already done: no such item. |
| 3 | Esc on a walk | Already worked: Keep walking, Back to building, Settings, Quit. |
| 4 | Rotate slider | Already done: none on screen. |
| 5 | Popups fade up | Fixed: menu, settings, shop, shortcuts, buy-plot prompt, job result, letter, parcel, music menu. The delete dialog moves up but cannot fade, as a Window has no transparency setting. |
| 6 | Right click while buying land | Already worked: click and drag keep the mode; Esc closes the prompt, then the mode. |
| 7 | My Home | Fixed in two messages and the menu button. |
| 8 | Career screen | Already worked. |
| 9 | Menu and side panel fades | Already worked. |
| 10 | Right panel | Already done: four tabs, only a category heading with its count. |
| 11 | Arch Wall | Already done: retired, so old saves still load. |
| 12 | Plants under Furniture | Already done. |
| 13 | Shift-drag | Already worked: a box round three chairs selected all three. |

Note on the shift-drag test: the pointer was set directly, because a test window cannot move the real mouse.

Review: one High (job result off centre), one Medium (letter flicker) and one Low (buy prompt blinking) fixed. Break-it playtest: Esc stopped working on the delete dialog after a click behind it, fixed.
