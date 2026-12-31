# 0019: The worlds are painted from the map, each at its own hour

- Status: Accepted, but Alena wears a dark cloak since [0038](0038-alena-in-a-dark-cloak.md)
- Date: 2026-12-28

## Why

The game played well, but the owner wanted it more beautiful, above all the art. The mazes were tiles in rows: paths with square
corners, the same bush or pine on each tile, no light, and buttons that had nothing to do with the worlds.

## Decision

The owner saw mock-ups of six ideas and took all of them, with the proposed choices where there were several:

- **Paths and places.** The paths have soft, worn edges and round corners, and the walls are a hedge, a forest, clouds or rock
  instead of a row of tiles. Every world of a stage has a landmark, such as a pond or a cabin, and big maps have several.
- **Light.** Each world has the hour of its landscape on the title screen: noon in the sky, a cold evening with northern lights in
  the frost, late sun in the garden, dusk in the marsh, and the dark cave. The hour never changes, because steps are the clock
  ([0012](0012-steps-are-the-clock.md)). In the marsh and the cave she also carries a little light.
- **Alena** wears a scarf and a bow in the red of the rift. Each world has its own arch around the glowing door.
- **The shift buttons are round windows** into the other world, as it looks on the title screen, and the small maps hang on one cord,
  which shows the stack ([0014](0014-the-worlds-look-like-a-stack.md)).
- **Small life:** she blinks, her hair moves, and there are birds, butterflies, fireflies and embers.

The rules, the maps and the places of the controls stayed the same.

## Also considered

- Night everywhere, with a lantern: it hides the maze, and a puzzle has to be seen.
- A storybook look with ink outlines: it does not go with the title screen.

## What follows

- A new stage gets its look by itself, landmark included. Nothing is placed by hand.
- A new world needs a picture in `art/worlds/`, a door, a window, a line in `Scenery.LOOKS` and a function that scatters its things.
- Nothing among the walls may hide a path. `Scenery._room()` says how high a thing can be.
