# 0031: No stage builder in the game

- Status: Accepted
- Date: 2026-12-30

## Why

While reviewing the glossary, the owner asked to remove the builder, the word and the feature. The reason was not given.

## Decision

The in-game builder is gone, and so is the last, empty place of the album ([0007](0007-stages-in-a-photo-album.md)) that opened it.
The album has the stages and nothing else.

## What follows

- Stages are made as text in the Godot editor, where **Check stage** still tells whether they can be solved.
- A stage that a player built stays on their device as `my_stage.txt`, but nothing reads it any more.
- The builder is still in the history of git, up to commit 1ebd1a8.
