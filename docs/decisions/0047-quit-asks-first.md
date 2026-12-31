# 0047: Quit asks first

- Status: Accepted
- Date: 2026-12-31

## Why

The owner wants Quit to ask for confirmation. Until now it lost the steps in the stage without a question
([0009](0009-stages-only-from-the-title-screen.md)). The reason was not recorded.

## Decision

- Quit in the pause menu asks with the same page as Restart ([0017](0017-restart-asks-first.md)): "Keep playing" first, then "Quit".

## What follows

- As with Restart, there is no question when nothing can be lost: before the first step, and after a finished or lost run.
  This was not asked for, so change it if it feels inconsistent.
- The Quit on the panel after the last stage does not ask either.
