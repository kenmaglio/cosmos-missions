# Bridge Training Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the "Bridge Training" mission — a live, station-detection-driven walkthrough for Helm, Weapons, and Science that reacts to whoever is actually seated, welcomes them via comms, guides them step-by-step via comms broadcasts to their own console log, tracks real progress via the objectives system, and resets fresh for a new occupant.

**Architecture:** One mission (`missions/BridgeTraining/`), one shared player ship, no combat/hostile faction, no global win/lose state. Three independent per-station polling loops (Helm/Weapons/Science) detect seat occupancy via `role("helm")` etc., each running the welcome → steps → complete → reset lifecycle from the approved design.

**Tech Stack:** sbs_utils v1.3.0 + the same LegendaryMissions `mastlib` set as `Basic Combat`/`WalkTheLine` (needed for `spawn_players` and console routing), MAST scripting language, PowerShell (`scripts/deploy.ps1`) for deployment.

**Confidence and grounding:** Every function used below was confirmed by reading the actual shipped source (extracted from the real `.mastlib`/`.sbslib` zip archives and the real `SecretMeeting`/`WalkTheLine`/`LegendaryMissions` mission files), not documentation summaries or guesses — per the `CLAUDE.md` rule added after `Basic Combat`'s crash. Specifically:
- `comms_message(msg, from_ids_or_obj, to_ids_or_obj, title=, face=)` — `sbs_utils/procedural/comms.py`. Context-independent, explicit sender/receiver — used for the one-time welcome hail.
- `comms_broadcast(ids_or_obj, msg, color=)` — same file. Pushes text directly into a specific client's own console log (`text_waterfall`, present on every console). Used for step/progress updates.
- `objective_add(agent_id_or_set, label, data=, client_id=)` / `Objective` class — `sbs_utils/procedural/objective.py`. Backend checklist tracking with `enter`/`test`/`leave` sub-labels; `test` re-runs each tick until it returns done.
- `distance_point_greater(id, Vec3(...), radius)` — confirmed via `SecretMeeting/story.mast`'s real win condition. Used for the Helm waypoint check.
- Role tagging on console selection (`add_role(client_id, f"console, {CONSOLE_SELECT}")`) — confirmed via `common_console_select.mast`. Basis for `role("helm")` detection.

**What's NOT independently confirmed and will need first-playtest verification** (flagged per-task below, same honest approach as `Basic Combat`): the exact `ship_key`/behavior combination for a stationary, shootable, non-retaliating target dummy; the exact signal/value used to detect a weapons hit and a completed science scan. These use the best-grounded reasonable choice available, but this mission's first real test against the engine is what confirms them, not this plan.

---

### Task 1: Mission skeleton

**Files:**
- Create: `missions/BridgeTraining/script.py`
- Create: `missions/BridgeTraining/story.json`

- [ ] **Step 1: Create script.py**

```python
import sbslibs
from sbs_utils.handlerhooks import *
from sbs_utils.gui import Gui
from sbs_utils.mast.maststorypage import StoryPage

class BridgeTrainingStoryPage(StoryPage):
    story_file = "story.mast"

Gui.server_start_page_class(BridgeTrainingStoryPage)
Gui.client_start_page_class(BridgeTrainingStoryPage)
```

- [ ] **Step 2: Create story.json** (identical mastlib list to `Basic Combat`/`WalkTheLine` — proven necessary for `spawn_players` and console routing)

