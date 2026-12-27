# Decisions

Each file here is one decision about Alena, whether about the game, its look or its code: what was decided, why, and what follows from it.
`AGENTS.md` has the short rules to follow. The reasons are here.

| Nr. | Decision | Status |
|---|---|---|
| [0001](0001-the-world-shifts-not-alena.md) | The world shifts, not Alena | Accepted |
| [0002](0002-big-maps-scroll.md) | Big maps scroll | Accepted |
| [0003](0003-twelve-tiles-across.md) | Always 12 tiles across | Accepted |
| [0004](0004-no-keys-and-doors-for-now.md) | No keys and doors for now | Accepted, for now |
| [0005](0005-full-screen-world.md) | The world fills the screen, the controls float over it | Accepted |
| [0006](0006-a-smooth-shift.md) | The shift is one smooth opening | Accepted |
| [0007](0007-stages-in-a-photo-album.md) | The stages are photos in an album | Accepted |
| [0008](0008-a-short-pause-menu.md) | A short pause menu, with the guide on its own page | Accepted, changed in part by 0009 |
| [0009](0009-stages-only-from-the-title-screen.md) | Stages are picked only from the title screen | Accepted |
| [0010](0010-landscapes-on-the-title-screen.md) | The title screen shows the worlds as landscapes | Proposed |
| [0011](0011-github-pages-first.md) | The game is on GitHub Pages first | Accepted |

## When to write one

Write one when the owner decides something that a later session could undo without knowing, above all when something was
tried and turned down. Not for bugs, for how the code works, or for ideas that are still open: those stay in `AGENTS.md`.

## How

1. Copy `template.md` to the next number, such as `0007-short-name.md`, and keep it to about half a page.
2. Write only reasons that were given. If one was not, say so.
3. Add it to the table above. If it leads to a rule that must always be followed, add one line with a link to `AGENTS.md`.
4. The status is **Proposed** until the owner agrees, then **Accepted**.
5. Do not rewrite an accepted decision when it changes. Write a new one, and set the old one to **Replaced by** with a link.
