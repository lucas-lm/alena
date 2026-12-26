# 0005: The world fills the screen, the controls float over it

- Status: Accepted
- Date: 2026-12-26

## Why

The maze was a box between panels. The owner wanted to take the look of the game to the next level, and suggested that it
takes the whole screen, with the controls on top. A shift then replaces everything in view, which suits
[0001](0001-the-world-shifts-not-alena.md).

## Decision

- The world fills the whole screen on phones, tablets and computers.
- Controls float over the outer walls of a 12 by 12 maze, never over a tile she can walk on.
- On a big map the controls may cover tiles, but the camera keeps Alena clear of them.
- On a wide screen the world goes on at the sides. On a big map, mist hides it there, which keeps
  [0003](0003-twelve-tiles-across.md).

## Also considered

Filling the width of a wide screen with 12 tiles. A phone on its side would then show only about 6 rows.

## What follows

- Every new control needs a place over the outer walls. `tests/run.gd` checks this on 14 screen sizes.
- On a phone, the controls cover part of a big map ahead of her.