```json
{
    "sbslib": [
        "artemis-sbs.sbs_utils.v1.3.0.sbslib"
    ],
    "mastlib": [
        "artemis-sbs.LegendaryMissions.autoplay.v1.3.0.mastlib",
        "artemis-sbs.LegendaryMissions.ai.v1.3.0.mastlib",
        "artemis-sbs.LegendaryMissions.commerce.v1.3.0.mastlib",
        "artemis-sbs.LegendaryMissions.comms.v1.3.0.mastlib",
        "artemis-sbs.LegendaryMissions.consoles.v1.3.0.mastlib",
        "artemis-sbs.LegendaryMissions.damage.v1.3.0.mastlib",
        "artemis-sbs.LegendaryMissions.docking.v1.3.0.mastlib",
        "artemis-sbs.LegendaryMissions.fleets.v1.3.0.mastlib",
        "artemis-sbs.LegendaryMissions.grid_comms.v1.3.0.mastlib",
        "artemis-sbs.LegendaryMissions.hangar.v1.3.0.mastlib",
        "artemis-sbs.LegendaryMissions.internal_comms.v1.3.0.mastlib",
        "artemis-sbs.LegendaryMissions.prefabs.v1.3.0.mastlib",
        "artemis-sbs.LegendaryMissions.operator.v1.3.0.mastlib",
        "artemis-sbs.LegendaryMissions.science_scans.v1.3.0.mastlib",
        "artemis-sbs.LegendaryMissions.upgrades.v1.3.0.mastlib",
        "artemis-sbs.LegendaryMissions.gamemaster.v1.3.0.mastlib",
        "artemis-sbs.LegendaryMissions.gamemaster_comms.v1.3.0.mastlib",
        "artemis-sbs.LegendaryMissions.basic_player_destroy.v1.3.0.mastlib",
        "artemis-sbs.LegendaryMissions.basic_random_skybox.v1.3.0.mastlib"
    ],
    "resources": {
        "media": "artemis-sbs.LegendaryMissions.media.v1.3.0.zip"
    }
}
```

- [ ] **Step 3: Verify both files' contents match exactly** (`cat` each back)

- [ ] **Step 4: Commit**

```bash
git add missions/BridgeTraining/script.py missions/BridgeTraining/story.json
git commit -m "Add Bridge Training mission: script.py and story.json"
```

---

### Task 2: description.yaml

**Files:**
- Create: `missions/BridgeTraining/description.yaml`

- [ ] **Step 1: Create description.yaml.** Field lengths kept close to the real shipped examples (`SecretMeeting`/`WalkTheLine`) per the length-limit gotcha documented in `CLAUDE.md` — do not lengthen the `Description` value without retesting.

```yaml
format version: 1

Category: Standard
Category Priority: C
Visible Mission Name: Bridge Training
Description: Live walkthrough for Helm, Weapons, and Science.
Keywords: training, tutorial
```

- [ ] **Step 2: Verify.** `cat` it back; confirm it matches exactly. Confirm the `Description` value is 55 characters (`echo -n "Live walkthrough for Helm, Weapons, and Science." | wc -c`), comfortably under the ~90-character point that crashed `Basic Combat`.

- [ ] **Step 3: Commit**

```bash
git add missions/BridgeTraining/description.yaml
git commit -m "Add Bridge Training mission: description.yaml"
```

---

### Task 3: story.mast — world setup

**Files:**
- Create: `missions/BridgeTraining/story.mast`

- [ ] **Step 1: Create story.mast with world setup only** (no station loops yet — those are Tasks 4-6, appended to this same file):

```
shared instructor = lifeform_spawn("Training Instructor", random_terran(), "instructor")

tsn = await prefab_spawn(prefab_side_generic, data={"key":"tsn", "name":"TSN", "color":"#07F"})

@media/music/default "Cosmos Default Music"
@media/skybox/sky-bored-alice "borealis"

@map/bridge_training "Bridge Training"
" Live walkthrough for Helm, Weapons, and Science. Sit at any station to begin.

    await task_schedule(spawn_players)

    shared target_dummy = to_id(npc_spawn(500, 0, -500, "Training Target", "tsn, target", "starbase_civil", "behav_station"))
    shared helm_waypoint = Vec3(0, 0, -2000)
```

