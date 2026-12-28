# 0021: One key for each shift, shown on the buttons

- Status: Accepted
- Date: 2026-12-28

## Why

[0020](0020-no-space-key.md) took Space out and left three questions open. The owner answered them; the reasons were not recorded.

## Decision

- A on a gamepad accepts in the menus, but does not shift. RB shifts up and LB shifts down.
- On computers the round shift buttons show their keys, E and Q. On touch screens they do not.

## Also considered

A key for the Stages button on the title screen, which can only be clicked or tapped. The owner does not want one.

## What follows

- No button shifts "whichever way is open" any more, so the notes about two open or two blocked worlds are gone.
- `KEYS` in `scripts/shift_pad.gd` has the letters. Change it together with the input map.
