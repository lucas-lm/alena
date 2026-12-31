# 0035: Everything moves softly

- Status: Accepted, but the exit is no longer a door she walks into since [0042](0042-the-exit-is-the-bifrost.md)
- Date: 2026-12-30

## Why

The owner asked for better animations, transitions and visuals in general. A lot still jumped from one picture to the next: looking into
another world on a small map, Undo, Restart, the next stage, and the panel after a stage. The light stood completely still.

## Decision

The owner tried six groups of changes, each with its own switch, and kept all of them:

- **Walking.** A small hop, a little dust, and Undo that glides back. She leaves footprints only in the snow. They fade with her steps, not with
  time ([0012](0012-steps-are-the-clock.md)).
- **Shift and look.** The rift casts a warm light on the old world. The world above comes down to her and the one below comes up, like a
  stack ([0014](0014-the-worlds-look-like-a-stack.md)). Looking opens and closes a rift too, and undoing a shift closes it.
- **Between screens.** A rift leads from one screen to the next, and into the next stage. It replaces the dark curtain, which is only left
  for the first screen and before the ending.
- **The door.** Its light breathes, sparks rise from it, and at the end of a stage she walks into it.
- **Living light.** Cloud shadows, northern lights, haze and a glow drift over the worlds. The hour of a world still never changes
  ([0019](0019-worlds-painted-from-the-map.md)).
- **Album and sheets.** The photos ([0007](0007-stages-in-a-photo-album.md)) are held by tape and laid down one by one, with the garden in faded
  ink below them. Sheets and panels fade in.

## Also considered

- Footprints in the other worlds too. The owner wants them only in the snow; the reason was not recorded.
- Photos that lie a little askew in the album. Their edges came out jagged, so this never reached the owner.

## What follows

- The shift still takes 0.34 seconds, without pauses, shaking or flying bits ([0006](0006-a-smooth-shift.md)). On a phone it now uses all of that time.
- Nothing here holds up the player: a press in the middle of it counts at once.
- Living light draws the whole screen in every frame. It has not been measured on a phone; if the game is slow there, look at it first.