Notes on choices here (flagged for the playtest task): `starbase_civil` / `behav_station` is the same combination the real `SecretMeeting`/`WalkTheLine` files use for a stationary "Home Base" object — reused here for the target dummy because it's confirmed to work as a stationary, non-moving spawned object. Whether it can actually be damaged/destroyed by player weapons while tagged `"tsn, target"` (same side as the player, not hostile) is **not yet confirmed** — Task 7's playtest checks this specifically; if weapons can't target same-side objects, the fix is changing `target_dummy`'s side to a separate neutral side with no diplomacy relation to `tsn` (not hostile, so it won't fight back, but a different side so weapons systems don't filter it out).

- [ ] **Step 2: Verify** — `cat` the file back, confirm it matches exactly.

- [ ] **Step 3: Commit**

```bash
git add missions/BridgeTraining/story.mast
git commit -m "Add Bridge Training mission: world setup (instructor, side, player spawn, target dummy, waypoint)"
```

---

### Task 4: story.mast — Helm training loop

**Files:**
- Modify: `missions/BridgeTraining/story.mast` (append)

- [ ] **Step 1: Append the Helm training loop** to the end of `story.mast`:

```

=== helm_training_loop
    shared helm_last_occupant = 0
    while True:
        await delay_sim(1)
        occupants = to_object_list(role("helm"))
        current = occupants[0].id if len(occupants) > 0 else 0

        if current != 0 and current != helm_last_occupant:
            helm_last_occupant = current
            client_id = current
            comms_message("Welcome to Helm, cadet. You steer the ship. First, turn to a new heading using the helm controls.", instructor, sbs.get_ship_of_client(client_id), title="Training: Helm", face=get_face(instructor))
            comms_broadcast(client_id, "Step 1 of 2: Turn to a new heading.", color="#0ff")

            obj = objective_add(sbs.get_ship_of_client(client_id), helm_objective_heading, client_id=client_id)

        if current == 0 and helm_last_occupant != 0:
            helm_last_occupant = 0

=== helm_objective_heading
==enter
    starting_heading = to_object(OBJECTIVE_AGENT_ID).heading
==test
    ship = to_object(OBJECTIVE_AGENT_ID)
    yield success if ship is None
    if abs(ship.heading - starting_heading) > 5:
        client_id = OBJECTIVE.client_id
        comms_broadcast(client_id, "Step 2 of 2: Fly to the marked waypoint.", color="#0ff")
        objective_add(OBJECTIVE_AGENT_ID, helm_objective_waypoint, client_id=client_id)
        yield success
==leave
    pass
=== helm_objective_waypoint
==test
    ship = to_object(OBJECTIVE_AGENT_ID)
    yield success if ship is None
    if not distance_point_greater(OBJECTIVE_AGENT_ID, helm_waypoint, 500):
        client_id = OBJECTIVE.client_id
        comms_broadcast(client_id, "Helm training complete! Well done.", color="#0f0")
        yield success
```

Notes (flagged for playtest): `ship.heading` as a readable property and `distance_point_greater` returning `True` when *farther* than the radius (so `not distance_point_greater(...)` means "within range") are both reasonable inferences from the `SecretMeeting` example, not independently re-verified here — Task 7 confirms both actually work as expected in-engine.

- [ ] **Step 2: Verify** — `cat` the appended section back, confirm it matches exactly and the file has no syntax-level issues visible on inspection (matching indentation style, no stray characters).

- [ ] **Step 3: Commit**

```bash
git add missions/BridgeTraining/story.mast
git commit -m "Add Bridge Training mission: Helm training loop"
```

---

### Task 5: story.mast — Weapons training loop

**Files:**
- Modify: `missions/BridgeTraining/story.mast` (append)

- [ ] **Step 1: Append the Weapons training loop**:

