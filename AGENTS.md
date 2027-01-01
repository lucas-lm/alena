# Working on Alena

Read `README.md` first: it has the rules of the game, the map letters and where things are.
This file has what the code does not show.
Use the words of `docs/glossary.md`, and add to it when something new gets a name. ([0032](docs/decisions/0032-one-word-for-each-thing.md))

## Direction

- Cozy 2D pixel art puzzle game. No story and no enemies for now, only mechanics.
- It must stay easy to create stages and to grow the game.
- The first stage is about the shift, and stages 1 to 5 are the introduction. Later ones get harder through more worlds,
  more kinds of hazards and obstacles, and bigger maps. ([0013](docs/decisions/0013-the-first-stage-is-about-the-shift.md))
- Only stages 1 and 2 have a guided tour, the others show their hint. The tour is a card with a few big words, slim curved arrows and
  footprints. Lively in small ways, one thing at a time, and it never blocks anything. In stage 2 it says an idea once and leaves
  the way to the player. ([0033](docs/decisions/0033-a-guided-tour-in-the-first-stages.md))
- Before the first hazard come three real mazes without any, the last one bigger than the screen. ([0015](docs/decisions/0015-real-mazes-before-the-hazards.md))
- The world moves on with her steps, not with time. ([0012](docs/decisions/0012-steps-are-the-clock.md))
- The screen is always 12 tiles across, on an upright phone the full width. Bigger maps scroll, and hide nothing.
  ([0002](docs/decisions/0002-big-maps-scroll.md), [0003](docs/decisions/0003-twelve-tiles-across.md), [0037](docs/decisions/0037-big-maps-hide-nothing.md))
- Shifting replaces the world around Alena. She does not jump, and can only shift to a neighbouring world. ([0001](docs/decisions/0001-the-world-shifts-not-alena.md))
- The worlds are a stack, and the screen shows it: the minimaps stand from top to bottom, and the shift buttons say up or down.
  ([0014](docs/decisions/0014-the-worlds-look-like-a-stack.md))
- A short press on a shift button shifts. Holding it only looks, and letting go never shifts then.
  ([0023](docs/decisions/0023-holding-only-looks.md))
- The shift is one smooth opening: no pauses, shaking or flying bits. ([0006](docs/decisions/0006-a-smooth-shift.md))
- The rift opens tile by tile, without a line around it, and with only a breath of air. ([0036](docs/decisions/0036-the-rift-opens-tile-by-tile.md))
- Nothing changes with a jump, and nothing holds up the player: a rift also opens to look and between screens.
  Footprints only in the snow. ([0035](docs/decisions/0035-everything-moves-softly.md))
- The world fills the whole screen and the controls float over it, never over a tile she can walk on in a 12 by 12 maze,
  and never over her on a big map. ([0005](docs/decisions/0005-full-screen-world.md))
- Stages are picked from photos in an album, without stars, and only from the title screen.
  ([0007](docs/decisions/0007-stages-in-a-photo-album.md), [0009](docs/decisions/0009-stages-only-from-the-title-screen.md))
- The pause menu is one short list, and the explanations are in its Guide. ([0008](docs/decisions/0008-a-short-pause-menu.md))
- Restart is in the pause menu. It asks first and then starts fresh. ([0017](docs/decisions/0017-restart-asks-first.md))
- Quit in the pause menu always asks first, also before the first step. ([0047](docs/decisions/0047-quit-asks-first.md))
- Undo is put away for now, and comes back later: `UNDO` in `scripts/main.gd`. ([0045](docs/decisions/0045-undo-is-put-away.md))
- The title screen shows the worlds as landscapes from the side, with the same rift as in the game. ([0010](docs/decisions/0010-landscapes-on-the-title-screen.md))
- The stages are made one at a time with the owner, starting from five. The older ones were taken out. ([0016](docs/decisions/0016-start-again-with-five-stages.md))
- The first part ends with stage 6: four worlds, a river through all of them, and bridges that she crosses by shifting. Still soft, no hazards.
  ([0024](docs/decisions/0024-bridges-over-a-river.md))
- Bridges cross cliffs too. A cliff only blocks her: she cannot fall in. ([0025](docs/decisions/0025-bridges-over-cliffs-too.md))
- The water of the marsh is a swamp with fog. Over lava there is no wood, but a ridge of rock. Each crossing of stage 6 is about one
  thing, and the last one is a calm walk. ([0026](docs/decisions/0026-a-swamp-and-a-ridge-over-lava.md))
- Every world has its own kind of bridge. What grows on it stays at its sides. ([0027](docs/decisions/0027-bridges-of-their-world.md))
- The exit is the light portal: rings of white, blue and gold light under a thin beam. It takes her up and stays lit. It is quiet, but easy to find.
  The arch, the dark portal and the Bifrost are kept but hidden: only the start words `--exits` and `--exit=` show them.
  ([0042](docs/decisions/0042-the-exit-is-the-bifrost.md), [0043](docs/decisions/0043-the-exit-is-the-light-portal.md))
