# T3 Save system

## Goal
Quit at any moment, start again, and everything is where you left it.

## Root cause
Only money, XP, stars, purchases, land and client job houses were written by themselves. The My Home house was kept only if saved by hand into "My houses", and the job in hand, the view, the time of day and the walk were not kept at all.

## Sub-items and acceptance criteria
1. Save on quit: window close (NOTIFICATION_WM_CLOSE_REQUEST with auto_accept_quit off) and the menu's Quit.
2. Timer autosave, with the interval in Settings.
3. Manual save: Ctrl+S, and a button in the menu.
4. Exact walking position, rotation, floor and skateboard come back.
5. Current vehicle and owned vehicles (position, paint, tuning). Vehicles arrive in T5; the file has a place for them.
6. NPC states and conversations. Characters arrive in T6; the file has a place for them.
7. Client job in hand and finished houses come back.
8. All builds come back, including My Home while a job is on.
9. Money, level and time of day come back.
10. Versioned format with migration from old saves; a damaged or newer file is never overwritten silently.
11. Test: quit mid-build, mid-job and mid-walk; reload matches.

## Plan
- `scripts/client/save_game.gd` writes `user://save.json` (temporary file first, the last good one kept as `.bak`).
- `progress.cfg`, "My houses" and job houses stay as they are, so old saves keep working.
- A "Continue" button on the start menu puts you back where you were, including on a walk.
- Not kept: undo history, open doors, the record playing.

## Test plan
Harness: run 1 builds, walks and closes the window; run 2 loads and compares. Same for a job in hand. Then damaged, newer and old files.

## Results
Tested in the running game, each step a fresh start of it, in a throwaway user folder.

| # | Sub-item | Result |
|---|----------|--------|
| 1 | Save on quit | Done. Window close notification and the menu Quit. If the save fails, the game says so and waits for a second Quit. |
| 2 | Autosave | Done. Off, 1, 2, 5 or 10 minutes under Settings, Misc. Default 2. Tested with a few seconds. |
| 3 | Manual save | Done. Ctrl+S, and "Save game" in the menu. In a client job Ctrl+S saves the game and leaves "My houses" alone. |
| 4 | Exact walk position | Done: position, floor, height, look direction and skateboard matched to the number. |
| 5 | Vehicles | Skipped until T5: there are none. The file has a place for them. |
| 6 | NPCs and conversations | Skipped until T6: there are none. The file has a place for them. |
| 7 | Client job and finished houses | Done, for listed and made-up clients. A job that cannot be opened has its house kept in "My houses". |
| 8 | All builds | Done, including My Home while a job is on. |
| 9 | Money, level, time of day | Money, level and land are written as they change, as before. Time of day, view and floor are now kept. |
| 10 | Versions and damage | Done. A damaged file is set aside and the one before it used. A newer game's file is left alone. Old saves are read as before. |
| 11 | Quit mid-build, mid-job, mid-walk | Done. Mid-drive and mid-conversation wait for T5 and T6. |

Not kept: undo history, open doors, the record playing.

Review: four High and four Medium, all fixed. Lows fixed too, except that the timelapse after a reload covers only the building since then (BUG-008). Break-it also showed the side panel appearing over the pause menu, which predates this ticket; fixed.
