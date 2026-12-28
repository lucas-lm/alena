# 0025: Bridges cross cliffs too, not only rivers

- Status: Accepted
- Date: 2026-12-28

## Why

After trying the river of stage 6 ([0024](0024-bridges-over-a-river.md)), the owner said that bridges can go over cliffs as well.

## Decision

- A cliff is a tile of its own. It blocks walking and shifting, like water, and does not hurt her. The same bridge crosses both.
- In stage 6 the frost has a cliff instead of icy water, at the same place. The other three worlds keep their rivers.
  The last bridge climbs from the lava to the top world, so it ends high above a drop. The way through the stage is the same.

## Also considered

Nothing else. The owner tried the prototype and kept it.

## What follows

- Every world has a look for a cliff, but only the one in the frost is in a stage.
- Falling is not possible. A cliff that is dangerous would be a hazard and needs a decision of its own.
