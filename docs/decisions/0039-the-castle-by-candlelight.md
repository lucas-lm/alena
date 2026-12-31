# 0039: The song is a castle by candlelight

- Status: Accepted
- Date: 2026-12-31

## Why

The owner was not satisfied with the calm song in D major ([0028](0028-one-song-for-all-worlds.md)). The game is cozy, but the music should also be
a little chaotic, and later the owner asked for something inspired by the music of Ragnarok Online.

## Decision

The owner tried several songs on the playable page and chose one about an old castle in the evening:

- It is in D minor and slow, with a verse, a chorus, and brushes instead of drums. The melody is our own.
- As before, every world plays it with its own instruments, and a shift goes on at the same place.
- It replaces the old song everywhere, the title screen and the ending included.

## Also considered

- The first ideas, wilder than the old song: not what the owner was looking for.
- The same castle fast, with an organ and a choir: the owner liked it, but it sounded like the music of a boss fight.
- The castle at the pace of a walk, a road through fields and a dance on a market square. The reasons for not taking them were not recorded.

## What follows

- The song is about 99 seconds long instead of 76, which makes the download about 1.5 MB bigger.
- The sound of a finished stage lost its major third, which rubbed against a song in a minor key.
- `tools/sound.py` makes the song. A new world needs a line in `BAND`.
