# 0004: No keys and doors for now

- Status: Replaced by [0030](0030-no-keys-and-doors.md)
- Date: 2026-12-26

## Why

The owner wanted to see the shifting more clearly, without another mechanic beside it.

## Decision

No stage uses keys and doors, and the builder and the help do not show them.

## Also considered

Removing them completely. The rules, the art and the tests were kept, so that they can come back.

## What follows

- To bring them back, add `k` and `D` to the lists in `scripts/builder.gd` and `scripts/main.gd` again.
- Their art is still the old 16-pixel art, doubled.
