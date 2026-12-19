# CLAUDE.md: project rules for Claude

Each new session: read this file, `docs/ROADMAP.md` and `docs/bugs.md`, then continue the first incomplete ticket.

## Project
- **Name:** Interior Design Game (working title)
- **Engine:** Godot 4 (4.8), GDScript, Forward+ on D3D12
- **Pitch:** drive around a sprawling town, meet clients, build and furnish their houses, grow your money, vehicles and portfolio.

## Art direction
- Keep the CURRENT stylized look, beefed up: clean low-poly, soft gradient skies, chunky stylized pines, power poles and lines, warm sunsets, readable colours.
- Reference images (`docs/refs/`, local only, never committed) are for style and shape only.
- All assets are original: no copied characters, buildings, signs, logos, brand badges or names.

## Hardware target
- Ryzen 5 2600X, RX 590 8 GB, 32 GB RAM, Windows 11, 1080p. **60 fps at the High preset.**

## Working rules (every ticket)
- One ticket at a time, in the order of `docs/ROADMAP.md`. Write the ticket into `docs/tickets/` first: goal, every sub-item, acceptance criteria, test plan.
- Before coding, read the relevant code and scenes; state root cause and plan.
- Verify IN GAME, not just headless: screenshots per sub-item; noon, sunset and night where lighting matters; Godot profiler and Monitors for performance.
- End each ticket with a checklist of EVERY sub-item: Done (proof), Tested, or Skipped (reason). Never summarise as "bug fixes".
- Commit per ticket, update `docs/architecture.md` (manual and journal), report, move on. Stop only at a STOP gate.
- After each ticket, start one REVIEWER subagent and wait for it (never in parallel). Give it only this file (art direction, rules, performance target), the ticket and the diff. It hunts bugs, edge cases, performance issues and claims the code does not back up, and rates each High, Med or Low.
- Then a BREAK-IT playtest scoped to the ticket: spam clicks, window resize, Esc mid-action, walking into corners and geometry, overlapping placements, save and load mid-change, max settings; for vehicles: ramming, flipping, exiting at speed. Screenshot anything found.
- Fix High and Med, log Low in `docs/bugs.md`. At most 2 review and fix rounds per ticket.
- State lives in the repo docs, not in chat.
- Nothing rushed; polished over fast. Exact Godot class and property names; no unneeded systems.

## Where things are
- `docs/ROADMAP.md`: the current plan and its status. It replaces the old board for new work.
- `docs/tickets/`: one file per ticket (`T1a-...md`); `E*.md` are the earlier epics.
- `docs/bugs.md`: bug log. Claude moves bugs up to Review; only Joseph moves them to Done.
- `docs/architecture.md`: the manual and ticket journal, written in plain language for Joseph.
- `docs/spec.md`: the original design and Joseph's decisions. Where it disagrees with the roadmap, the roadmap wins.
- `docs/backlog.md`: the earlier board.

## Environment
- Repo: `C:\Users\josep\interior-design-game` (public on GitHub). Never create a new Godot project.
- Godot: `D:\GODOT\Godot_v4.8-stable_win64.exe`.
- Blender 5.3: `C:\Program Files\Blender Foundation\Blender 5.3\blender.exe`, headless. Claude makes all 3D models here.
- Joseph often has the editor or game open. Test runs use a throwaway user folder (`APPDATA` override) and never touch his saves or settings. An editor left open can save stale scripts over newer ones: check `git status` first and ask him to reload.

## Code rules
- One responsibility per script, clear names, no dead code. Static typing. A short comment at the top of each script.
- Folders: `scenes/`, `scripts/`, `data/`, `assets/`, `docs/`.
- Data (`HouseData`) is separate from visuals (`HouseView`). Every build edit goes through a command so undo and redo work.
- Tunable numbers live in `data/` resources or exported vars.
- Signals between systems; no reaching into other nodes' children.
- The F1 shortcuts panel lists every current shortcut.
- No outside art, models, textures, sounds or fonts without a licence that allows it, recorded in `docs/references/credits.md`.
- Stage only the files you changed; never `git add -A`. Push after each commit.
