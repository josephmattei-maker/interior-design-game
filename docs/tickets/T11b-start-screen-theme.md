# T11b Start screen and UI theme

Reference: the start-screen ref (layout and mood only).

## Done
- Montserrat (SIL Open Font Licence, `assets/fonts/OFL-Montserrat.txt`) is the theme's default font, so every panel, the phone and the HUD use it. Headings and titles use spaced variations of it (`font_caps`, `font_wide` in `data/ui_theme.tres`).
- One warm orange accent replaces the blue everywhere in the theme (and the item tiles).
- Start screen (`scripts/ui/main_menu.gd`): the building panels step away, the camera slowly circles the starter home (`CameraRig.drift`), a dark ramp on the right, and the title and menu stacked on the right in spaced capitals. Plain text buttons with new theme types `Menu`, `MenuMain` (the highlighted first choice), `MenuTitle`, `MenuCaption`. Hover turns amber and slides the item a little. Other pages (Career, Replays, pause menu) keep the centred card.

## Not done
- The start screen shows the build-mode view of the home, not a hilltop shot of the town with sky and mountains.
- The menu items are the existing ones (My Home, Portfolio, Replays, Career, Settings, Quit); there is no separate New Game or Load Game page.
- Panels keep their light cards; the theme is not dark everywhere, and ordinary body text is not in capitals (kept readable).
- Some labels still set sizes in code, and a few colours are still written in code (for example the phone icons and the item tile accent).
