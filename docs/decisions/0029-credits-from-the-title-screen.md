# 0029: The credits open from the title screen

- Status: Accepted
- Date: 2026-12-29

## Why

The game did not say who made it, or that it is made with Godot and with free fonts. Their licences ask for a notice or their text to
come with the game, which matters once it is on itch.io and in stores. The owner asked for credits.

## Decision

The owner saw a prototype and accepted it:

- A small button in the upper left corner of the title screen, opposite the speaker, opens the credits. They look like the album.
- They are short: the game, by Lucas Miranda, the name the owner chose, the art and music, the engine, the fonts, and a thank-you. The licences are on a second page.
- The licences of Godot come from Godot itself, so they stay right with a new version.

## Also considered

- The pause menu. It should stay short ([0008](0008-a-short-pause-menu.md)).
- The ending. It should stay small ([0018](0018-an-ending-of-its-own.md)), and only those who finish the game would see them.

## What follows

- A new font, picture or sound from someone else needs its line in `scripts/credits.gd`, and its licence if that has to be shown.
