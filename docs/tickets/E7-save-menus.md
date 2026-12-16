# E7 — Save, menus and settings

---

### [701] Save and load houses
- Spec: 4.9 · Depends on: 313, 501
- Why: You need to keep your houses.
- Details:
  - `HouseData` serializes to versioned JSON in `user://houses/`. Thumbnail PNG per save. Ctrl+S saves; load list shows name, date, thumbnail, with rename/delete.
  - Save version number so old saves can be migrated later.
- Acceptance criteria:
  - [ ] Save, quit, load restores the house exactly (rooms, walls, objects, styles, both floors)
  - [ ] Load list shows thumbnails
- Notes:

### [702] Main menu and mode select
- Spec: 3 · Depends on: 701
- Why: Entry point for Free Build and Client Mode.
- Details:
  - Menu: Free Build (new / load), Client Mode, Settings, Quit. Pause menu in game: resume, save, settings, main menu.
  - The shortcuts panel (301) can be opened from the pause menu.
- Acceptance criteria:
  - [ ] Can start either mode from the menu and return to it
  - [ ] Shortcuts panel opens from the pause menu
- Notes:

### [703] Settings: graphics, audio, controls
- Spec: 4.10, 6 · Depends on: 702, 604
- Why: Lets the game run well and sound right on any PC.
- Details:
  - Graphics: Low / Medium / High presets (shadow quality, SSAO, reflections, MSAA), VSync. Audio: music, effects, UI sliders. Controls: view and rebind keys.
  - Saved to `user://settings.cfg`.
- Acceptance criteria:
  - [ ] Settings apply live and persist after restart
  - [ ] Rebinding a key updates the shortcuts panel
- Notes:
