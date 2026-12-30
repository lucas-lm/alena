# 0030: A guided tour in the first stages

- Status: Accepted, for stages 1 and 2
- Date: 2026-12-29

## Why

The owner wants something like a guided tour that teaches the mechanics and ideas of the game, over about five stages. Stages 1 to 5
already bring them in order, but only with one text that goes away at her first step.

## Decision

- The tour is built into the stages that exist. There are no new stages for it.
- It shows more than it tells: a few big words on a card, a curved arrow to the control to use, one to the door, and footprints on the
  ground where she should go. One thing at a time.
- It is soft: slim arrows as if drawn by hand, and a card that stands still while it is read.
- It is lively in small ways: a card pops up with one wobble, the arrows push and shake for a moment now and then, and the red cross
  shakes as if to say no.
- Its colours are warm and come from the game: arrows that turn from cream to gold, a card with a golden edge and big words in berry red,
  violet footprints, and a pink trail behind the hand.
- The first tip waits a little over a second, so that the player can look around first. Its arrows come after the card.
- A tip stays until the player has done it, and it never blocks anything.
- Stage 1 teaches to walk, shift, walk past the hedge and shift back.
- On a touch screen its first card is about sliding a finger over the maze, which works like a joystick and which nothing else on the
  screen shows. A small hand slides below her, in place of an arrow to the walking buttons, so there is no extra card for it.
- Stage 2 teaches the stack ([0014](0014-the-worlds-look-like-a-stack.md)) with only two cards: one at the start, with an arrow at the
  small maps, and one after the first shift, which says that worlds cannot be skipped and
  shows it with a crossed out arrow. It does not show the way.
- Only stages 1 and 2 have the tour. That is enough for now. The other stages show their hint, as before.
- Say an idea once, then leave the way to the player. Only stage 1 leads her all along.

## Also considered

- Small texts above the controls, with only a soft glow around the control. That was the first prototype. The owner had something more
  illustrative in mind, with arrows and bigger text.
- Thick golden arrows that bounced, with "Tap!" beside them, words with exclamation marks and a hard black frame. That was the second one.
  The owner liked the idea, but wanted it prettier and a little less flashy, maybe with a curved arrow.
- All of it in cream, beige and plum. The owner wanted it just a little more vibrant. It got more colour first.
- Slow and with hardly any movement. After the new colours the owner wanted it a little faster, with a little more movement and shaking.
- A card at almost every step of stage 2, with footprints and arrows up to the door. The owner found it too much hand holding.
- "She can only go one world up or down" as the second card. It has to say clearly that skipping is not allowed.
- One small card each in stage 3, about holding a button to look, and in stage 5, about the small maps that fill in. Both were made and
  could be played, but the owner decided to keep only stages 1 and 2 for now. They are in the history of git, in 9122a04 and 593af86.
- A tip about Undo in stage 3, after a dead end. The owner does not want one; the reason was not recorded.
- Tapping a tile on the first card too. Three ways to walk at once are too many; the Guide has all of them.
- A card in stage 4 about the small maps. The owner does not want one; the reason was not recorded.
- Five new small stages with one idea each. Stages 1 and 2 would then repeat what was just taught.
- A tutorial of its own on the title screen. Many players would skip it.

## What follows

- The card needs room between the maze and the controls. Stage 1 is small and has it; the larger mazes of stages 3 to 5 have less.
- The hints of these stages are only in the Guide now. On a computer the tips name E and Q one at a time, where
  [0020](0020-no-space-key.md) had both in the hint.
- A tip follows from where she is, so it still fits after a detour or Undo. A restart does not repeat what was already done, but opening
  the stage again does.
