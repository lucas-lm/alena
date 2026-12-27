# 0010: The title screen shows the worlds as landscapes

- Status: Accepted
- Date: 2026-12-27

## Why

The title screen was a small maze seen from above, with the name and the buttons on top. The owner found it not so nice and
asked for a more beautiful one.

## Decision

- Each world is a landscape seen from the side, with Alena in front of the sun or moon. The buttons lie on the ground below her.
- The rift from the game opens around her every few seconds and replaces the landscape with that of a neighbouring world, as in
  [0001](0001-the-world-shifts-not-alena.md). It is slower than in a stage, because here it is only to look at.
- The name is a picture, and the opening of its A is the glowing door of the exit.

## What follows

- A new world needs a landscape too: a picture in `art/title/`, with the strips that `scripts/landscape.gd` describes.
- The stages are still seen from above, so the title no longer shows what a maze looks like.
