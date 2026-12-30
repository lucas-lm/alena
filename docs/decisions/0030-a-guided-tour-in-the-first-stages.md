# 0030: A guided tour in the first stages

- Status: Accepted, for the look of the tour and for stages 1 to 4. Stage 5 is still a prototype
- Date: 2026-12-29

## Why

The owner wants something like a guided tour that teaches the mechanics and ideas of the game, over about five stages. Stages 1 to 5
already bring them in order, but only with one text that goes away at her first step.

## Decision

- The tour is built into the stages that exist. There are no new stages for it.
- It shows more than it tells: a few big words on a card, a curved arrow to the control to use, one to the door, and footprints on the
  ground where she should go. One thing at a time.
- It is calm: slim cream arrows as if drawn by hand, a soft card, and little movement.
- The first tip waits a little over a second, so that the player can look around first. Its arrows come after the card.
- A tip stays until the player has done it, and it never blocks anything.
- Stage 1 teaches to walk, shift, walk past the hedge and shift back.
- On a touch screen its first card is about sliding a finger over the maze, which works like a joystick and which nothing else on the
  screen shows. A small hand slides below her, in place of an arrow to the walking buttons, so there is no extra card for it.
- Stage 2 teaches the stack ([0014](0014-the-worlds-look-like-a-stack.md)) with only two cards: one at the start, with an arrow at the
  small maps, and one after the first shift, which says that worlds cannot be skipped and
  shows it with a crossed out arrow. It does not show the way.
- Stage 3 has one small card, about holding a shift button to look ([0023](0023-holding-only-looks.md)). It stays until the player has
  looked once. The tour says nothing about Undo.
- Stage 4 has no card. It shows its hint, like every stage without tips.
- Stage 5 has one small card, about the small maps that fill in ([0002](0002-big-maps-scroll.md)), with an arrow at them until she walks.
  It stays until the player has opened one.
- Say an idea once, then leave the way to the player. Only stage 1 leads her all along.
- One stage at a time, each after the owner has tried the one before.

## Also considered

- Small texts above the controls, with only a soft glow around the control. That was the first prototype. The owner had something more
  illustrative in mind, with arrows and bigger text.
- Thick golden arrows that bounced, with "Tap!" beside them, words with exclamation marks and a hard black frame. That was the second one.
  The owner liked the idea, but wanted it prettier and a little less flashy, maybe with a curved arrow.
- A card at almost every step of stage 2, with footprints and arrows up to the door. The owner found it too much hand holding.
- "She can only go one world up or down" as the second card. It has to say clearly that skipping is not allowed.
- A tip about Undo in stage 3, after a dead end. The owner does not want one; the reason was not recorded.
- Tapping a tile on the first card too. Three ways to walk at once are too many; the Guide has all of them.
- A card in stage 4 about the small maps. The owner does not want one; the reason was not recorded.
- Five new small stages with one idea each. Stages 1 and 2 would then repeat what was just taught.
- A tutorial of its own on the title screen. Many players would skip it.

## What follows

- The card needs room between the maze and the controls. Where a maze fills the screen it is small, and on a wide screen it is at the right.
  Where there is no room for the arrow either, only the button glows.
- The hints of these stages are only in the Guide now. On a computer the tips name E and Q one at a time, where
  [0020](0020-no-space-key.md) had both in the hint.
- A tip follows from where she is, so it still fits after a detour or Undo. A restart does not repeat what was already done, but opening
  the stage again does.
