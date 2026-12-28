# 0023: Holding a shift button only looks

- Status: Accepted
- Date: 2026-12-28

## Why

Holding a round shift button opens a view of the other world, and letting go then shifted there. Only sliding the finger away first
kept Alena where she was. The owner expects the view, but does not want to be moved after only looking.

## Decision

- A short press shifts.
- Holding shows the other world. Letting go closes the view, and she stays.

## What follows

- To shift after a look, press once more.
- A slow tap must not count as holding, or it would do nothing. So the view opens after 0.3 seconds instead of 0.2
  (`PEEK_AFTER` in `scripts/shift_pad.gd`). The owner did not choose this number; change it if taps get lost or the view feels late.
- Sliding away still cancels a press that has not become a look yet.
