# 0025: Bridges cross cliffs too, not only rivers

- Status: Accepted
- Date: 2026-12-28

## Why

After trying the river of stage 6 ([0024](0024-bridges-over-a-river.md)), the owner said that bridges can go over cliffs as well.

## Decision

The owner tried a prototype and accepted it:

- A cliff is a tile of its own. It blocks walking and shifting, like water, and does not hurt her. The same bridge crosses both.
- In stage 6 the frost has a cliff instead of icy water, at the same place. The other three worlds keep their rivers.
  The last bridge climbed from the lava to the top world. With [0026](0026-a-swamp-and-a-ridge-over-lava.md) it no longer does.

## Also considered

Not discussed yet.

## What follows

- Every world has a look for a cliff, but only the one in the frost is in a stage.
- Falling is not possible. A cliff that is dangerous would be a hazard and needs a decision of its own.
