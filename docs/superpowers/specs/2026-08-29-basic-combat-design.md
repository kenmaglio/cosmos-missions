# Basic Combat — design

## Purpose

First mission in this repo. Not a real scenario — a minimal end-to-end pipeline test: author a mission here, deploy it with `scripts/deploy.ps1`, load it in Artemis Cosmos, and confirm it plays to a win/lose state. Validates the required-files layout and the deploy workflow described in [CLAUDE.md](../../../CLAUDE.md) before investing in real story content.

## Content

- One player ship, default side and consoles — no custom fleet setup.
- One hostile side, "Raiders", with 2–3 basic combat ships spawned near the player.
- Win condition: all Raider ships destroyed.
- Lose condition: player ship destroyed.
- No dialogue, no comms routes, no objectives UI, no metadata options beyond the map name/title. Deliberately bare.

## Files

`missions/BasicCombat/`:

- `script.py` — standard `StoryPage` boilerplate connecting the mission to Cosmos (per CLAUDE.md's required-files template — no mission-specific logic).
- `story.json` — `{"sbslib": ["artemis-sbs.sbs_utils.v1.3.0.sbslib"]}`, matching the version present in this install's `data/missions/__lib__/`.
- `description.yaml` — `Mission Name: Basic Combat`, `Category: Standard`, `Visible`, short description.
- `story.mast` — one hostile side definition, then a single `@map/` label that spawns the player, spawns the Raiders, and checks the win/lose conditions above.

No `settings.yaml` or `media/` — not needed for this scope.

## Verification

1. `./scripts/deploy.ps1 -Mission BasicCombat` copies the mission into `C:\Games\Cosmos\data\missions\`.
2. Launch Cosmos, select "Basic Combat" from the mission browser.
3. Confirm the map loads, the player ship and Raiders spawn, combat is possible, and both win (destroy all Raiders) and lose (player destroyed) states are reachable.

## Out of scope

Dialogue, comms, objectives, multiple maps, custom factions beyond "Raiders" — all deferred to later missions once the pipeline is confirmed working.
