# Alena

A cozy maze game: stand still while the world is swapped around you. Made with Godot 4.8 (standard version).

**Run it:** open Godot, choose Import, pick `project.godot`, then press F5.

| Folder | What is in it |
|---|---|
| `stages/` | One `StageData` resource per stage. Edit the map as text in the inspector, then press **Check stage**. |
| `art/` | `worlds.png` (one row per world), `things.png`, `alena.png`. Repaint them in any pixel editor; keep the size. |
| `scripts/rules.gd`, `maze.gd` | The rules and the map format. No drawing or input. |
| `scripts/play.gd` | One run: moving, shifting, undo, tap-to-walk. |
| `scripts/board.gd`, `world_layer.gd`, `rift.gdshader` | Drawing and animation. |
| `scripts/main.gd`, `builder.gd` | The screen around the board and the in-game stage builder. |
| `scripts/dpad.gd`, `shift_pad.gd` | The arrows and the round shift buttons. |
| `tests/` | `godot --headless --path . -s tests/run.gd` |
| `prototype/` | The first version, in plain JavaScript. Godot ignores it. `node prototype/tools/generate.js 3` grows a new stage to paste into a `StageData` map. |

**Add a stage:** right-click `stages/` > Create New > Resource > `StageData`. Then open `main.tscn`, select `Main`,
and drag the file into **Stages**. "Copy text" in the in-game builder gives you a map to paste in.

**Change how fast Alena walks:** open `main.tscn`, select `Play`, and set **Step Time** and **Hold Delay** in the inspector.

**Change keys or gamepad buttons:** Project > Project Settings > Input Map.

**Export for the web:** Project > Export > Web (Godot offers to download the export templates the first time).
The build does not use threads, so it works on GitHub Pages and itch.io.

Fonts: Pixelify Sans and Atkinson Hyperlegible, both under the SIL Open Font License (see `fonts/`).
