# cosmos-missions

Mission scripts for **Artemis Cosmos** (a variant of Artemis Spaceship Bridge Simulator), built on the **sbs_utils** framework.

## Do not guess at MAST/mission content — CRITICAL

Never write `story.mast`, `story.json`, or `description.yaml` content from memory, from a doc-summary tool's paraphrase, or from what "seems right" by analogy to other frameworks. This install ships real, working, currently-listed missions at `C:\Games\Cosmos\data\missions\` — **`SecretMeeting\`, `WalkTheLine\`, and `LegendaryMissions\`** are full source, not compiled — plus a `model-description_file.yaml.txt` template. Before writing or fixing any mission file:

1. **Grep/read the real files first.** e.g. `Grep` for a function name (`spawn_players`, `game_end_condition_add`, `prefab_fleet_raider`, ...) across `data/missions/WalkTheLine/story.mast` or `SecretMeeting/story.mast` to see exactly how it's really called, with what arguments, in what surrounding structure — not the doc site's summary of it.
2. **Copy real structure, don't reconstruct it from a description.** `story.json`'s `mastlib` list, the `@map/label "Title"` line format, the `metadata:` fenced-yaml block, side setup, media labels — all of it should be based on an actual working file, adapted, not rebuilt from a paraphrase.
3. **The docs site (fetched via WebFetch) has already been shown to be unreliable here** — it produced a `description.yaml` key that doesn't exist (`Visible` + `Mission Name` instead of the real `Visible Mission Name`) and caused a server crash. Treat anything pulled from that site as a lead to verify against the real local mission files, not as ground truth on its own.
4. **When something doesn't work, don't theorize — diff against a working example.** The fastest way to find what's wrong with a mission file is almost always to compare it line-by-line against `SecretMeeting` or `WalkTheLine`'s equivalent file, not to guess what might be different.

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
    "sbslib": ["artemis-sbs.sbs_utils.v1.3.0.sbslib"]
}
```
This bare form only works if `story.mast` uses nothing but core sbs_utils. In practice, most useful mission-building blocks — `spawn_players`, `docking_standard_player_station`, `prefab_fleet_raider`, and most other prefabs — live in the **LegendaryMissions mastlib add-ons**, not bare sbs_utils, and calling them without declaring the right `mastlib` entries will fail. `SecretMeeting`/`WalkTheLine`'s real `story.json` (see `C:\Games\Cosmos\data\missions\WalkTheLine\story.json`) declares ~18 `mastlib` entries plus a `resources.media` block — copy that real list rather than guessing which subset you need.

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

## `description.yaml` can crash the server natively — CRITICAL

`description.yaml` is read by Cosmos's native mission-browser code (not the Python/sbs_utils layer), and that reader is fragile: a bad file **crashes the server outright** (native access violation, `0xc0000005`, on server launch — not a catchable Python error, no log entry, nothing in `debug.log`) as soon as the file is present in `data/missions/`, even before the mission is selected.

Confirmed via bisection on `Basic Combat`, one variable at a time:
- **Field length matters.** A `Description:` value of ~90-103 characters crashed the server reliably (both with and without hyphens in the text, ruling out a specific character). A ~46-61 character value (matching `SecretMeeting`/`WalkTheLine`'s real files) worked. **Keep `description.yaml` field values close to the length used in the real, shipped missions** — don't assume there's headroom.
- **Line endings were NOT actually confirmed as a cause** — an earlier fix attempt changed both content and line endings at once (a methodology mistake: two variables, one test), which produced a false-positive "CRLF fixed it" conclusion. A later isolated test (our real content, CRLF, correct `Visible Mission Name` key) still crashed, disproving CRLF alone as sufficient. CRLF is still used throughout this repo (`.gitattributes` enforces it) because every real shipped mission file uses it and there's no reason to deviate, but treat it as a "match the working examples" convention, not a proven crash fix on its own.

When authoring or editing `description.yaml`, diff it against `data/missions/SecretMeeting/description.yaml` or `WalkTheLine/description.yaml` (real, currently-working files) rather than assuming a value is safe.

## Open item — `sbs` CLI install

Cosmos is installed locally, but the `sbs` CLI (`sbs create`, `sbs debug`, `sbs lint`, `sbs doctor`) is not set up yet. The docs site references it heavily but the pages fetched during setup (`tooling/`, `tooling/cli/`, `home/contributing/`) didn't surface an explicit pip install command — worth checking https://artemis-sbs.github.io/sbs_utils/tooling/cli/ directly in a browser (may need JS) or the sbs_utils GitHub releases/discussions for the actual install step. Once installed, `sbs doctor` verifies the setup (tools, libraries, mission health).
