# 0036: The rift opens tile by tile

- Status: Accepted, but on a big map a look fills the screen since [0037](0037-big-maps-hide-nothing.md),
  and the exit is no longer a door since [0042](0042-the-exit-is-the-bifrost.md)
- Date: 2026-12-30

## Why

The owner wanted more options for the rift, in its shape, animation and sound, and for how she leaves through the door. The way she went into the
door looked weird: she faded like a ghost, came back into view after that, and floated above the step.

## Decision

The owner mixed them on the playable page and chose:

- **Shape.** The other world comes tile by tile, from her outwards.
- **Edge.** No line. The two worlds run into each other in dots.
- **Movement.** Even, in 0.34 seconds, as before ([0006](0006-a-smooth-shift.md)).
- **Sound.** Only a breath of air, rising on the way up and falling on the way down. The three notes of each world
  ([0028](0028-one-song-for-all-worlds.md)) are gone.
- **The door.** She steps onto it and walks in behind its frame, getting smaller, and stays gone.

The rift is the same for a shift, a look, between screens and on the title screen.

## Also considered

The owner tried these and did not take them; the reasons were not recorded:

- Shapes: the eye there was until now, a drop on water, a tear, a tide, and one of its own for each world.
- Edges: the red line there was until now, gold, the colour of the world, rings, paper.
- Movements: slow and soft, fast and then gentle, turning, swaying.
- Sounds: the breath and three notes there were until now, bells, water, paper, a deep hum.
- Exits: the door closes behind her, she jumps for joy first, she turns into sparks, the world goes dark around the door.

## What follows

- A new world needs no sound of its own for a shift.
- On a big map a look opens a round rift, and the minimaps show the tiles that were at least half open in it.
