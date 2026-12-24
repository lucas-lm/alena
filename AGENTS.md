# Working on Alena

Read `README.md` first: it has the rules of the game, the map letters and where things are.
This file has what the code does not show.

## Direction

- Cozy 2D pixel art puzzle game. No story and no enemies for now, only mechanics.
- It must stay easy to create stages and to grow the game.
- Stages start with one world. Later ones get harder through more worlds, more kinds of obstacles and bigger maps.
- Shifting is inspired by Kaguya's power in Naruto: Alena stays where she is and the world around her is replaced.
  She does not jump. She can only shift to a neighbouring world.
- On an upright phone the maze always fills the full width of the screen. Everything else has to fit around it.

## Set up

Use Godot 4.8, the standard version. Cloud machines do not have it. On Linux:

```
curl -fLO https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_linux.x86_64.zip
unzip Godot_v4.8-stable_linux.x86_64.zip
sudo install Godot_v4.8-stable_linux.x86_64 /usr/local/bin/godot
```

Download outside the project folder, or Godot and git will pick the files up.

Then, in the project folder, run this once, and again after adding a script or picture without the editor.
Without it, `class_name` types are not found.

```
godot --headless --path . --import
```

## Test

```
godot --headless --path . -s tests/run.gd
```

It checks each rule, solves every stage, and plays them all through the real scene with key presses. It also covers
touch, the phone layouts and the builder. It takes about half a minute and ends with "All good."

## Look at it

Tests do not show whether it looks right. Take screenshots after visual changes; `xvfb-run` stands in for a monitor:

```
xvfb-run -a -s "-screen 0 1700x1700x24" godot --rendering-driver opengl3 --audio-driver Dummy --path . \
  --resolution 780x1328 -s tests/screenshot.gd -- 2 ddl /tmp/alena.png
```

That is stage 2 after three moves. `tests/screenshot.gd` explains the other options, such as stopping halfway through a shift.
Useful sizes: `780x1328` phone, `1400x660` with `touch` for a phone on its side, `1000x760` computer.

## Export for the web

This needs one file from the export templates, a download of about 1.35 GB. Again outside the project folder:

```
curl -fLO https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_export_templates.tpz
mkdir -p ~/.local/share/godot/export_templates/4.8.stable
unzip -j Godot_v4.8-stable_export_templates.tpz templates/web_nothreads_release.zip templates/version.txt \
  -d ~/.local/share/godot/export_templates/4.8.stable
```

Then, in the project folder:

```
mkdir -p build/web
godot --headless --path . --export-release Web build/web/index.html
```

To try the result, serve `build/web` with any web server. Opening the file directly does not work.

## Playable page

The owner plays the web export on a phone at https://claude.ai/artifact/7pL7zHFWvZjBBDiDYRaEPv, a private claude.ai artifact.

- To update it, export, then replace the files that changed in that same artifact, so the link stays the same.
  Usually those are `index.pck` and `index.html`.
- Godot writes a new `index.html` each time. Before replacing it, set its `<title>` to "Alena Godot build" and carry over
  the `<meta name="claude:search">` line from the live page.

## Things that went wrong before

- **Touch counted twice.** Godot also sends the first finger as a mouse, and phones do not always number it 0.
  Godot's own buttons already handle several fingers. A control that reads touch in `_gui_input` must skip events whose
  device is `InputEvent.DEVICE_ID_EMULATION` and follow one finger by its number, as `dpad.gd` and `shift_pad.gd` do.
- **The maze shrank on phones** to make room for buttons. After changing a layout, check several screen sizes.
  The tests do this for six upright phones and every stage.

## Not finished, or not tested

- Stages 1 and 2 were designed by hand. Stages 3 to 10 were generated to reach a length: they can be solved, but have no
  clever idea behind them.
- The gamepad buttons are set up but were never tried on a real gamepad.
- Only the web export is set up.

## Ideas for later

Not decided, so ask before building one.

- Switches in one world that open a wall in another
- Cracked floor that breaks after one crossing
- Crates that block or bridge something in the next world
- Enemies
- A power of its own for each world, such as heavy gravity
- Release: a free web demo on itch.io first, then Steam
