# 0030: A guided tour in the first stages

- Status: Proposed. Stage 1 is a prototype for the owner to try
- Date: 2026-12-29

## Why

The owner wants something like a guided tour that teaches the mechanics and ideas of the game, over about five stages. Stages 1 to 5
already bring them in order, but only with one text that goes away at her first step.

## Decision

- The tour is built into the stages that exist. There are no new stages for it.
- It shows more than it tells: a few big words on a card, a large arrow that points at the control to use, an arrow over the door, and a trail
  on the ground where she should go. One thing at a time.
- A tip stays until the player has done it, and it never blocks anything.
- Stage 1 comes first: walk, shift, walk past the hedge, shift back. The others follow after the owner has tried it.

## Also considered

- Small texts above the controls, with only a soft glow around the control. That was the first prototype. The owner had something more
  illustrative in mind, with arrows and bigger text.
- Five new small stages with one idea each. Stages 1 and 2 would then repeat what was just taught.
- A tutorial of its own on the title screen. Many players would skip it.

## What follows

- The card needs room between the maze and the controls. Stage 1 is small and has it; the larger mazes of stages 3 to 5 have less.
- The hint of stage 1 is only in the Guide now. On a computer its tips name E and Q one at a time, where
  [0020](0020-no-space-key.md) had both in the hint.
- A tip follows from where she is, so it still fits after a detour or Undo. A restart does not repeat what was already done, but opening
  the stage again does.
