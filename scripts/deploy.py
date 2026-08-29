#!/usr/bin/env python3
"""Copy mission folder(s) from this repo's missions/ into the local Artemis Cosmos install.

Configure your Cosmos missions directory once in deploy.config.json (gitignored):
    { "cosmos_missions_dir": "C:/Path/To/Artemis Cosmos/missions" }

Usage:
    python scripts/deploy.py MyMission   # deploy one mission
    python scripts/deploy.py             # deploy all missions
"""
import json
import shutil
import sys
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
MISSIONS_DIR = REPO_ROOT / "missions"
CONFIG_PATH = REPO_ROOT / "deploy.config.json"


def load_target_dir() -> Path:
    if not CONFIG_PATH.exists():
        sys.exit(
            f"Missing {CONFIG_PATH.name}. Create it (see deploy.config.example.json) "
            "with your Cosmos missions directory path."
        )
    config = json.loads(CONFIG_PATH.read_text())
    target = Path(config["cosmos_missions_dir"])
    if not target.is_dir():
        sys.exit(f"Configured cosmos_missions_dir does not exist: {target}")
    return target


def deploy_mission(name: str, target_dir: Path) -> None:
    src = MISSIONS_DIR / name
    if not src.is_dir():
        sys.exit(f"No such mission: {src}")
    dest = target_dir / name
    shutil.copytree(src, dest, dirs_exist_ok=True)
    print(f"Deployed {name} -> {dest}")


def main() -> None:
    target_dir = load_target_dir()
    names = sys.argv[1:] or [p.name for p in MISSIONS_DIR.iterdir() if p.is_dir()]
    if not names:
        print("No missions found in missions/.")
        return
    for name in names:
        deploy_mission(name, target_dir)


if __name__ == "__main__":
    main()
