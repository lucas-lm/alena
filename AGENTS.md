# Working on Alena

Read `README.md` first: it has the rules of the game, the map letters and where things are.
This file has what the code does not show.

## Direction

- Cozy 2D pixel art puzzle game. No story and no enemies for now, only mechanics.
- It must stay easy to create stages and to grow the game.
- Stages start with one world. Later ones get harder through more worlds, more kinds of obstacles and bigger maps.
- The screen is always 12 tiles across. Stages 1 to 10 are 12 by 12, so they fit on one screen, as in Bomberman. Larger maps scroll, as in Brawl Stars, but they stay puzzles.
- Shifting is inspired by Kaguya's power in Naruto: Alena stays where she is and the world around her is replaced.
  She does not jump. She can only shift to a neighbouring world.
- The shift must be smooth: one even opening of 0.34 seconds. A version with a pause, a shake and flying bits was tried,
  and the owner did not like it.
- On an upright phone the maze always fills the full width of the screen. The world fills the whole screen on every device,
  and the controls float over it: over the outer walls of a 12 by 12 maze, never over a tile she can walk on, and on a big map never over her.
- On a wide screen the 12 tiles fit the height. The world goes on at the sides, but on a big map mist hides it there.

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
touch, the layouts for phones, tablets and computers, and the builder. It takes about half a minute and ends with "All good."

## Look at it

Tests do not show whether it looks right. Take screenshots after visual changes; `xvfb-run` stands in for a monitor:

```
xvfb-run -a -s "-screen 0 1700x1700x24" godot --rendering-driver opengl3 --audio-driver Dummy --path . \
  --resolution 780x1328 -s tests/screenshot.gd -- 2 ddl /tmp/alena.png
```

That is stage 2 after three moves. `tests/screenshot.gd` explains the other options, such as stopping halfway through a shift.
Useful sizes: `780x1328` phone, `1400x660` with `touch` for a phone on its side, `1000x760` computer.

## Add a new kind of tile

Pick a free letter. Not `d`: the drawing code uses it for an open door.

Every tile needs:

1. `scripts/maze.gd`: add the letter to `TILES`, and to the comment at the top.
2. `scripts/rules.gd`: what it does, in `step()`. If it can block the way, also in `solid()`.
3. `scripts/worlds.gd`: name and explanation in `TILES`, and the letter in `ROWS`, in the same order as the rows of `things.png`.
   Add it to `HOME` if its icon should not stand on garden ground.
4. `art/things.png`: a new row at the bottom, 40 pixels high, with frames 32 pixels wide. Frames 1 and 2 alternate, so draw both.
   Run the import again.
5. `scripts/map_button.gd`: its colour on the small maps, in `MARKS`.
6. `scripts/builder.gd`: the letter in the list in `_ready()`, so it can be painted.
7. `scripts/main.gd`: the letter in the list in `_show_help()`, so the game explains it.
8. `tests/run.gd` and `README.md`: a `rule(...)` check, and a line in the table of map letters.

Only for some tiles:

- **Safe to walk on:** add it to `_safe()` in `scripts/play.gd`. Otherwise holding a direction and tap-to-walk stop beside it,
  which is right for a hazard.
- **Its look or effect changes during play,** like spikes or a door: `_draw_tile()` in `scripts/world_layer.gd`, `describe()` in
  `scripts/play.gd`, and for tiles that open or disappear also `map_button.gd` and `shift_pad.gd`, which treat `k` and `D` specially.
- **It has to remember something,** like a switch that was pressed: add it to `State` in `scripts/rules.gd`, copy it in `step()`,
  **and include it in `_id()`**. If `_id()` misses it, nothing crashes, but the solver mixes up different situations and can
  give a wrong shortest solution or call a stage impossible. More to remember also makes the solver slower.
- **It costs more than one step:** `solve()` finds the fewest moves and assumes that each move is one step, so it needs changing too.

Try a new tile in its own stage.

## Branches

- Name branches the conventional way: `<type>/<short-description>`, in lowercase with hyphens, such as `feature/bigger-stages`.
  Types: `feature`, `bugfix`, `hotfix`, `release` and `chore`.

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

To open a web export at a certain stage, put `"args":["--","--stage=11"]` in `GODOT_CONFIG` in its `index.html`.

## Things that went wrong before

- **Touch counted twice.** Godot also sends the first finger as a mouse, and phones do not always number it 0.
  Godot's own buttons already handle several fingers. A control that reads touch in `_gui_input` must skip events whose
  device is `InputEvent.DEVICE_ID_EMULATION` and follow one finger by its number, as `dpad.gd` and `shift_pad.gd` do.
- **The maze shrank on phones** to make room for buttons. After changing a layout, check several screen sizes.
  The tests do this for every stage on six upright phones and eight other screens.
- **The hint covered the maze when the game opened.** A wrapping `Label` only knows its height a frame too late,
  so `main.gd` measures and draws that text itself.

- **Walls looked like stripes,** because each wall drew its own dark front. `Worlds.draw_wall()` draws the front only where
  the tile below is open, and the uneven upper edge only where the tile above is open.
- **A shift could start with a flash.** The rift keeps its last size, so `board.gd` sets it before the first picture of an animation.

## Not finished, or not tested

- Frost and marsh still look a bit like a grid, because their trees and mushrooms stand one on each tile.
- The kites in the sky can be too many in one stage. `EXTRAS` and `RARE` in `worlds.gd` say what stands among the walls and how often.
- Stages 1 and 2 are drawn by hand. For stages 3 to 10 the idea and the long walls were set by hand, and a search filled in the
  rest, so that the solution has a good length and really uses the idea. The search tool is not in the project.
- The owner likes the scrolling screen for bigger maps, so it stays. Still open: the size of the rift when looking, hiding
  what she has not seen, and how long a big stage should be. Stage 11 is the only one so far.
- The owner chose 12 tiles across, also because the half tiles at the edges show that there is more to reach.
- The art has 32 pixels per tile. Only the key and the doors are still the old 16-pixel art, doubled.
- Keys and doors were taken out of the stages for now, at the owner's wish, to see the shifting more clearly. The rules, art and
  tests are still there. To bring them back, add `k` and `D` to the lists in `builder.gd` and `main.gd` again.
- The in-game builder does not scroll, so big maps are hard to edit in it.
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
