# 0017: Restart asks first, and starts fresh

- Status: Accepted, but Restart is in the pause menu and does not ask after losing since [0045](0045-undo-is-put-away.md)
- Date: 2026-12-28

## Why

A playtest found that Restart, right beside Undo, lost a whole run with one slip.

## Decision

- Restart asks for confirmation, with the button, the R key and the panel after dying.
- After that the stage starts fresh, with nothing to undo.

## Also considered

Undo taking a restart back, without a question. It was built first, and the owner turned it down:
Undo is not supposed to work on a restart. The reason was not recorded.

## What follows

- Before the first step the button is disabled, just like Undo. The owner asked for this.
- There is no question for Replay after a finished stage, because nothing can be lost.
  This was not asked for, so change it if it feels inconsistent.
- "Keep playing" is the first option, so that pressing Space, which also shifts, does not lose the run.
