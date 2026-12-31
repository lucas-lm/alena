# 0028: One song, and every world plays it in its own way

- Status: Accepted, but the one switch became two volumes and two switches with [0034](0034-music-and-sound-effects-apart.md),
  the three notes of a shift went with [0036](0036-the-rift-opens-tile-by-tile.md), and there is another song since
  [0039](0039-the-castle-by-candlelight.md)
- Date: 2026-12-29

## Why

The game had only a few short synthesised sounds and no music. The owner asked for better music and sound effects.

## Decision

The owner tried a prototype and accepted it:

- There is one calm song. Each world plays it with its own instruments: a guitar, a music box and a flute in the garden, glass bells in the
  frost, wood and a low reed in the marsh, a soft piano and ringing stones in the cave, a harp and voices in the sky.
- A shift fades from one to the other at the same place in the song. The song goes on and the world around it changes, as with Alena.
- Every world has its own footsteps, its own bump into a wall, and its own answer to a shift: three notes, rising on the way up and falling on
  the way down. A bridge sounds of wood.
- The title screen and the album have the music of the garden. The ending goes through all worlds with its rift.
- One switch turns music and sounds on and off. They are on until the player turns them off; the owner chose this, so that nobody misses
  the music. In a browser they start with the first tap or key, because it allows no sound before that.
- `tools/sound.py` makes everything, so nothing comes from outside and there are no licences to follow.

## Also considered

- A different song for every world. It would have to start over at every shift, and in stage 6 there are many.

## What follows

- A new world needs its own arrangement, with the same length and speed, and its own steps and bump.
- The music makes the download about 3 MB bigger.
