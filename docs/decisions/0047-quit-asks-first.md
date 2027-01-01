# 0047: Quit asks first

- Status: Accepted
- Date: 2026-12-31

## Why

The owner wants Quit to ask for confirmation. Until now it lost the steps in the stage without a question
([0009](0009-stages-only-from-the-title-screen.md)). The reason was not recorded.

## Decision

- Quit in the pause menu asks with the same page as Restart ([0017](0017-restart-asks-first.md)): "Keep playing" first, then "Quit".
- It always asks. When there are no steps to lose, it only says "Are you sure?".

## Also considered

No question when nothing can be lost, as with Restart. It was built first, and the owner missed the question before the first step.

## What follows

- Restart still does not ask when there is nothing to lose.
- The Quit on the panel after the last stage does not ask. This was not asked for, so change it if it feels inconsistent.
