# 0040: The game icon is Alena on the stack of worlds

- Status: Accepted, but her bow and scarf are blue since [0046](0046-a-midnight-bow-and-scarf.md)
- Date: 2026-12-31

## Why

The owner asked for a better favicon and did not say what was wrong with it. The old picture was out of date: Alena had no bow and scarf
([0038](0038-alena-keeps-her-first-clothes.md)), and stood in the red eye that the rift no longer has ([0036](0036-the-rift-opens-tile-by-tile.md)).
In a browser tab she was hard to make out.

## Decision

Alena stands on three worlds, one above the other: frost, garden and cave, in the order of the stack ([0014](0014-the-worlds-look-like-a-stack.md)).
The background is dark violet and the corners are round. The owner chose it from pictures; the reason was not recorded.

## Also considered

The owner did not take these, and the reasons were not recorded:

- Her face up close, between the garden by day and the marsh by night.
- Only her red bow, under a night sky.
- Alena from behind, walking into the light of the door.

## What follows

- `python3 tools/art.py icon` draws `icon.png`, and the web export makes the pictures for the tab and the home screen of a phone from it.
- At 16 pixels the worlds are coloured stripes and she is tiny, so it cannot take more detail.