- Finishing everything leads to a small ending of its own, and the title screen does not change after it. ([0018](docs/decisions/0018-an-ending-of-its-own.md))
- The worlds are painted from the map, each at the hour of its landscape on the title screen. Nothing among the walls hides a path.
  ([0019](docs/decisions/0019-worlds-painted-from-the-map.md))
- Space does nothing. E and Q shift, and on computers the shift buttons show these letters. Enter accepts in the menus, and so does
  A on a gamepad, which does not shift. ([0020](docs/decisions/0020-no-space-key.md), [0021](docs/decisions/0021-one-key-for-each-shift.md))
- There is one song, and every world plays it with its own instruments. A shift goes on at the same place in the song.
  ([0028](docs/decisions/0028-one-song-for-all-worlds.md)) It is an old castle by candlelight, soft and in a minor key: never like a boss fight.
  ([0039](docs/decisions/0039-the-castle-by-candlelight.md))
- Alena has a purple dress, and a bow and a scarf in midnight blue. A dark cloak with a hood is kept but hidden:
  only the start word `--cloak` shows it. ([0038](docs/decisions/0038-alena-keeps-her-first-clothes.md), [0046](docs/decisions/0046-a-midnight-bow-and-scarf.md))
- The game icon is Alena on a stack of three worlds: frost, garden and cave. ([0040](docs/decisions/0040-the-game-icon-is-the-stack.md))
- Music and sound effects each have a volume and a switch, on the page Audio. Both are on until the player turns them off.
  ([0034](docs/decisions/0034-music-and-sound-effects-apart.md))
- The gear on the title screen opens the settings: the volumes and the language on one page. ([0044](docs/decisions/0044-settings-behind-a-gear.md))
- The credits open from the title screen, with the licences behind them. Those have to stay in the game.
  ([0029](docs/decisions/0029-credits-from-the-title-screen.md))
- The game is in English and Portuguese. The device decides until the player picks one in the settings.
  ([0041](docs/decisions/0041-english-and-portuguese.md))
- No keys and locked doors. ([0030](docs/decisions/0030-no-keys-and-doors.md))
- No stage builder in the game. Stages are made as text in the Godot editor. ([0031](docs/decisions/0031-no-stage-builder-in-the-game.md))

## Decisions

The reasons behind these rules are in `docs/decisions/`, one file for each decision. Read the record before changing something it
covers, and ask the owner before going against it. When the owner decides something new, or turns something down, add a record;
`docs/decisions/README.md` says when and how.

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
touch, and the layouts for phones, tablets and computers. It takes a little over a minute and ends with "All good."

## Look at it

Tests do not show whether it looks right. Take screenshots after visual changes; `xvfb-run` stands in for a monitor:

```
xvfb-run -a -s "-screen 0 1700x1700x24" godot --rendering-driver opengl3 --audio-driver Dummy --path . \
  --resolution 780x1328 -s tests/screenshot.gd -- 1 Urr /tmp/alena.png
```

That is stage 1 after three steps. Put `title` or `stages` in place of the number for those screens;
on the title, each letter is one shift. `tests/screenshot.gd` explains the other options, such as stopping halfway through a shift.
Useful sizes: `780x1328` phone, `1400x660` with `touch` for a phone on its side, `1000x760` computer.

In another language: add `pt` at the end.

## Texts

Every text for players is in English in the code and has its Portuguese in `translations/pt.po`; the tests tell which are missing.

- A `Label`, a `Button`, a tooltip and `words` of our own buttons translate by themselves. Give them the English text.
- What is drawn by hand, or put together from parts, needs `tr("...")`, and `tr_n()` where it counts something.
- Translate whole sentences, such as "Blocked by a hedge", not words that are put together: other languages change the words around them.
- Portuguese is longer. Look at the screen in both languages.

## Add a new kind of tile

Pick a free letter.

Every tile needs:

1. `scripts/maze.gd`: add the letter to `TILES`, and to the comment at the top.
2. `scripts/rules.gd`: what it does, in `step()`. If it can block the way, also in `solid()`.
3. `scripts/worlds.gd`: name and explanation in `TILES`, and the letter in `ROWS`, in the same order as the rows of `things.png`.
   The exit is not there: each world has its own in the pictures of `Worlds.EXITS`.
   Add it to `HOME` if its icon should not stand on garden ground.
4. `art/things.png`: a new row at the bottom, 40 pixels high, with frames 32 pixels wide. Frames 1 and 2 alternate, so draw both.
   Run the import again.
5. `scripts/map_button.gd`: its colour on the minimaps, in `MARKS`.
6. `scripts/main.gd`: the letter in the list in `_show_elements()`, so the guide explains it.
7. `translations/pt.po`: its name and explanation in Portuguese.
8. `tests/run.gd` and `README.md`: a `rule(...)` check, and a line in the table of map letters.

Only for some tiles:

- **Safe to walk on:** add it to `_safe()` in `scripts/play.gd`. Otherwise holding a direction and tap-to-walk stop beside it,
  which is right for a hazard.
