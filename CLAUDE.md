# cosmos-missions

Mission scripts for **Artemis Cosmos** (a variant of Artemis Spaceship Bridge Simulator), built on the **sbs_utils** framework.

Full reference docs: https://artemis-sbs.github.io/sbs_utils/ — don't re-read the whole site each session; the summary below covers what's needed for day-to-day mission work. Fetch a specific sub-page only when a task needs detail this file doesn't have (e.g. GUI layout, AI brain trees, AMD map format, quests, turrets — see the site nav for the full topic list under "Build a Mission" and "Learn MAST").

## What sbs_utils is

A Python + MAST mission-scripting framework for Cosmos. Missions are event-driven: world config, NPCs/factions, player ships, story/dialogue, GUI, AI behavior, damage/items — all authored per-mission and loaded by the game at runtime.

## The MAST language

MAST ("Multiple Agent Story Telling") is a screenplay-like language that embeds Python expressions, used for mission logic (`story.mast`). It's designed for engines that can't block: instead of freezing gameplay, a MAST script **yields control back to the engine and resumes later** on `await`.

- `== label ==` — organizes code into sections. Falls through to the next label unless redirected with `jump` or `->`.
- Top-level code becomes the implicit `main` label.
- `await` — suspends until a condition is met (timer, player input, signal), then resumes on the next line, without freezing the sim.
- **Tasks** — independent concurrent story threads. `task_schedule()` starts one; `await task_schedule()` waits for it to finish.
- **Variables** are task-scoped by default. `shared` makes a variable global; `default` initializes only if not already set.
- **Route labels** (prefixed `//`) fire automatically when engine events match — used for comms, science, GUI, signals, lifetime, maps (see `mast/routes/*` on the docs site).
- **PyMAST** is a pure-Python equivalent (decorators + `yield`) for anyone who'd rather not write MAST syntax directly — same execution model underneath.

Minimal example:
```
== start ==
    log("Hello, world")
    await delay_sim(5)
    log("Goodbye")
```

## Anatomy of a mission (`story.mast`)

Every mission's `story.mast` follows the same shape, top to bottom:

1. **Shared state** — mission-wide variables, declared once, run first, server-only.
2. **Lifeforms (NPCs)** — characters (admirals, crew) used for comms/dialogue and faces.
3. **Sides** — factions and their diplomacy, e.g. `tsn = await prefab_spawn(prefab_side_generic, data={"key":"tsn", "name":"TSN", "color":"#07F"})`.
4. **Media** — `@media/music` and `@media/skybox` labels; these execute, so they come after shared data.
5. **`@map/` label** — the actual playable scenario (server-only). Holds `metadata` for setup options, builds the world, spawns players, runs the game loop, checks win/lose conditions. A mission can define multiple `@map/` labels (selectable scenarios).
6. **Helper labels** — reusable tasks (spawning waves, sending messages, recurring events).

Large missions keep `story.mast` nearly empty and move maps into a module folder (`maps/__init__.mast` importing the rest) to stay organized.

## Required files per mission

```
missions/<MissionName>/
├── script.py         # required — Cosmos entry point (boilerplate, rarely changes)
├── story.mast         # required — mission logic (see anatomy above)
├── story.json          # required — declares which sbs_utils library version(s) to load
├── description.yaml   # required — name/category/description for the in-game mission browser
├── settings.yaml       # optional — difficulty / player-facing settings
└── media/               # optional — images, skyboxes, music
```

`script.py` boilerplate:
```python
import sbslibs
from sbs_utils.handlerhooks import *
from sbs_utils.gui import Gui
from sbs_utils.mast.maststorypage import StoryPage

class MyStoryPage(StoryPage):
    story_file = "story.mast"

Gui.server_start_page_class(MyStoryPage)
Gui.client_start_page_class(MyStoryPage)
```

`story.json`:
```json
{
    "sbslib": ["artemis-sbs.sbs_utils.v1.4.0.sbslib"]
}
```

`description.yaml`:
```yaml
format version: 1

Category: Standard
Category Priority: C
Visible Mission Name: My Mission
Description: A short description.
Keywords: some, tags
```
`Visible Mission Name` is a single key — not a bare `Visible` flag plus a separate `Mission Name` key. Confirmed against this install's own `data/missions/model-description_file.yaml.txt` template and working missions (`SecretMeeting`, `WalkTheLine`) after `Basic Combat`'s first version (using the wrong two-key form) silently failed to appear in the mission browser at all — the malformed YAML made the loader skip the mission entirely, with no `mast.compile.log`/`mast.runtime.log` ever generated for it.

