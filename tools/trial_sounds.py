"""PROTOTYPE: the sounds to choose from for the rift and the exit. python3 tools/trial_sounds.py makes audio/try_*.wav."""
import numpy as np
from sound import RATE, add, band, below, bass, celesta, chime, felt, marimba, modes, musicbox, room, save, times

def tune(who, notes, gap, r, loud=1.0, start=0.):
    v = np.zeros(1)
    for k, note in enumerate(notes): v = add(v, who(note, .4, r)[:int(1.4 * RATE)] * loud, start + k * gap)
    return v

def air(r, seconds, low, high, up, width=.2):
    t = times(seconds); q = t / seconds; n = r.standard_normal(len(t)); v = np.zeros(len(t))
    for k in range(7):
        at = k / 6; f = low * (high / low) ** (at if up else 1 - at)
        v += band(n, f * .72, f * 1.38) / np.sqrt(f / low) * np.exp(-((q - .1 - at * .6) / width) ** 2)
    v *= np.sin(np.pi * q) ** .8; return v / abs(v).max()

def drop(r, f, seconds=.12):
    s = times(seconds); return np.sin(2 * np.pi * np.cumsum(f * (1 + (s / seconds) ** 2 * 1.3)) / RATE) * np.exp(-s * 30) * np.minimum(s * 400, 1)

for up in (True, False):
    r = np.random.default_rng(90); way = "up" if up else "down"; turn = 1 if up else -1
    save(f"try_bells_{way}", room(add(tune(chime, (74, 81, 86, 88, 93)[::turn], .055, r, .6), tune(celesta, (86, 93, 98)[::turn], .11, r, .3, .03)), 1.8, .5, 6000)[:int(1.9 * RATE)], -16)
    v = air(r, .5, 260, 1300, up) * .3                      # a drop, and rings that run away from it
    for k, f in enumerate((420, 560, 700, 880, 1100)[::turn]): v = add(v, drop(r, f) * (1 - k * .13), .02 + k * .062)
    save(f"try_water_{way}", room(v, 1.0, .5, 2600)[:int(1.4 * RATE)], -16)
    t = times(.42); n = r.standard_normal(len(t)); v = np.zeros(len(t))   # many small rips, closer and closer
    for k in range(46):
        at = .02 + .34 * (k / 46) ** .8; v += n * np.exp(-((t - at) / .0032) ** 2) * r.uniform(.35, 1)
    v = band(v, 900 if up else 700, 6200 if up else 4200) + .3 * air(r, .42, 700, 3000, up)
    save(f"try_paper_{way}", add(v, modes([(150, 1, .06), (290, .5, .04)], .15) * .5, .33), -18)
    v = add(tune(bass, (50, 57), .09, r, .8) if up else tune(bass, (57, 50), .09, r, .8), tune(felt, (62, 69, 74)[::turn], .09, r, .5, .05))
    save(f"try_hum_{way}", room(add(v, air(r, .7, 90, 420, up) * .4), 1.6, .4, 1500)[:int(1.8 * RATE)], -17)
    save(f"try_air_{way}", room(air(r, .6, 300, 1900, up), .7, .25), -21)

r = np.random.default_rng(91)
creak = times(.36); f = 210 + 70 * np.sin(creak * 9) + 25 * r.standard_normal(len(creak)).cumsum() / 60
v = band(np.sign(np.sin(2 * np.pi * np.cumsum(f) / RATE)) * (.6 + .4 * np.sin(creak * 160)), 300, 1500) * np.sin(np.pi * creak / .36) * .10
thud = add(modes([(98, 1, .16), (190, .6, .09), (410, .3, .05)], .4), modes([(1250, .25, .03), (2100, .12, .02)], .1), .045)
save("try_door", room(add(np.pad(v, (int(.76 * RATE), 0)), thud, 1.10), .5, .25, 2200), -17)
v = np.zeros(1)
for k in range(2): v = add(v, tune(musicbox, (86, 90), .06, r, .5), .04 + k * .3)
save("try_joy", room(v, .7, .3)[:int(1.3 * RATE)], -19)
v = np.zeros(1)
for k in range(16): v = add(v, celesta(int(r.choice((86, 88, 90, 93, 98))), .2, r)[:int(.6 * RATE)] * r.uniform(.15, .4), .05 + k * .05)
save("try_sparks", room(v, 1.4, .5, 7000)[:int(1.9 * RATE)], -20)
