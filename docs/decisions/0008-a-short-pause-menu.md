# 0008: A short pause menu, with the guide on its own page

- Status: Accepted, but "Stages" left the menu with [0009](0009-stages-only-from-the-title-screen.md),
  "Sound" became the page "Audio" with [0034](0034-music-and-sound-effects-apart.md),
  and Restart came before "Quit" with [0045](0045-undo-is-put-away.md)
- Date: 2026-12-27

## Why

The menu during a stage showed its buttons and the explanation of every tile at once. The owner wanted the options stacked,
with the explanations behind an option of their own, and names that are usual in games.

## Decision

- The options stand one below the other: Resume, Guide, Stages, Sound, Quit. Quit goes to the title screen.
- Guide shows the text of the stage, then the tiles that are in it. On a computer it also lists the keys.

## Also considered

- For Guide: Stage elements, How to play, Help, Tips, Legend, Tiles, What's here?
- For Quit: Title screen, Main menu, Home, Exit, Leave stage, Back to start.
- For Stages: Stage select.

The owner chose the names. The reasons are not recorded.

## What follows

- Every option must show without scrolling, also on a phone on its side. `tests/run.gd` checks this.
- The text of a stage is read twice, when it opens and in the guide, so it should still make sense later on.
