# Basic Combat Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Create and deploy the "Basic Combat" mission — a minimal, story-free scenario (player vs. a raider fleet) that proves the author → `deploy.ps1` → Cosmos pipeline works end to end.

**Architecture:** Four static files under `missions/BasicCombat/` following the required-files layout in [CLAUDE.md](../../../CLAUDE.md): `script.py` (unmodified boilerplate), `story.json` (library reference), `description.yaml` (mission-browser metadata), `story.mast` (the actual scenario — sides, player spawn, a raider fleet, win/lose conditions).

**Tech Stack:** sbs_utils v1.3.0 (already present in this install's `data/missions/__lib__/`), MAST scripting language, PowerShell (`scripts/deploy.ps1`) for deployment.

**Important context on confidence:** There is no `sbs` CLI installed on this machine yet (see CLAUDE.md's open item), so there's no offline `sbs lint`/`sbs debug` step to catch MAST mistakes before touching the real game. The `story.mast` content in Task 4 is built from a complete, verbatim example pulled from the sbs_utils docs' "anatomy of a mission" page (using its documented `spawn_players` task, `prefab_fleet_raider` prefab, and `game_end_condition_add`/`destroyed_all` helpers) rather than hand-written guesses — but it has **not** been validated against the actual engine yet. Task 6 (deploy + manual playtest) is the real test here, and per the approved spec, small fixes after that first playtest are expected, not a sign anything went wrong.

---

### Task 1: Mission skeleton and script.py

**Files:**
- Create: `missions/BasicCombat/script.py`

- [ ] **Step 1: Create the mission folder and script.py**

```python
import sbslibs
from sbs_utils.handlerhooks import *
from sbs_utils.gui import Gui
from sbs_utils.mast.maststorypage import StoryPage

class BasicCombatStoryPage(StoryPage):
    story_file = "story.mast"

Gui.server_start_page_class(BasicCombatStoryPage)
Gui.client_start_page_class(BasicCombatStoryPage)
```

- [ ] **Step 2: Verify the file was created correctly**

Run: `cat missions/BasicCombat/script.py`
Expected: prints the exact content above, no typos in `StoryPage`/`Gui` names.

- [ ] **Step 3: Commit**

```bash
git add missions/BasicCombat/script.py
git commit -m "Add Basic Combat mission: script.py boilerplate"
```

---

### Task 2: story.json (library reference)

**Files:**
- Create: `missions/BasicCombat/story.json`

- [ ] **Step 1: Create story.json**

```json
{
    "sbslib": ["artemis-sbs.sbs_utils.v1.3.0.sbslib"]
}
```

- [ ] **Step 2: Verify it's valid JSON and matches an installed library**

Run: `python -m json.tool missions/BasicCombat/story.json`
Expected: pretty-printed JSON echoed back with no error.

Run: `ls "/c/Games/Cosmos/data/missions/__lib__/" | grep v1.3.0`
Expected: `artemis-sbs.sbs_utils.v1.3.0.sbslib` is listed, confirming the referenced version actually exists in the install.

- [ ] **Step 3: Commit**

```bash
git add missions/BasicCombat/story.json
git commit -m "Add Basic Combat mission: story.json library reference"
```

---

### Task 3: description.yaml (mission browser metadata)

**Files:**
- Create: `missions/BasicCombat/description.yaml`

- [ ] **Step 1: Create description.yaml**

```yaml
format version: 1
Category: Standard
Visible
Mission Name: Basic Combat
Description: Minimal player-vs-raiders scenario used to test the mission authoring and deploy pipeline.
```

- [ ] **Step 2: Verify the file contents**

Run: `cat missions/BasicCombat/description.yaml`
Expected: prints the exact content above.

- [ ] **Step 3: Commit**

```bash
git add missions/BasicCombat/description.yaml
git commit -m "Add Basic Combat mission: description.yaml"
```

---

### Task 4: story.mast (mission logic)

**Files:**
- Create: `missions/BasicCombat/story.mast`

- [ ] **Step 1: Create story.mast**

```
tsn    = await prefab_spawn(prefab_side_generic, data={"key":"tsn", "name":"TSN", "color":"#07F"})
raider = await prefab_spawn(prefab_side_generic, data={"key":"raider", "name":"Raider", "color":"#F00"})
side_set_relations(tsn, raider, sbs.DIPLOMACY.HOSTILE)

@map/basic_combat
"Basic Combat"
"Destroy the Raiders before they destroy you."

await task_schedule(spawn_players)

prefab_spawn(prefab_fleet_raider, {"race":"skaraan", "fleet_difficulty": 2, "START_X": 0, "START_Y": 0, "START_Z": -4000})

game_end_condition_add(destroyed_all(role("__player__")), "Your ship was destroyed.", False)
game_end_condition_add(destroyed_all(role("raider")), "All Raiders destroyed.", True)
```

- [ ] **Step 2: Verify the file contents**

Run: `cat missions/BasicCombat/story.mast`
Expected: prints the exact content above — two side setup lines, one `@map/basic_combat` block, no trailing syntax typos.

- [ ] **Step 3: Commit**

```bash
git add missions/BasicCombat/story.mast
git commit -m "Add Basic Combat mission: story.mast scenario logic"
```

---

### Task 5: Deploy and playtest

**Files:**
- None (uses existing `scripts/deploy.ps1` and `deploy.config.json`)

- [ ] **Step 1: Preview the deploy**

Run: `./scripts/deploy.ps1 -Mission BasicCombat -WhatIf`
Expected: robocopy lists `missions/BasicCombat/`'s 4 files as new (no errors), confirming the target path resolves.

- [ ] **Step 2: Deploy for real**

Run: `./scripts/deploy.ps1 -Mission BasicCombat`
Expected: `Synced BasicCombat -> C:\Games\Cosmos\data\missions\BasicCombat`.

- [ ] **Step 3: Verify the files landed**

Run: `ls "/c/Games/Cosmos/data/missions/BasicCombat/"`
Expected: `script.py`, `story.json`, `description.yaml`, `story.mast` all present.

- [ ] **Step 4: Launch Cosmos and playtest manually**

1. Start Artemis Cosmos.
2. Open the mission browser, find "Basic Combat" (Category: Standard), select it.
3. Confirm the map loads without an error dialog and the player ship spawns.
4. Confirm the raider fleet spawns and is hostile (will engage/be engageable).
5. Let the player ship be destroyed (or use debug/admin tools if available) — confirm the "Your ship was destroyed." defeat condition fires.
6. Restart, destroy all raiders — confirm the "All Raiders destroyed." victory condition fires.

Expected: both end conditions are reachable and fire the correct message. If Cosmos logs a MAST error on load (check `debug.log` in the Cosmos install root, e.g. `C:\Games\Cosmos\debug.log`), capture the exact error text — that tells us which line/call in `story.mast` needs correcting, since this is the first real validation of this code against the engine.

- [ ] **Step 5: Record the outcome**

If the playtest succeeds as-is, no further action needed.

If it doesn't (missing prefab name, wrong parameter, etc.), fix `missions/BasicCombat/story.mast` based on the exact engine error, redeploy (`./scripts/deploy.ps1 -Mission BasicCombat`), and retest. Commit each fix separately:

```bash
git add missions/BasicCombat/story.mast
git commit -m "Fix Basic Combat: <what was wrong, from the engine error>"
```

---

## Self-review notes

- **Spec coverage:** all four required files (script.py, story.json, description.yaml, story.mast) have a task; win/lose conditions and deploy verification are covered in Task 4/5; "no settings.yaml, no media" from the spec's out-of-scope section is honored by simply not creating them.
- **Known open risk:** `story.mast`'s exact syntax (indentation, the `@map/` header format, `prefab_fleet_raider`'s parameters) is taken from one documentation example rather than a locally-lintable source, since the `sbs` CLI isn't installed here. Task 5 treats the in-game playtest as the authoritative check, with an explicit fix-and-retry loop rather than assuming first-try success.
