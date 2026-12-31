# 0009: Stages are picked only from the title screen

- Status: Accepted, but the last stage leads to an ending with [0018](0018-an-ending-of-its-own.md),
  and Quit asks first since [0047](0047-quit-asks-first.md)
- Date: 2026-12-27

## Why

The game is a progression from one stage to the next. The owner found "Stages" in the menu during a stage not natural:
a player should be able to pick a certain stage, but only from the first screen.

## Decision

- The pause menu is Resume, Guide, Sound, Quit. This changes the list in [0008](0008-a-short-pause-menu.md).
- After a stage come Next stage and Replay. After the last one, which has no next stage, Replay and Quit.
- The album opens from the title screen, and going back from it always leads there.

## Also considered

Keeping "Stages" in the pause menu and in the panel after a stage, as it was in 0008.

## What follows

- Going to another stage takes one more tap: Quit, then Stages. Watch whether that is too long for somebody who is stuck.
- Quitting loses the steps in the current stage, without a question first. Continue opens that stage again from its start.
