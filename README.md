# Alena

A cozy maze game: stand still while the world is swapped around you. Made with Godot 4.8 (standard version).

![Alena in the middle of a shift: a rift opens around her tile by tile, and the snowy world replaces the garden](docs/rift.png)

## Run it

Open Godot, choose Import, pick `project.godot`, then press F5.

## How to play

Reach the glowing exit. A stage has one to five worlds stacked on top of each other, all the same size.
Alena walks in four directions, or **shifts**: she stays on her spot and the world above or below replaces the one around her.
She can only shift to a neighbouring world, and only if that spot is open there.

| | Touch | Keyboard | Gamepad |
|---|---|---|---|
| Walk | Arrow buttons, a swipe, or tap a tile | Arrows or WASD | D-pad |
| Shift | Tap a round button. Holding it only looks: she stays when you let go | E for up, Q for down | RB for up, LB for down |
| Restart | In the menu | R | Y |
| Menu: guide, audio, restart, quit | Button | Esc | |

Restart and Quit ask first, because nothing can bring the steps back.
In the menus, the arrows choose and Enter accepts, or A on a gamepad. Esc goes back.
Under Audio, left and right change a volume, and Enter turns it off and on. The gear on the title screen has the same volumes and the language.
The game is in English and Portuguese. It follows the language of the device, and the gear on the title screen changes it.
Holding a direction keeps her walking, but she stops before ice, poison and spikes.

## Make a stage

A map is text, one letter per tile:

| Letter | Tile | What it does |
|---|---|---|
| `#` | Wall | Blocks walking and shifting |
| `.` | Floor | Safe |
| `S` | Start | Exactly one per stage |
| `E` | Exit | Exactly one per stage |
| `*` | Ice | She slides until something stops her. Shifting onto it is safe |
| `~` | Poison | Six steps left to find a herb or the exit |
| `+` | Herb | Cures poison, and can be used again |
| `x` | Spikes | Down for two steps, up for one |
| `w` | Water | Blocks walking and shifting, but one can see across. At the edge of the map it flows on. A swamp in the marsh, lava in the cave |
| `v` | Cliff | Like water, but a deep drop with rock on its sides |
| `=` | Bridge | Safe, over water or a cliff. Next to them it ends broken, next to ground it reaches the bank. Every world has its own kind; in the cave it is a ridge of rock |

Maps go from the top world to the bottom one, with a blank line between them. The first line names their worlds:
`sky`, `frost`, `garden`, `marsh` or `cave`. Each side is 3 to 24 tiles.
The screen is 12 tiles across; around a smaller map its walls go on to the edges, so 12 by 12 looks best.
With more than 12 the map scrolls: the screen follows Alena, and holding a shift button shows the same part of the other world.
Tap a minimap to see its whole world.

```
@ frost garden
#####
#...#
#####

#####
#S#E#
#####
```

1. Right-click `stages/` > Create New > Resource > `StageData`, and fill in the map in the inspector.
2. Press **Check stage**. It says whether the stage can be solved, and fills in the steps of the shortest way.
3. Open `main.tscn`, select `Main`, and drag the file into **Stages**. It gets its photo in the album by itself.
4. Put its title and hint in `translations/pt.po`, with their translation. Without it they show in English, and the tests say so.

## Change things

- **Walking speed:** open `main.tscn`, select `Play`, and set **Step Time** and **Hold Delay** in the inspector.
- **Keys and gamepad buttons:** Project > Project Settings > Input Map.
- **Art:** repaint the files in `art/` in any pixel editor. Keep their size.
  `worlds/` has one picture for each world: four textures that repeat (ground, its edge, the top and the front of the walls), then
  the things that stand among the walls, then the landmark, the pieces of a bridge and the water. `doors.png` and `windows.png` have one door and one window for the
  shift buttons for each world. The exit is in `exit_light.png`; `doors.png`, `exit_dark.png` and `exit_bifrost.png` are other exits, which the game
  only shows when it is started with `-- --exits` or `-- --exit=1`. `title/` has the name of the game and a landscape for each world. In `alena.png` the columns are
  front, back and side; the rows are standing, one foot forward, the other foot forward, her hair moving, and a blink.
  `alena_cloak.png` has her in a dark cloak. The game only shows it when it is started with `-- --cloak`.
- **All of a world at once:** except for `things.png`, `title/` and the exits of light (`tools/exits.py`), the art is drawn by `tools/art.py` (`python3 tools/art.py garden`, `alena` for her, or `icon` for
  the game icon; needs numpy, scipy and pillow). It overwrites what was painted by hand.