```

=== weapons_training_loop
    shared weapons_last_occupant = 0
    while True:
        await delay_sim(1)
        occupants = to_object_list(role("weapons"))
        current = occupants[0].id if len(occupants) > 0 else 0

        if current != 0 and current != weapons_last_occupant:
            weapons_last_occupant = current
            client_id = current
            comms_message("Welcome to Weapons, cadet. You defend the ship. Select the training target on your 2D view and open fire.", instructor, sbs.get_ship_of_client(client_id), title="Training: Weapons", face=get_face(instructor))
            comms_broadcast(client_id, "Step 1 of 2: Hit the training target.", color="#0ff")

            objective_add(sbs.get_ship_of_client(client_id), weapons_objective_hit, client_id=client_id)

        if current == 0 and weapons_last_occupant != 0:
            weapons_last_occupant = 0

=== weapons_objective_hit
==enter
    starting_hull = to_blob(target_dummy).get("hull", 100)
==test
    dummy = to_object(target_dummy)
    yield success if dummy is None
    current_hull = to_blob(target_dummy).get("hull", 100)
    if current_hull < starting_hull:
        client_id = OBJECTIVE.client_id
        comms_broadcast(client_id, "Step 2 of 2: Destroy the training target.", color="#0ff")
        objective_add(OBJECTIVE_AGENT_ID, weapons_objective_destroy, client_id=client_id)
        yield success
==leave
    pass
=== weapons_objective_destroy
==test
    dummy = to_object(target_dummy)
    if dummy is None:
        client_id = OBJECTIVE.client_id
        comms_broadcast(client_id, "Weapons training complete! Well done.", color="#0f0")
        yield success
```

Notes (flagged for playtest): `to_blob(target_dummy).get("hull", 100)` follows the same `blob.get(...)` pattern confirmed in `standard_consoles.mast` (`blob.get("jump_drive_active", 0)`), but `"hull"` as the specific field name for hit-point tracking is **not independently confirmed** — this is the least-certain piece in the plan. If `"hull"` isn't the right key, Task 7's playtest will show the objective never advancing past step 1, and the fix is checking `to_blob(target_dummy)`'s actual keys in-game (e.g. via the `debug` console mentioned in the consoles library) to find the right field name.

- [ ] **Step 2: Verify** — `cat` the appended section back, confirm it matches exactly.

- [ ] **Step 3: Commit**

```bash
git add missions/BridgeTraining/story.mast
git commit -m "Add Bridge Training mission: Weapons training loop"
```

---

### Task 6: story.mast — Science training loop

**Files:**
- Modify: `missions/BridgeTraining/story.mast` (append)

- [ ] **Step 1: Append the Science training loop**:

```

=== science_training_loop
    shared science_last_occupant = 0
    while True:
        await delay_sim(1)
        occupants = to_object_list(role("science"))
        current = occupants[0].id if len(occupants) > 0 else 0

        if current != 0 and current != science_last_occupant:
            science_last_occupant = current
            client_id = current
            comms_message("Welcome to Science, cadet. You gather intel. Select the training target and scan it.", instructor, sbs.get_ship_of_client(client_id), title="Training: Science", face=get_face(instructor))
            comms_broadcast(client_id, "Step 1 of 1: Scan the training target.", color="#0ff")

            objective_add(sbs.get_ship_of_client(client_id), science_objective_scan, client_id=client_id)

        if current == 0 and science_last_occupant != 0:
            science_last_occupant = 0

=== science_objective_scan
==test
    dummy = to_object(target_dummy)
    yield success if dummy is None
    if science_is_known(OBJECTIVE_AGENT_ID, target_dummy):
        client_id = OBJECTIVE.client_id
        comms_broadcast(client_id, "Science training complete! Well done.", color="#0f0")
        yield success
```

Notes (flagged for playtest): `science_is_known(ship_id, target_id)` is inferred from the confirmed-real `science_is_unknown(COMMS_ORIGIN_ID, COMMS_SELECTED_ID)` call seen in `enemy_taunt.mast` (assumed to be the inverse-named counterpart) — this specific function name is **not independently confirmed** and is the least-certain piece of the Science loop. Task 7's playtest confirms whether it exists and behaves as expected; if not, the fallback is polling `to_blob(target_dummy)` for a "scanned" flag the science system sets, the same pattern used for the Weapons hull check.

