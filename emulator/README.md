# emulator

The [Emulator](../docs/emulator/emulator.md) runs our chip in a browser. On Dec 8, 2026, only the UI prototype exists.

| Folder | Contents | Status |
|---|---|---|
| `engines/` | Model, RTL, Replay and PRU engines with one interface | Planned |
| `server/` | WebSocket server, sessions, step-back | Planned |
| [ui/prototype/](ui/prototype/index.html) | One page with the Chip, Trading and Compare views | Open the file in a browser |

The prototype shows sample data. No engine is connected. Only the Compare view uses real values, and the page gives their sources.
