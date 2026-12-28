# 0020: Space is not a control

- Status: Accepted, but A on a gamepad no longer shifts and the letters are on the buttons with [0021](0021-one-key-for-each-shift.md)
- Date: 2026-12-28

## Why

Space shifted only when one neighbouring world was open. With both open it said "Two worlds are open. Pick one." and nothing moved.
A playtest found that this happens at 12 of the 25 shifts on the shortest ways through stages 2 to 5. The owner decided to
remove Space completely from the controls.

## Decision

- E shifts up and Q shifts down, from stage 1 on. The hint of stage 1 on a computer and the guide say so.
- In the menus, Enter accepts.

## Also considered

A clearer message, with a small E and Q on the round shift buttons on computers. The owner chose to remove Space instead,
and did not say anything about the letters on the buttons.

## What follows

- "Completely" was taken to include the menus. The owner was not asked about them on their own.
- A on a gamepad still does what Space did, because only Space was mentioned.
- Godot's own `ui_accept` has Space too, so `project.godot` lists it with Enter alone.
- [0017](0017-restart-asks-first.md) gives Space as the reason why "Keep playing" comes first. The order stays: the first option should be the harmless one.
