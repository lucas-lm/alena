# 0034: Music and sound effects each have a volume and a switch

- Status: Accepted, but on the title screen a gear opens the volumes and not a speaker since [0044](0044-settings-behind-a-gear.md)
- Date: 2026-12-30

## Why

[0028](0028-one-song-for-all-worlds.md) gave the game one switch for music and sounds together. The owner wanted finer control.

## Decision

The owner tried a prototype and accepted it:

- The pause menu has a page **Audio**. **Music** and **Sound effects** stand on it, each with a volume in ten steps and a switch.
- The switch turns one off and keeps its volume for later. The owner asked for it in addition to the volume.
- Moving a volume turns it on, and all the way down turns it off. The switch then starts again in the middle.
- The speaker on the title screen opens the same page. It is crossed out only when both are off.
- Both are on and at full volume until the player changes them, as before. Who had turned the sound off still has both off.

## Also considered

- **Sound** as the name of the page. The owner chose Audio.
- SFX, Effects or Sounds instead of Sound effects. SFX is not clear to everybody, and Effects could be about the picture.
- A third volume for everything together. With two there is little to gain, and phones have buttons for it.
- One switch for everything. Then the music cannot be off while the footsteps stay.

## What follows

- Turning everything off takes two taps on the page. Before, it was one tap on the title screen.
- Full volume is `MUSIC_LOUD` and `LOUD` in `scripts/sound.gd`. The player can only make it softer.
- A new kind of sound, such as wind, belongs to one of the two, or needs a volume of its own.
