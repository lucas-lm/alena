# Decisions

Each file here is one decision about Alena, whether about the game, its look or its code: what was decided, why, and what follows from it.
`AGENTS.md` has the short rules to follow. The reasons are here.

| Nr. | Decision | Status |
|---|---|---|
| [0001](0001-the-world-shifts-not-alena.md) | The world shifts, not Alena | Accepted |
| [0002](0002-big-maps-scroll.md) | Big maps scroll | Accepted, changed in part by 0031 and 0037 |
| [0003](0003-twelve-tiles-across.md) | Always 12 tiles across | Accepted |
| [0004](0004-no-keys-and-doors-for-now.md) | No keys and doors for now | Replaced by 0030 |
| [0005](0005-full-screen-world.md) | The world fills the screen, the controls float over it | Accepted |
| [0006](0006-a-smooth-shift.md) | The shift is one smooth opening | Accepted |
| [0007](0007-stages-in-a-photo-album.md) | The stages are photos in an album | Accepted, changed in part by 0031 |
| [0008](0008-a-short-pause-menu.md) | A short pause menu, with the guide on its own page | Accepted, changed in part by 0009, 0034 and 0045 |
| [0009](0009-stages-only-from-the-title-screen.md) | Stages are picked only from the title screen | Accepted, changed in part by 0018 and 0047 |
| [0010](0010-landscapes-on-the-title-screen.md) | The title screen shows the worlds as landscapes | Accepted |
| [0011](0011-github-pages-first.md) | The game is on GitHub Pages first | Accepted |
| [0012](0012-steps-are-the-clock.md) | Steps are the clock of the world | Accepted |
| [0013](0013-the-first-stage-is-about-the-shift.md) | The first stage is about the shift | Accepted |
| [0014](0014-the-worlds-look-like-a-stack.md) | The worlds look like a stack, and stage 2 teaches it | Accepted |
| [0015](0015-real-mazes-before-the-hazards.md) | Real mazes before the hazards | Accepted |
| [0016](0016-start-again-with-five-stages.md) | Start again with five stages | Accepted |
| [0017](0017-restart-asks-first.md) | Restart asks first, and starts fresh | Accepted, changed in part by 0045 |
| [0018](0018-an-ending-of-its-own.md) | An ending of its own | Accepted |
| [0019](0019-worlds-painted-from-the-map.md) | The worlds are painted from the map, each at its own hour | Accepted |
| [0020](0020-no-space-key.md) | Space is not a control | Accepted, changed in part by 0021 |
| [0021](0021-one-key-for-each-shift.md) | One key for each shift, shown on the buttons | Accepted |
| [0022](0022-the-loading-screen-is-the-title-screen.md) | The loading screen is the title screen | Accepted |
| [0023](0023-holding-only-looks.md) | Holding a shift button only looks | Accepted |
| [0024](0024-bridges-over-a-river.md) | Bridges over a river, for the last stage of the first part | Accepted, changed in part by 0026 |
| [0025](0025-bridges-over-cliffs-too.md) | Bridges cross cliffs too, not only rivers | Accepted, changed in part by 0026 |
| [0026](0026-a-swamp-and-a-ridge-over-lava.md) | A swamp in the marsh, a ridge of rock over the lava, and a calm last crossing | Accepted |
| [0027](0027-bridges-of-their-world.md) | Every world has its own kind of bridge | Accepted |
| [0028](0028-one-song-for-all-worlds.md) | One song, and every world plays it in its own way | Accepted, changed in part by 0034, 0036 and 0039 |
| [0029](0029-credits-from-the-title-screen.md) | The credits open from the title screen | Accepted |
| [0030](0030-no-keys-and-doors.md) | No keys and doors at all | Accepted |
| [0031](0031-no-stage-builder-in-the-game.md) | No stage builder in the game | Accepted |
| [0032](0032-one-word-for-each-thing.md) | One word for each thing | Accepted, changed in part by 0042 |
| [0033](0033-a-guided-tour-in-the-first-stages.md) | A guided tour in the first stages | Accepted, for stages 1 and 2 |
| [0034](0034-music-and-sound-effects-apart.md) | Music and sound effects each have a volume and a switch | Accepted, changed in part by 0044 |
| [0035](0035-everything-moves-softly.md) | Everything moves softly | Accepted, changed in part by 0042 |
| [0036](0036-the-rift-opens-tile-by-tile.md) | The rift opens tile by tile | Accepted, changed in part by 0037 and 0042 |
| [0037](0037-big-maps-hide-nothing.md) | Big maps hide nothing | Accepted |
| [0038](0038-alena-keeps-her-first-clothes.md) | Alena keeps her first clothes, and a dark cloak is hidden | Accepted, changed in part by 0046 |
| [0039](0039-the-castle-by-candlelight.md) | The song is a castle by candlelight | Accepted |
| [0040](0040-the-game-icon-is-the-stack.md) | The game icon is Alena on the stack of worlds | Accepted, changed in part by 0046 |
| [0041](0041-english-and-portuguese.md) | The game speaks English and Portuguese | Accepted, changed in part by 0044 |
| [0042](0042-the-exit-is-the-bifrost.md) | The exit is the Bifrost | Accepted, changed in part by 0043 |
| [0043](0043-the-exit-is-the-light-portal.md) | The exit is the light portal | Accepted |
| [0044](0044-settings-behind-a-gear.md) | Settings behind a gear on the title screen | Accepted |
| [0045](0045-undo-is-put-away.md) | Undo is put away, and Restart is in the pause menu | Accepted |
| [0046](0046-a-midnight-bow-and-scarf.md) | Her bow and scarf are midnight blue | Accepted |
| [0047](0047-quit-asks-first.md) | Quit asks first | Accepted |

## When to write one

Write one when the owner decides something that a later session could undo without knowing, above all when something was
tried and turned down. Not for bugs, for how the code works, or for ideas that are still open: those stay in `AGENTS.md`.

## How

1. Copy `template.md` to the next number, such as `0007-short-name.md`, and keep it to about half a page.
2. Write only reasons that were given. If one was not, say so.
3. Add it to the table above. If it leads to a rule that must always be followed, add one line with a link to `AGENTS.md`.
4. The status is **Proposed** until the owner agrees, then **Accepted**.
5. Do not rewrite an accepted decision when it changes. Write a new one, and set the old one to **Replaced by** with a link.