- **Its look or effect changes during play,** like spikes: `_draw_tile()` in `scripts/world_layer.gd`, `describe()` in
  `scripts/play.gd`, and for tiles that open or disappear also `map_button.gd` and `shift_pad.gd`.
- **It has to remember something,** like a switch that was pressed: add it to `State` in `scripts/rules.gd`, copy it in `step()`,
  **and include it in `_id()`**. If `_id()` misses it, nothing crashes, but the solver mixes up different situations and can
  give a wrong shortest way or call a stage impossible. More to remember also makes the solver slower.
- **It costs more than one step:** `solve()` assumes that everything she does is one step, so it needs changing too.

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

The page comes from `addons/loading_screen/loading.html`. It draws the title screen before the game is there, so after a change to
the layout of the title screen, change it there too, and compare the two in a browser with a slowed-down connection.
([0022](docs/decisions/0022-the-loading-screen-is-the-title-screen.md))

To try the result, serve `build/web` with any web server. Opening the file directly does not work.

## GitHub Pages

`.github/workflows/web.yml` tests and exports every pull request, and publishes every push to `main`.
([0011](docs/decisions/0011-github-pages-first.md)) For another version of Godot, change `GODOT` and both checksums there;
they are in `SHA512-SUMS.txt` of the Godot release.

## Playable page

The owner plays the web export on a phone at https://claude.ai/artifact/3aRnY8UXWJd63eYdad3PmW, a private claude.ai artifact.
It is the only page: prototypes go there for the owner to try before anything is committed, so it can be ahead of `main`.

- To update it, export, then replace the files that changed in that same artifact, so the link stays the same.
  Usually those are `index.pck` and `index.html`.
- Godot writes a new `index.html` each time. Before replacing it, carry over the `<title>` and the
  `<meta name="claude:search">` line from the live page, and change them if they no longer fit.

To open a web export at a certain stage, put `"args":["--","--stage=5"]` in `GODOT_CONFIG` in its `index.html`.
`--cloak` there shows Alena in her hidden cloak, and `--exits` a button that goes through the four exits.

## Things that went wrong before

- **Touch counted twice.** Godot also sends the first finger as a mouse, and phones do not always number it 0.
  Godot's own buttons already handle several fingers. A control that reads touch in `_gui_input` must skip events whose
  device is `InputEvent.DEVICE_ID_EMULATION` and follow one finger by its number, as `dpad.gd` and `shift_pad.gd` do.
- **The maze shrank on phones** to make room for buttons. After changing a layout, check several screen sizes.
  The tests do this for every stage on six upright phones and eight other screens.
- **The hint covered the maze when the game opened.** A wrapping `Label` only knows its height a frame too late,
  so `main.gd` measures and draws that text itself.
- **Walls looked like stripes, and forests like a grid,** because each tile drew its own. `scenery.gdshader` now paints the
  whole map at once from its cells, and `Scenery._scatter()` puts things down evenly but not in rows.
- **She seemed to be stuck in a wall** after a shift. She was in a hole of one tile, which she covers completely. The first mazes of
  stage 6 had 74 of them. A maze needs at least two tiles together wherever she can shift to; the tests allow no such hole,
  except where she starts.
- **She seemed to overlap the walls,** though she never did. The wall in front rises over the lower third of her tile and she stood on it,
  and her hair was as wide as the path. Now `FEET` in `world_layer.gd` puts her on the ground that shows, and the paths are painted
  a little wider than their tiles (`WIDER` in `scenery.gd`, `EDGE` in the shader: change both together).
- **The light of a door stayed behind** after a shift into a world without one: a node that stops drawing keeps its last picture.
  Call `queue_redraw()` once more when there is nothing left to draw.
- **Light can be slow on a phone,** so a scenery is painted once and then only shown. Do not make it paint in every frame. What
  moves, such as Alena, the door and its glow, is drawn on top by `world_layer.gd`.
- **Music on the web crackled** whenever the game was busy, because the export has no threads, and giving the browser whole songs froze
  a shift for half a second. `web_music.gd` unpacks small pieces ahead of time. Do not go back to a plain `AudioStreamPlayer` there.
- **A shift could start with a flash.** The rift keeps its last size, so `board.gd` sets it before the first picture of an animation.

## Not finished, or not tested

- No stage has the sky now, so its look was only tried on a map made for that.
- Stages 1 and 2 are drawn by hand, and a search made stages 3 to 5 and both banks of stage 6: it changed walls bit
  by bit and kept what was better, for a good length, one shortest way, few dead ends and no holes of one tile. The search tool is not in the project.
- No stage has ice, poison, herbs or spikes now. The rules, the art and the guide still have them.
- The art has 32 pixels per tile.
- The gamepad buttons are set up but were never tried on a real gamepad.
- Only the web export is set up.

## Ideas for later

Not decided, so ask before building one.

- Switches in one world that open a wall in another
- Cracked floor that breaks after one crossing
- Crates that block or bridge something in the next world
- Enemies
- A power of its own for each world, such as heavy gravity
- Release: itch.io, Steam and Google Play, after trying it out on GitHub Pages
