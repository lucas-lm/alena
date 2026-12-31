# 0041: The game speaks English and Portuguese

- Status: Proposed
- Date: 2026-12-31

## Why

The owner wants the game in more than one language, starting with Portuguese and English only. The language of the device decides at first,
and the player can pick another one.

## Decision

A prototype, for the owner to try:

- A device in any kind of Portuguese gets Portuguese, and every other one gets English. Once the player has picked a language, that one stays.
- A globe next to the speaker on the title screen opens the page **Language**. Each language is written in its own words there, with a tick at
  the one in use. Picking one changes everything at once, through a rift, and closes the page.
- There is one Portuguese, with the words of Brazil.
- The loading screen has the same language as the game.
- English stays in the code and in the stages. `translations/pt.po` has the Portuguese for each text.
- The licences stay in English.

The owner asked for the two languages, the default from the device and a way for the player to choose. The rest was chosen for the prototype,
and the owner has not decided on it yet.

## Also considered

Thought of while making the prototype, and not discussed with the owner yet:

- Language in the pause menu, which should stay short ([0008](0008-a-short-pause-menu.md)), or on the page Audio.
- Flags in place of the names of the languages.
- A name for each text, such as `HINT_1`, with English in a file too.

## What follows

- A new or changed text needs its line in `translations/pt.po`. `tests/run.gd` fails if one is missing, is left over, or does not fit.
- The Portuguese words for the things in the game are in [the glossary](../glossary.md), one for each thing
  ([0032](0032-one-word-for-each-thing.md)). The owner has not looked at them yet.
- The title screen has two buttons in its upper right corner now, so the name moves below them on a few more screen sizes.
- The name of the game is a picture and stays "Alena" in every language.
