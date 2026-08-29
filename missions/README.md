# missions

Each subfolder here is one mission, authored per the layout in the root [CLAUDE.md](../CLAUDE.md):

```
missions/<MissionName>/
├── script.py
├── story.mast
├── story.json
├── description.yaml
├── settings.yaml   # optional
└── media/          # optional
```

This repo is a source checkout, not the live Cosmos `missions/` folder. Use `scripts/deploy.py` to copy a mission into your local Artemis Cosmos install for testing.
