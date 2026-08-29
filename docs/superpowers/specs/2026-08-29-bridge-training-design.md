# Bridge Training — design

## Purpose

A training mission for the Phoenix Rising game club's bridge sessions. Walks new crew through Helm, Weapons, and Science (the club's typical minimum training bridge), live, based on who's actually sitting where — not a pre-selected roster. People show up late and jump in; the mission has to react to that, not assume a fixed start.

Engineering, Comms, and Fighter (for a full bridge) are explicitly out of scope for this pass, but the design is meant to extend to them without rework — each is the same pattern (a role name + a step list) as Helm/Weapons/Science.

## Grounding

Everything below is based on reading the real, shipped code — not the docs site or assumption (see `CLAUDE.md`'s "Do not guess at MAST/mission content" rule, added after the `Basic Combat` mission crashed the server from doc-derived guesses):

- Console detection and role-tagging: `data/missions/__lib__/artemis-sbs.LegendaryMissions.consoles.v1.3.0.mastlib` → `common_console_select.mast`, `standard_consoles.mast` (extracted and read directly).
- Objectives system: `sbs_utils/procedural/objective.py` (`objective_add`, `Objective` class) — core sbs_utils, no add-on needed.
- Comms delivery: `sbs_utils/procedural/comms.py` (`comms_message` — explicit sender/receiver, works from any task; `comms_broadcast` — pushes text into a specific client's own console log/`text_waterfall`, present on every console).
- Console widget composition: `sbs_utils/procedural/gui/console.py` (`gui_console()` — confirms each console's native widget list, e.g. Helm = `2dview^helm_movement^throttle^shield_control^...`).
- Distance-to-point win conditions: `data/missions/SecretMeeting/story.mast` (`distance_point_greater(...)`).
- `story.json`'s required `mastlib` list: copied from `data/missions/WalkTheLine/story.json` (same list already proven necessary for `spawn_players`/console routing in `Basic Combat`).

## Architecture

One mission, `missions/BridgeTraining/`, with one shared player ship — Helm/Weapons/Science are different console roles on that *one* ship (how an Artemis bridge works), not separate vessels. No hostile faction, no `game_end_condition_add` — this isn't a combat scenario and doesn't have a global win/lose state.

**Detection, not roster:** the mission reacts to `role("helm")`, `role("weapons")`, `role("science")` — the same role-tagging the game already applies when a client selects a console (`add_role(client_id, f"console, {CONSOLE_SELECT}")`, confirmed in `common_console_select.mast`).

**One independent task per seat**, per this lifecycle (confirmed technically sound: each `@console/xxx` route label is already its own independent per-client task in the real game):

1. **Empty** — seat unstaffed, nothing tracked.
2. **Welcome** — when the seat goes empty → occupied, an NPC "instructor" comms hail fires once to that client (real precedent: `enemy_taunt.mast`, `friendly_give_orders.mast` — NPC-initiated player messaging is an established pattern).
3. **Step-by-step** — **revised during planning:** the originally-proposed custom "Training" tab via `gui_info_panel_add()` had no real precedent (every actual usage in the shipped game lives inside the library's own default console rendering — no mission adds its own panel). Rather than write unverified code for that, step instructions and progress are delivered via `comms_broadcast(client_id, text, color)`, landing directly in that client's own console log (`text_waterfall`, present on every console) — confirmed-real, no unverified GUI work. `objective_add()` still builds the backend checklist for that trainee, advancing as they perform the actual action (not a "next" button).
4. **Station complete** — objective checklist reaches 100%. A **personal** completion message shows to that trainee only via `comms_broadcast` — nothing ends for anyone else at the console.
5. **Reset on turnover** — when the seat empties and a *different* person sits down, back to step 2, fresh. (A same person's brief reconnect isn't distinguishable from "a different person" via role alone — the practical effect is anyone re-sitting a seat gets the walkthrough again, which is acceptable for a training tool.)

## Per-station content (MVP)

Grounded in each console's actual widget set (`gui_console()`):

**Helm** (`helm_movement`, `throttle`, `request_dock`, `2dview`, ...)
1. Welcome: "Welcome to Helm — you steer the ship."
2. Turn to a heading (`helm_movement`).
3. Set speed (`throttle`).
4. Practice: fly to a nav waypoint — a fixed `Vec3` position (no spawned object needed), objective completes via `distance_point_greater`-style check once in range.

**Weapons** (`weapon_control`, `weap_beam_freq`, `weap_torp_conversion`, `weapon_2d_view`, ...)
1. Welcome: "Welcome to Weapons — you defend the ship."
2. Select a target via the 2D view/radar.
3. Fire beams at it.
4. Practice: a stationary, non-retaliating **target dummy** (own/neutral side, doesn't fight back) — objective completes on confirmed hit, then again once destroyed.

**Science** (`science_2d_view`, `science_data`, `science_data_tabs`, `science_sorted_list`, ...)
1. Welcome: "Welcome to Science — you gather intel."
2. Select an object to scan.
3. Read back the scan result.
4. Practice: scan the same target dummy (or a separate neutral anomaly) — objective completes once scanned.

## World setup

- One side, one player ship via `await task_schedule(spawn_players)`.
- One stationary, destructible, non-hostile target dummy near the ship (serves both Weapons and Science practice).
- One fixed `Vec3` waypoint position for Helm (no object spawned).
- No hostile faction, no wave spawning, no `game_end_condition_add`.

## Files

`missions/BridgeTraining/`: `script.py` (standard `StoryPage` boilerplate), `story.json` (the real `mastlib` list from `WalkTheLine`, needed for `spawn_players` and console routing), `description.yaml` (keep field lengths close to the real shipped examples — see the length-limit gotcha in `CLAUDE.md`), `story.mast` (world setup + per-station task/objective/panel logic described above).

## Verification

Manual playtest (no `sbs` CLI available, same as `Basic Combat`): deploy via `deploy.ps1`, launch Cosmos, sit at each of Helm/Weapons/Science and confirm: welcome hail fires once, the Training tab shows live step text, objectives check off as real actions are performed (not on a "next" click), a personal completion message appears when done, and a different person sitting down at a since-emptied seat gets a fresh walkthrough rather than "already complete."

## Out of scope (this pass)

Engineering, Comms, Fighter stations (same pattern, added later). Any mission-selection UI/menu beyond the single always-on `@map/` label. Persisting completion across server restarts. Distinguishing a reconnecting trainee from a genuinely new one.
