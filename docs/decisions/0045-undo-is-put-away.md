# 0045: Undo is put away, and Restart is in the pause menu

- Status: Accepted
- Date: 2026-12-31

## Why

The owner wants the game without Undo for now, to bring it back later, and Restart in the menu instead of on the screen.
The reasons were not recorded.

## Decision

The owner accepted this after a prototype:

- There is no Undo: no button, no key, and no word about it.
- The pause menu is Resume, Guide, Audio, Restart, Quit. Restart does the same as before: it asks first, starts fresh, and is disabled before
  the first step ([0017](0017-restart-asks-first.md)). The R key and Y on a gamepad still work.

## Also considered

- Taking the code of Undo out. The owner wants it back later, so it is only switched off.

## What follows

- `UNDO` in `scripts/main.gd` brings back the button, the key and the texts. `play.gd` can still undo, and the tests check it.
- After losing, the panel only has Restart, and it does not ask: without Undo there is nothing to keep. This changes a part of 0017.
  No stage has a hazard now, so nobody can lose.
- With Undo back, that question comes back too.
- On a wide screen the hint stands in the upper right corner, where the buttons were.