- **Music and sounds:** change the melody, the chords or the instruments in `tools/sound.py` and run it (needs numpy, scipy, soundfile and pyloudnorm).
  How loud each kind of sound is stands in `LOUD` in `scripts/sound.gd`. Your own files work too: give them the same names, and for the
  music the same length in all five.
- **Texts:** they are in English in the code, in `main.tscn` and in the stages. The Portuguese is in `translations/pt.po`, a text file: below each
  English `msgid` stands the `msgstr` that players see. After changing an English text, change its `msgid` too.
- **Another language:** copy `translations/pt.po`, add a line in `scripts/language.gd` and the file under Project > Project Settings > Localization,
  and its few words in `TEXTS` in `addons/loading_screen/loading.html`.
- **Light:** the hour of each world is a line in `LOOKS` in `scripts/scenery.gd`.

## Test it

```
godot --headless --path . --import
godot --headless --path . -s tests/run.gd
```

The first line is needed once after cloning, and again after adding a script or picture outside the editor.

## Export for the web

Project > Export > Web. Godot offers to download the export templates the first time.
The build does not use threads, so it works on GitHub Pages and itch.io.

`.github/workflows/web.yml` does this on GitHub: it tests and exports every pull request, and publishes every push to `main` on
GitHub Pages. It needs one setting, once: Settings > Pages > Source > **GitHub Actions**.

## Where things are

| Files | What is in them |
|---|---|
| `main.tscn`, `theme.tres` | The only scene, and the look of buttons and texts |
| `stages/`, `scripts/stage_data.gd` | The stages, and the resource type with the **Check stage** button |
| `scripts/rules.gd`, `maze.gd` | The rules, the solver and the map format. No drawing or input |
| `scripts/play.gd` | One run: moving, shifting, undo, tap-to-walk |
| `scripts/board.gd`, `world_layer.gd`, `rift.gdshader` | Drawing and animation of the maze |
| `scripts/rift.gd`, `rift.gdshaderinc`, `halo.gdshader` | How a rift opens, what it looks like, and the light that falls out of it |
| `scripts/passage.gd`, `passage.gdshader` | The rift from one screen to the next |
| `scripts/living_light.gd`, `living_light.gdshader`, `door_light.gd` | Cloud shadows, northern lights and haze, and the light of the arch |
| `scripts/warp_light.gd` | The exit: its light, and how it takes her up. Also the two portals |
| `scripts/leaving.gd` | How she walks into the arch |
| `scripts/scenery.gd`, `scenery.gdshader` | Paints a map as one picture: paths, walls, what stands among them, and the light |
| `scripts/air.gd` | What drifts and lives in the air of each world: snow, leaves, butterflies, fireflies |
| `scripts/worlds.gd` | Names, colours and pictures of the worlds and tiles |
| `scripts/main.gd` | Everything that floats over the maze, where it goes on phones and computers, and the pause menu |
| `scripts/tips.gd` | The guided tour of stages 1 and 2: the cards, the curved arrows, the hand that swipes, and the footprints that lead on |
| `scripts/title.gd`, `landscape.gd` | The title screen, the ending, and the worlds seen from the side behind it |
| `scripts/stage_album.gd` | The album to pick a stage from |
| `scripts/credits.gd` | The credits, and the licences that have to come with the game |
| `scripts/dpad.gd`, `shift_pad.gd`, `map_button.gd`, `icon_button.gd` | The arrows, the round shift buttons, the minimaps, the buttons with a pixel icon |
| `scripts/sound.gd`, `web_music.gd` | The music and the sounds, and how the music plays on the web |
| `scripts/volume_bar.gd` | A volume with its switch, on the page Audio |
| `scripts/language.gd`, `translations/` | The languages, and every text in Portuguese |
| `audio/` | One song in five arrangements, one for each world, and the sounds |
| `addons/loading_screen/` | The page of the web export, which shows the loading screen, and the plugin that puts the pictures into it |
| `tools/art.py` | Draws the art of the worlds, the doors, the windows, Alena and the game icon |
| `tools/exits.py` | Draws the exits that are made of light |
| `tools/sound.py` | Composes the music and makes all the sounds |
| `tests/` | The tests, and a script that takes screenshots |
| `.github/workflows/web.yml` | Tests every pull request and publishes `main` on GitHub Pages |
| `docs/glossary.md` | The words we use, and what they mean |
| `docs/decisions/` | What was decided about the game, and why |

Fonts: Pixelify Sans and Atkinson Hyperlegible, both under the SIL Open Font License (see `fonts/`).
