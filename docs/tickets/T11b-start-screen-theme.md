# T11b Start screen and UI theme

Reference: the start-screen ref (layout and mood only).

## Done
- Montserrat (SIL Open Font Licence, `assets/fonts/OFL-Montserrat.txt`) is the theme's default font, so every panel, the phone and the HUD use it. Headings and titles use spaced variations of it (`font_caps`, `font_wide` in `data/ui_theme.tres`).
- One warm orange accent replaces the blue everywhere in the theme (and the item tiles).
- Start screen (`scripts/ui/main_menu.gd`): a low, wide hilltop view of the town under the sky and mountains (`CameraRig.vista`) that sways slowly; the building panels step away; a dark ramp on the right; title and menu in spaced capitals on the right. Menu: Continue (highlighted), My Home, New Game, Load Game, Portfolio, Replays, Career, Settings, Quit. Hover turns amber and slides the item. New theme types `Menu`, `MenuMain`, `MenuTitle`, `MenuCaption`.
- New Game is a page of its own: it erases money, stars, land, messages and replays (`reset_account`) and leaves your house and saved houses. Load Game lists the saved houses (scrolls) and opens one.
- Settings opened from the start screen come back to the start screen. Esc on a sub-page goes back to the first page.
- The camera view from the save file is kept while the vista shows and comes back when it ends.

## Review (independent)
No High. Fixed: Settings dropped the start screen; Load Game had no scroll and Esc did nothing there; New Game wording; WASD and drag panned the vista camera; panels the game hid meanwhile were re-shown. Not fixed (Low): the build panels are hidden one by one and brought back, so a panel the game would have hidden itself during the start screen could reappear; Load Game replaces the free house like My Home does.

## Not done
- Panels keep their light cards; the theme is not dark everywhere, and body text is not in capitals (kept readable).
- A few sizes and colours are still written in code (phone icons, item tile accent).
