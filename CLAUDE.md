# CLAUDE.md — Project rules for Claude

Read this first, every session. Keep it short; details live in `docs/`.

## Project
- **Name:** Interior Design Game (working title)
- **Engine:** Godot 4.x, GDScript, Forward+ renderer, realistic 3D
- **One-line pitch:** Isometric house builder: drag rooms onto a grid, furnish and style them, and build for clients on a budget.

## Environment (Joseph's PC)
- **Repo:** `C:\Users\josep\interior-design-game` (GitHub connected). Progress is tracked in its history: one commit per approved ticket.
- **Godot project:** "interior design game", created by Joseph inside/with the repo. Use it; never create a new project. Find `project.godot` first.
- **Blender 5.3.1:** `C:\Program Files\Blender Foundation\Blender 5.3\blender.exe` (headless; not `blender-launcher.exe`). Claude makes all 3D models here.
- **Hardware:** Ryzen 5 2600X, RX 590 8 GB, 32 GB RAM, 1080p. Target 60 fps on Medium graphics.
- **AI model rule:** coding on Sonnet 5.5, design and brainstorming on Opus 5.5. Docs are Markdown, not HTML.

## Where things are
- `docs/spec.md` — the game design. Source of truth for *what* to build.
- `docs/backlog.md` — the kanban board (one line per ticket) and the workflow.
- `docs/tickets/` — one file per epic with the full tickets. Open only the epic you need.
- `docs/spec.md` section 10 lists every decision Joseph made, with dates.
- `docs/architecture.md` — the manual. How the code fits together and how to change it by hand.
- `docs/references/` — reference images and `credits.md` for any outside assets.

## How to work
1. Take the top ticket in **To do** (or the one Joseph names). Move its line to **Doing**.
2. Read the ticket in its epic file, and only the code files it needs (use `docs/architecture.md` to find them).
3. Build it. Meet every acceptance criterion.
4. Update `docs/architecture.md`: the system sections, signal map and tunable values, plus a new **Ticket journal** entry (section 8) written in plain language for Joseph: what you did, why, how it works, files, how to test, how to change it by hand. Fill in the ticket's Notes with a short version.
5. Move the line to **Review**.
6. Commit automatically when it makes sense (Joseph's rule, 2026-12-17; no approval needed): commit everything for the ticket (code, scenes, assets, the architecture.md journal entry, the board and ticket files) in one commit whose message starts with `[ID]`, push to the repo, then move it to **Done** (a second small commit for the board is fine). Only Joseph moves a ticket to **Done**. Stage only the files you changed, never `git add -A`. The repo history is the record of progress.
- If a ticket is too big, propose a split and wait for Joseph's OK before building.

**One chat per ticket group.** The groups are the epics (E0 to E8). When Joseph approves the last ticket of an epic and calls for the next ticket, commit and push as usual, make sure the board and journal are fully up to date, then ask the coordinator for a new chat for the next epic instead of starting it in the old one.

One ticket at a time. No parallel agents (saves credits). Coding uses Sonnet; design and brainstorming use Opus.

## Code rules
- Very organized code: one responsibility per script, clear names, no dead code.
- Folders: `scenes/`, `scripts/`, `data/`, `assets/`, `docs/`.
- Data (`HouseData`) is separate from visuals (`HouseView`). Every edit goes through a command so undo/redo works.
- Tunable numbers (sizes, speeds, prices, animation times) live in `data/` resources or exported vars, never hard-coded in logic.
- Use signals to talk between systems; avoid reaching into other nodes' children.
- Static typing in GDScript. Short comment at the top of each script saying what it is for.
- Performance target: 60 fps at 1080p on an RX 590 (Medium graphics).

## Don't
- Don't finish a ticket that adds or changes UI (including the side panel) unless the shortcuts panel (ticket 301, F1) is still reachable and lists every current shortcut. Add new shortcuts to it in the same ticket.
- Don't change `docs/spec.md` without asking Joseph.
- Don't add features that aren't on a ticket. Suggest a new ticket instead.
- Models are made by Claude in Blender (see ticket 600 and `assets/blender/`). Don't add outside art, models, textures or sounds without Joseph approving the source and license.