## The sbs_utils library itself

Not a pip package — it ships as a versioned `.sbslib` binary asset (e.g. `artemis-sbs.sbs_utils.v1.4.0.sbslib`), loaded at runtime per the mission's `story.json`. Missions don't bundle it; it lives in a `__lib__/` folder that sits next to the Cosmos `missions/` folder and is shared across all missions. Get it via `sbs fetch`, via `sbs create` (which pulls what a new mission needs automatically), or manually from https://github.com/artemis-sbs/sbs_utils/releases.

## The `sbs` CLI

Not installed on this machine yet — see the open question below. Once available:

- `sbs create MyMission` — scaffold a new mission folder with all required files.
- `sbs templates` — list starter templates for different baseline configs.
- `sbs fetch` — download missions and required libraries.
- `sbs debug MyMission --map 0` — run a mission outside Cosmos for local testing. Browser GUI mode (default, `http://localhost:8765/`, 3D cinematic + 2D radar) or `--no-gui` headless mode for CI, with `--test` (duration), `--seed` (reproducibility), `--exercise` (console interaction), `--junit` (CI reports). Uses a mock engine that approximates Cosmos behavior — not an exact reimplementation.
- `sbs lint .` — validate mission files, catching typos/structural errors (bad headings, unclosed fences, dangling references) that would otherwise fail silently.

Custom Python code can also be unit-tested via the `cosmos_dev.mock` API with standard `unittest` discovery.

## Repo layout and workflow (decided)

This repo is a **separate source checkout**, not the live Cosmos `missions/` folder. Author missions under `missions/<MissionName>/` here, then deploy to the local game install for testing.

- `missions/<MissionName>/` — one folder per mission, per the required-files layout above.
- Local Cosmos install: `C:\Games\Cosmos\data\missions` (configured in `deploy.config.json`, gitignored — machine-specific).
- `scripts/deploy.ps1` — primary sync tool. Mirrors each mission folder into the Cosmos install via `robocopy /MIR` (so files deleted here are also removed there).
  ```powershell
  ./scripts/deploy.ps1                    # sync all missions
  ./scripts/deploy.ps1 -Mission MyMission # sync one mission
  ./scripts/deploy.ps1 -WhatIf            # preview without copying
  ```
- `scripts/deploy.py` — equivalent one-way copy, cross-platform fallback if not on Windows/PowerShell.
  ```
  python scripts/deploy.py MyMission   # one mission
  python scripts/deploy.py             # all missions
  ```
- The `.sbslib` library file itself is **not** stored in this repo — it lives in the Cosmos install's own `__lib__/` folder, shared across all missions there.

## Line endings matter — CRITICAL

`description.yaml` is read by Cosmos's native mission-browser code (not the Python/sbs_utils layer), and that parser appears to require **CRLF** line endings. A `description.yaml` with plain LF endings **crashes the server outright** (native access violation, `0xc0000005`, on server launch — not a catchable Python error, no log entry, nothing in `debug.log`) as soon as the file is present in `data/missions/`, even before the mission is selected. This is confirmed via bisection: an otherwise byte-identical file with LF endings crashed the server every time; the same content with CRLF launched fine.

Root cause: files written by an editor/tool (including Claude Code's own file-writing tools) default to LF, and this repo's working tree only gets converted to CRLF on an actual `git checkout` — direct writes bypass that. A `.gitattributes` (`* text=auto eol=crlf`) is in place so a fresh checkout normalizes correctly, but if you or Claude Code edit a mission file in place afterward, **verify it's still CRLF before deploying** (`file path/to/file` on the file — should say "with CRLF line terminators", not plain "ASCII text"). This has only been confirmed to crash for `description.yaml` specifically; `script.py`/`story.json`/`story.mast` are consumed by Python (which tolerates either), but they're kept CRLF too for consistency and because it's untested whether any of them are read by native code before Python takes over.

## Open item — `sbs` CLI install

Cosmos is installed locally, but the `sbs` CLI (`sbs create`, `sbs debug`, `sbs lint`, `sbs doctor`) is not set up yet. The docs site references it heavily but the pages fetched during setup (`tooling/`, `tooling/cli/`, `home/contributing/`) didn't surface an explicit pip install command — worth checking https://artemis-sbs.github.io/sbs_utils/tooling/cli/ directly in a browser (may need JS) or the sbs_utils GitHub releases/discussions for the actual install step. Once installed, `sbs doctor` verifies the setup (tools, libraries, mission health).