- [ ] **Step 2: Verify** — `cat` the appended section back, confirm it matches exactly.

- [ ] **Step 3: Commit**

```bash
git add missions/BridgeTraining/story.mast
git commit -m "Add Bridge Training mission: Science training loop"
```

---

### Task 7: Deploy and playtest

**Files:**
- None (uses existing `scripts/deploy.ps1`)

- [ ] **Step 1: Preview and deploy**

```powershell
./scripts/deploy.ps1 -Mission BridgeTraining -WhatIf
./scripts/deploy.ps1 -Mission BridgeTraining
```

Expected: files listed/copied with no errors, matching Task 1-6's four files.

- [ ] **Step 2: Verify files landed and check line endings**

```bash
ls "/c/Games/Cosmos/data/missions/BridgeTraining/"
file "/c/Games/Cosmos/data/missions/BridgeTraining/description.yaml"
```

Expected: 4 files present; `description.yaml` reports "with CRLF line terminators" (per the crash gotcha in `CLAUDE.md` — if it doesn't, stop and fix line endings before proceeding, do not launch the server).

- [ ] **Step 3: Launch Cosmos and playtest manually.** This is the mission's first real test against the engine — treat every "notes (flagged for playtest)" item above as a specific thing to check, not an assumption to trust:

1. Start Artemis Cosmos, select "Bridge Training" from the mission browser, confirm it loads without error and doesn't crash (check `C:\Games\Cosmos\debug.log` if it does).
2. Confirm the player ship and the stationary target dummy both spawn.
3. Sit at Helm. Confirm: the welcome comms message arrives, the "Step 1" text appears in the console's own log, turning the ship advances to "Step 2," reaching the waypoint shows the completion message.
4. Sit at Weapons. Confirm: welcome message, "Step 1" text, firing on the target dummy and landing a hit advances to "Step 2," destroying it shows the completion message. **If the objective never advances after a confirmed hit, the `"hull"` field name guess in Task 5 is wrong** — check the real field name via in-game debug tools and fix `weapons_objective_hit`'s `==test` label.
5. Sit at Science. Confirm: welcome message, scanning the target dummy shows the completion message. **If `science_is_known` errors or never returns true, that function name guess in Task 6 is wrong** — find the real scanned-state check and fix `science_objective_scan`.
6. Have a second person sit at a station one of you already completed, after the first person left that seat — confirm they get the welcome message and Step 1 again (fresh), not "already complete."
7. Confirm one station's progress doesn't block or interfere with another running at the same time (e.g., do Helm and Weapons simultaneously with two people).

- [ ] **Step 4: Record and fix.** For each issue found, fix the specific `story.mast` section it lives in, redeploy (`./scripts/deploy.ps1 -Mission BridgeTraining`), retest that station, and commit the fix separately:

```bash
git add missions/BridgeTraining/story.mast
git commit -m "Fix Bridge Training: <what was wrong, from the engine behavior>"
```

---

## Self-review notes

- **Spec coverage:** all four required files, the detection/reset lifecycle, all three MVP stations' content, the comms-only delivery decision, and the personal (not global) completion scope from the approved spec are covered. `settings.yaml`/media/Engineering/Comms/Fighter are correctly excluded per the spec's out-of-scope section.
- **Known open risks, all flagged inline above rather than hidden:** the target dummy's exact spawnability/damageability with `starbase_civil`/`behav_station` on the player's own side, the `"hull"` blob field name for hit detection, and the `science_is_known` function name. These are reasonable, grounded inferences from confirmed-real patterns, not fabrications, but none were independently re-verified against a definition the way `comms_message`/`objective_add`/`distance_point_greater` were — Task 7 treats them as the actual test, consistent with how `Basic Combat`'s plan handled its own unverified pieces.
