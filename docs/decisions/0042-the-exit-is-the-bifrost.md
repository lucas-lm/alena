# 0042: The exit is the Bifrost

- Status: Accepted, but the exit is the light portal and the Bifrost is hidden since [0043](0043-the-exit-is-the-light-portal.md)
- Date: 2026-12-31

## Why

The owner was not totally satisfied with the arch, the door of light that every stage ended with. The exit should still be a real exit, quieter than
before beside what is around it, and yet easy to find and something the player wants to reach.

## Decision

- The exit is the Bifrost: a pool of rainbow light in old stones, with soft lights that rise from it. The light is densest on the ground,
  where it comes from.
- It wakes up when she comes near. A rainbow beam takes her up, and the exit stays lit after she has gone.
- The arch, the dark portal and the light portal are kept, but hidden: only the start words `--exits` and `--exit=` show them.
- Texts for players say "exit" and no longer "door", because it is not a door any more. This changes a word of
  [0032](0032-one-word-for-each-thing.md) and was not discussed with the owner on its own.

## Also considered

The owner tried these on the playable page, in several rounds:

- Other doors. The owner wanted something more creative, which does not have to be a door.
- A gap in the shape of a photo, a balloon, a flower, a cat and a music box. They were not enough of a real exit.
- A ring of sparks, a hole, a gate of runes and a crack in the air. The owner did not take them; the reasons were not recorded.
- A bridge made of a rainbow. It was dropped when the owner went on with the Bifrost and the beam.
- A beam of waving ribbons. It looked like flames.
- An exit that goes out after she has left. The owner wants it to stay.
- The dark portal, violet rings of mist under a thin beam, and the light one in white, blue and gold. The owner keeps both, but not as the default.

## What follows

- `Worlds.EXITS` has all four, and `Worlds.BIFROST` is the one of the game. The tests play the end of a stage with each of them.
- The rainbow is the same in every world. Only the stones around it have the colours of the world.
- The opening of the A in the name on the title screen, and the game icon, still are as they were.
- `python3 tools/exits.py` draws the pictures, and `scripts/warp_light.gd` everything that moves.
