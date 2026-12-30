# 0007: The stages are photos in an album

- Status: Accepted, but the last, empty place is gone with [0031](0031-no-stage-builder-in-the-game.md)
- Date: 2026-12-27

## Why

The stages were numbered buttons on a plain help sheet. The game needed a real menu, with a title screen and a place to pick
a stage that is nice to look at and clear at first sight.

## Decision

- Each stage is a photo of a piece of its own maze, on plain paper, in reading order. A finished stage has a green tick.
- Alena stands in the photo of the stage she is at. The last, empty place opens the builder.
- There are no stars or other marks for the shortest way. The panel after a stage still tells the number of steps.

## Also considered

- One path winding through the five worlds. The owner found it ugly and the menu not intuitive.
- A gold star for the shortest way. The owner had it removed; the reason is not recorded.

## What follows

- A new stage gets its photo by itself: `take_photos()` in `scripts/stage_album.gd` picks the piece.
- All stages are open from the start, as before. Whether they should unlock one by one was never decided.
