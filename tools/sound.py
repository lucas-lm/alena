"""Composes the music and makes all sounds of the game into audio/.

    pip install numpy scipy soundfile pyloudnorm
    python3 tools/sound.py            # everything
    python3 tools/sound.py music      # only the song, or: effects

The game does not need this file. It is here so that the song or a sound can be changed.

There is one song with five arrangements, one for each world. They have the same length, speed, chords and melody, so
the game can go from one to another at any moment (scripts/sound.gd). To keep it that way, change PARTS for all worlds
together; what is different is only who plays, in BAND.

The song is in D minor. The sounds you hear all the time only use D, E and A, which fit nearly all of its chords.
"""
import sys
from multiprocessing import Pool
from pathlib import Path
import numpy as np
import soundfile as sf
import pyloudnorm
from scipy import signal

OUT = Path(__file__).resolve().parent.parent / "audio"
RATE = 32000
LOUD = -21.0                       # how loud each arrangement is, in LUFS

# ---- The song: an old castle in the evening. It repeats without a seam ----

NAMES = dict(C=0, D=2, E=4, F=5, G=7, A=9, B=11)
def pitch(name): return NAMES[name[0]] + {"#": 1, "b": -1}.get(name[1:-1], 0) + 12 * (int(name[-1]) + 1)
def line(text):
    """"D5 F5:.5 -:2" gives notes with their beats; one beat without a number, and - is a rest."""
    out = []
    for word in text.replace("|", " ").split():
        n, _, b = word.partition(":"); out.append((None if n == "-" else pitch(n), float(b or 1)))
    return out

# the bass, and the notes above it
CHORD = dict(Dm9=("D2", "F3 C4 E4 A4"), Bb7=("Bb1", "F3 A3 D4 F4"), F7=("F1", "G3 A3 C4 E4"), C9=("C2", "G3 B3 D4 E4"), Gm9=("G1", "F3 A3 Bb3 D4"), As=("A1", "A3 D4 E4 A4"), Am7=("A1", "G3 B3 C4 E4"),
    A7=("A1", "G3 C#4 E4 A4"), Gm=("G2", "G3 Bb3 D4 G4"), C=("C2", "G3 C4 E4 G4"), F=("F2", "A3 C4 F4 A4"))
BREAK = ("Dm9 Gm C F", "D5:.5 F5:.5 A5:.5 C6:.5 A5:.5 F5:.5 D5:.5 A4:.5 | D5:.5 G5:.5 Bb5:.5 D6:.5 Bb5:.5 G5:.5 D5:.5 Bb4:.5 | C5:.5 E5:.5 G5:.5 C6:.5 G5:.5 E5:.5 C5:.5 G4:.5 | C5:.5 F5:.5 A5:.5 C6:.5 A5:2")
VERSE = ("Dm9 Bb7 F7 C9 Dm9 Gm9 Bb7 As,Am7", "D5 A5:1.5 -:.5 G5:.5 F5:.5 | D5:1.5 E5:.5 F5:1.5 -:.5 | A5 C6:1.5 -:.5 Bb5:.5 A5:.5 | G5:2 E5 - | D5 A5:1.5 -:.5 C6:.5 A5:.5 | Bb5:1.5 A5:.5 G5 F5 | F5:.5 G5:.5 A5 D5 F5 | E5:2.5 -:1.5")
CHORUS = ("Bb7 C9 Am7 Dm9 Bb7 C9 Gm9 As,A7", "D6:1.5 C6:.5 A5 F5 | G5:1.5 A5:.5 G5 E5 | C6:1.5 A5:.5 G5 E5 | F5:.5 E5:.5 D5 A5:2 | D6:1.5 C6:.5 A5 D6 | E6:1.5 D6:.5 C6 G5 | Bb5 A5:.5 G5:.5 F5 D5 | E5:2 C#5 -")
# how lively: 0 calm, 1 with the brushes, 2 with a second voice; beats a minute; which one of "lead" in BAND plays the melody; the chords and the melody
PARTS = [(0, 86, 2, *BREAK), (1, 86, 0, *VERSE), (1, 88, 1, *CHORUS), (1, 86, 0, *VERSE), (2, 88, 1, *CHORUS)]
SWING = .57                        # how much of a beat its first half takes

class Song:
    def __init__(s):
        s.tune, s.chords, s.levels, s.bars, s.beats, speeds = [], [], [], [], 0., []
        for level, speed, who, chords, tune in PARTS:
            s.levels.append((s.beats, level, who)); speeds.append((s.beats, speed)); at = s.beats
            for bar in chords.split():
                parts = bar.split(","); s.bars.append(at)
                for name in parts: low, notes = CHORD[name]; s.chords.append((at, 4 / len(parts), [pitch(n) for n in notes.split()], pitch(low))); at += 4 / len(parts)
            b = s.beats
            for note, beats in line(tune):
                if note: s.tune.append((b, beats, note))
                b += beats
            assert abs(b - at) < 1e-6, (b, at)
            speeds.append((at - 1, speed)); s.beats = at
        s.fine = np.arange(0, s.beats + 1e-9, 1 / 48); at, speed = zip(*speeds, (s.beats, speeds[0][1]))
        s.where = np.concatenate([[0], np.cumsum(60 / np.interp(s.fine, at, speed)[:-1] / 48 * RATE)]); s.long = int(round(s.where[-1]))      # in dots of sound
    def at(s, beat):
        beat = beat % s.beats; half = beat % 1; return np.interp(beat - half + (half * 2 * SWING if half < .5 else SWING + (half - .5) * 2 * (1 - SWING)), s.fine, s.where)
    def seconds(s, beat, beats):
        end = beat + beats; return max((s.at(end) + (s.long if end % s.beats < beat % s.beats else 0) - s.at(beat)) / RATE, .05)
    def level(s, beat): return [l for l in s.levels if l[0] <= beat + .01][-1]


# ---- Instruments: each gives one note, from its pitch and how many seconds it is held ----

def hertz(note): return 440.0 * 2 ** ((note - 69) / 12)
def times(seconds): return np.arange(int(seconds * RATE)) / RATE

def struck(note, partials, attack=.003, tick=0., rng=None):
    """Something that is hit or plucked. partials: how many times the pitch, how loud, and the seconds until it has almost died away."""
    t = times(max(p[2] for p in partials) * 1.25); f = hertz(note); v = np.zeros(len(t))
    for ratio, loud, ring in partials:
        if f * ratio < RATE * .45: v += loud * np.sin(2 * np.pi * f * ratio * t) * np.exp(-t * 4.6 / ring)
    if tick and rng is not None: v += tick * band(rng.standard_normal(len(t)), 900, 5000) * np.exp(-t * 260)
    return v * np.minimum(t / attack, 1) * np.minimum((t[-1] - t) * 40, 1)

def ring(note, seconds): return seconds * 2 ** ((69 - note) / 24)          # low strings and bars ring longer

def guitar(note, held, rng):
    where = .23
    return struck(note, [(k * (1 + .00012 * k * k), abs(np.sin(np.pi * k * where)) / k ** 1.35, ring(note, 1.9) / k ** .55) for k in range(1, 10)], .004, .05, rng)
def harp(note, held, rng): return struck(note, [(k, abs(np.sin(np.pi * k * .38)) / k ** 1.6, ring(note, 2.4) / k ** .5) for k in range(1, 8)], .006, .02, rng)
def musicbox(note, held, rng): return struck(note, [(1, 1, ring(note, 1.7)), (2, .10, .8), (3.0, .16, .45), (5.95, .06, .16)], .002, .05, rng)
def celesta(note, held, rng): return struck(note, [(1, 1, ring(note, 2.6)), (1.003, .35, ring(note, 2.6)), (2, .22, 1.5), (4, .16, .8), (6.0, .05, .3)], .003, .02, rng)
def marimba(note, held, rng): return struck(note, [(1, 1, ring(note, .75)), (3.93, .20, .16), (9.2, .05, .05)], .003, .05, rng)
def felt(note, held, rng): return struck(note, [(k * (1 + .0003 * k * k), 1 / k ** 1.9, ring(note, 2.9) / k ** .45) for k in range(1, 7)] + [(1.0025, .4, ring(note, 2.9))], .012, .012, rng)
def chime(note, held, rng): return struck(note, [(1, 1, 2.6), (2.0, .3, 1.5), (3.0, .13, .9), (4.02, .07, .5)], .004, .03, rng)
def pizz(note, held, rng): return struck(note, [(k, 1 / k ** 1.5, ring(note, .55) / k ** .5) for k in range(1, 7)], .005)

def blown(note, held, rng, partials, breath, attack, wide=.0035):
    t = times(held + .22); late = np.clip((t - .25) / .5, 0, 1); f = hertz(note)
    turn = np.cumsum(f * (1 + wide * late * np.sin(2 * np.pi * 4.7 * t + rng.random() * 6) - .012 * np.exp(-t * 40))) / RATE
    v = sum(a * np.sin(2 * np.pi * k * turn) for k, a in partials if f * k < RATE * .45)
    v += breath * band(rng.standard_normal(len(t)), f * .9, min(f * 2.4, RATE * .45)) * (1 + 2 * np.exp(-t * 14))
    return v * np.minimum(t / attack, 1) ** 1.3 * np.clip((t[-1] - t) / .2, 0, 1) ** 1.4 * (1 - .18 * np.clip(t / max(held, .01), 0, 1))
def flute(note, held, rng): return blown(note, held, rng, [(1, 1), (2, .16), (3, .06), (4, .015)], .10, .07)
def reed(note, held, rng): return blown(note, held, rng, [(1, 1), (2, .05), (3, .34), (4, .03), (5, .15), (7, .05)], .03, .05, .0025)

def harpsichord(n, held, r):
    v = struck(n, [(k * (1 + .00006 * k * k), abs(np.sin(np.pi * k * .13)) / k ** .55, ring(n, 1.5) / k ** .35) for k in range(1, 15)] + [(2.004 * k, .35 / k ** .8, ring(n, 1.1) / k ** .4) for k in range(1, 6)], .0015, .06, r)
    t = np.arange(len(v)) / RATE; return below(v * np.where(t < held, 1, np.exp(-(t - held) * 16)), 5200)      # the damper falls
def fiddle(n, held, r):
    t = times(held + .16); f = hertz(n); late = np.clip((t - .14) / .25, 0, 1); turn = np.cumsum(f * (1 + .006 * late * np.sin(2 * np.pi * 5.8 * t + r.random() * 6) - .025 * np.exp(-t * 38))) / RATE
    def body(q): return .35 + np.exp(-((q - 480) / 190) ** 2) + .9 * np.exp(-((q - 1150) / 380) ** 2) + .45 * np.exp(-((q - 2700) / 700) ** 2)
    v = sum(body(f * k) / k ** 1.05 * np.sin(2 * np.pi * k * turn + k) for k in range(1, 14) if f * k < 6500) + .05 * band(r.standard_normal(len(t)), 1500, 5000) * (1 + 3 * np.exp(-t * 30))
    return v * np.minimum(t / .035, 1) * np.clip((t[-1] - t) / .14, 0, 1) ** 1.3 * (.75 + .25 * np.sin(np.pi * np.clip(t / held, 0, 1)))
def organ(n, held, r):
    t = times(held + .14); f = hertz(n); v = sum(a * np.sin(2 * np.pi * f * k * (1 + d) * t + k) for k, a, d in ((1, 1, 0), (1, .5, .002), (2, .6, .001), (3, .25, 0), (4, .35, -.001), (6, .12, 0), (8, .12, .001)) if f * k < 7000)
    return (v + .04 * band(r.standard_normal(len(t)), f, min(f * 4, 9000))) * np.minimum(t / .025, 1) * np.clip((t[-1] - t) / .13, 0, 1)
def saw(n, held, r):
    """A singing saw: it slides up to its note."""
    t = times(held + .2); f = hertz(n) * 2 ** (-np.exp(-t * 22) / 12); turn = np.cumsum(f * (1 + .011 * np.clip(t / .2, 0, 1) * np.sin(2 * np.pi * 6.1 * t))) / RATE
    return (np.sin(2 * np.pi * turn) + .13 * np.sin(4 * np.pi * turn) + .05 * np.sin(6 * np.pi * turn)) * np.minimum(t / .05, 1) * np.clip((t[-1] - t) / .18, 0, 1) ** 1.4

def epiano(n, held, r):
    """An electric piano: a soft tone with a little tine at its start."""
    t = times(min(held, 2.5) + .25); f = hertz(n); w = 2 * np.pi * f * t; v = np.sin(w + 1.1 * np.exp(-t * 3.2) * np.sin(w)) + .10 * np.exp(-t * 16) * np.sin(14 * w if f * 14 < 9000 else 7 * w)
    return v * np.exp(-t * 1.5) * np.minimum(t / .004, 1) * np.clip((t[-1] - t) / .2, 0, 1)
def panflute(n, held, r):
    t = times(.05); return add(blown(n, held, r, [(1, 1), (2, .10), (3, .13), (5, .03)], .16, .05, .006), .25 * band(r.standard_normal(len(t)), hertz(n) * 1.5, 6000) * np.exp(-t * 60))
def fretless(n, held, r):
    t = times(min(held, 1.4) + .12); f = hertz(n); turn = 2 * np.pi * np.cumsum(f * (1 - .03 * np.exp(-t * 30))) / RATE
    return (np.sin(turn) + .55 * np.sin(2 * turn) * np.exp(-t * 3) + .30 * np.sin(3 * turn) * np.exp(-t * 5) + .12 * np.sin(5 * turn) * np.exp(-t * 9)) * np.exp(-t * 1.3) * np.minimum(t / .006, 1) * np.clip((t[-1] - t) / .1, 0, 1)

def pad(note, held, rng, bright=1.0, vowel=0):
    """Many soft voices, slowly in and out. Two sides."""
    t = times(held + 1.6); f = hertz(note); sides = []
    for side in range(2):
        v = np.zeros(len(t))
        for voice in range(3):
            tune = f * 2 ** ((voice - 1) * 5 / 1200 + rng.normal(0, 1.2) / 1200); phase = rng.random() * 6.28
            for k in range(1, 9):
                if tune * k > 7000: break
                a = 1 / k ** 1.25 * np.exp(-(tune * k / (900 * bright)) ** 1.2)
                if vowel: a *= .35 + 1.3 * np.exp(-((tune * k - 620) / 230) ** 2) + .8 * np.exp(-((tune * k - 1150) / 260) ** 2)
                v += a * np.sin(2 * np.pi * tune * k * t + phase * k)
        sides.append(v * (1 + .10 * np.sin(2 * np.pi * .23 * t + side * 2 + phase)))
    shape = np.minimum(t / .9, 1); shape = np.sin(shape * np.pi / 2) ** 2 * np.sin(np.clip((t[-1] - t) / 1.5, 0, 1) * np.pi / 2) ** 2
    return np.array(sides) * shape

def band(v, low, high): return signal.sosfilt(signal.butter(2, [max(low, 20), min(high, RATE * .49)], "bandpass", fs=RATE, output="sos"), v)
def below(v, high): return signal.sosfiltfilt(signal.butter(2, high, "lowpass", fs=RATE, output="sos"), v)

def drum(r, kind, deep=1.):
    t = times(.45); n = r.standard_normal(len(t))
    if kind == "kick": return np.tanh(1.8 * np.sin(2 * np.pi * np.cumsum(deep * (50 + 130 * np.exp(-t * 42))) / RATE) * np.exp(-t * 11)) + .12 * band(n, 1500, 5000) * np.exp(-t * 180)
    if kind == "snare": return np.tanh(1.5 * (.9 * band(n, 1100, 7500) * np.exp(-t * 19) + modes([(195 * deep, 1, .11), (335 * deep, .5, .07)], .45)))
    if kind == "ghost": return .8 * band(n, 1300, 6000) * np.exp(-t * 45) + modes([(205 * deep, .7, .05)], .45)
    if kind == "hat": return band(n, 6500, 14500) * np.exp(-t * 75)
    if kind == "open": return band(n, 6000, 14000) * np.exp(-t * 13)
    if kind == "low": return np.sin(2 * np.pi * np.cumsum(deep * (105 + 40 * np.exp(-t * 30))) / RATE) * np.exp(-t * 10) + .1 * band(n, 600, 2500) * np.exp(-t * 80)          # drums for the hands
    if kind == "slap": return modes([(310 * deep, 1, .09), (560 * deep, .5, .05)], .45) + .35 * band(n, 900, 4500) * np.exp(-t * 60)
    if kind == "jingle": return sum(band(n, 5200, 11000) * np.exp(-((t - .012 - i * .021) / .010) ** 2) * (1 - i * .22) for i in range(4))


# ---- The five arrangements ----

# Who plays, and how many half tones higher. lead: the verse, the chorus. also: the second voice. runs: the broken chords. drums: how much louder or softer.
# room: seconds of echo, and how bright it is. deep: how high the drums are. choir: whether the soft voices sing
BAND = dict(
    garden=dict(lead=[(reed, 0), (fiddle, 0)], also=(felt, 0), runs=(harp, 0), comp=(felt, 0), bass=(fretless, 0), drums=-4., deep=1., choir=0, pad=.9, room=(1.4, 5800), echo=.24),
    frost=dict(lead=[(celesta, 0), (musicbox, 0)], also=(saw, 0), runs=(harp, 12), comp=(epiano, 12), bass=(fretless, 0), drums=-5., deep=1.25, choir=0, pad=1.1, room=(2.6, 6800), echo=.42),
    sky=dict(lead=[(flute, 0), (fiddle, 0)], also=(harp, 0), runs=(guitar, 0), comp=(felt, 0), bass=(fretless, 0), drums=-4., deep=1.1, choir=1, pad=1.5, room=(2.0, 7000), echo=.34),
    marsh=dict(lead=[(reed, -12), (panflute, 0)], also=(marimba, 0), runs=(marimba, 0), comp=(epiano, 0), bass=(pizz, 0), drums=-3., deep=.9, choir=0, pad=.6, room=(1.5, 4600), echo=.26, hands=True),
    cave=dict(lead=[(felt, 0), (organ, 0)], also=(chime, 0), runs=(harp, 0), comp=(felt, 0), bass=(fretless, 0), drums=-4., deep=.8, choir=1, pad=.7, room=(2.8, 4000), echo=.40),
)
LOUDNESS = dict(lead=-20, also=-27, runs=-26, comp=-26.5, bass=-24.5, drums=-25, pad=-29)       # in LUFS, each while it plays

# sixteen steps in a bar, and two bars. x hard, o softer, . nothing
BRUSHES = dict(kick=("x.........o.....", "x......o..o....."), snare=("....o.......o...", "....o.......o..."), ghost=("..........o.....", ".......o........"), hat=("x...x..ox...x..o", "x...x..ox...x..."))
RUNS = [0, None, None, None, 1, None, 2, None, 3, None, None, None, 2, None, 1, None]      # which note of the chord
BASSES = [(0, 0, 1.8), (2, 7, 1.6)]           # when, how much higher, and how long

def arrange(world):
    song = Song(); who = BAND[world]; r = np.random.default_rng(sum(map(ord, "candle" + world))); stems = {k: np.zeros((2, 2, song.long), np.float32) for k in LOUDNESS}; made = {}
    def put(role, v, beat, loud=1., pan=0., echo=None, loose=.003):
        if v.ndim == 1: v = np.array([v * np.cos((pan + 1) * np.pi / 4), v * np.sin((pan + 1) * np.pi / 4)]) * 1.2
        at = (int(song.at(beat) + r.normal(0, loose) * RATE)) % song.long; e = who["echo"] if echo is None else echo; v = (v * loud).astype(np.float32)
        while v.shape[1]:            # what goes past the end comes in at the start
            n = min(v.shape[1], song.long - at); stems[role][0][:, at:at + n] += v[:, :n]; stems[role][1][:, at:at + n] += v[:, :n] * e; v = v[:, n:]; at = 0
    def note(voice, n, seconds):
        """The same note is only made once or twice, which is much faster."""
        key = (voice[0], n, round(seconds, 1), r.integers(2))
        if key not in made: v = voice[0](n + voice[1], max(key[2], .08), r); made[key] = v / abs(v).max()
        return made[key]
    def play(role, voice, beat, beats, n, loud=1., **how): put(role, note(voice, n, song.seconds(beat, beats)), beat, loud * (1 + r.normal(0, .07)), **how)

    for at, beats, n in song.tune:
        _, level, part = song.level(at); voice = [*who["lead"], (harpsichord, 0)][part]
        play("lead", voice, at, beats * .95, n, 1.1 if at % 1 == 0 else .92, pan=.1)
        if beats >= 1 and level and r.random() < .2: play("lead", voice, at - .12, .1, n - 1, .5, pan=.1)       # a short note before it
        if level == 2: play("also", who["also"], at, beats * .95, n - 12 if n > 81 else n, pan=-.35)
        elif level == 1 and beats >= 1.5: play("also", who["also"], at + 1, beats - 1 or 1, n - 5, .7, pan=-.4)
    for at, beats, notes, low in song.chords:
        level = song.level(at)[1]
        for n in notes[:3] if level else notes:
            key = ("pad", n, round(song.seconds(at, beats), 1))
            if key not in made: made[key] = pad(n, key[2], r, bright=who["pad"] * (1.4 if who["choir"] else 1), vowel=who["choir"])
            put("pad", made[key], at, echo=.5, loose=0)
        for k, n in enumerate(notes):
            for b in (0, 1.5) if beats < 4 else (0, 1.5, 2.75) if level else (0,): play("comp", who["comp"], at + b + k * .015, 1.2 if level else beats * .9, n, .9 if b else 1, pan=-.4 + .15 * k)
        for i in range(int(beats * 4)):
            k = RUNS[i % len(RUNS)]
            if k is not None: play("runs", who["runs"], at + i / 4, .3, notes[k], 1. if i % 4 == 0 else .75, pan=.45 - .1 * k)
        for b, up, long in BASSES:
            if b < beats and (level or b == 0): play("bass", who["bass"], at + b, long if level else beats * .8, low + up + (12 if low < 32 else 0), 1. if b == 0 else .8, echo=.08)

    kit = {k: [drum(r, k, who["deep"]) for _ in range(3)] for k in ("kick", "snare", "ghost", "hat", "low", "slap")}
    if who.get("hands"): kit |= dict(kick=[a + .5 * b for a, b in zip(kit["low"], kit["kick"])], ghost=kit["slap"], snare=[.8 * a + .6 * b for a, b in zip(kit["slap"], kit["snare"])])
    where = dict(kick=0, snare=.05, ghost=-.2, hat=.35); force = dict(kick=1.1, snare=.9, ghost=.38, hat=.22)
    def hit(kind, beat, loud=1.): v = kit[kind][r.integers(3)]; put("drums", v / abs(v).max(), beat, loud * force[kind] * (1 + r.normal(0, .08)), pan=where[kind], echo=.05 if kind == "kick" else .14, loose=.0015)
    for bar, at in enumerate(song.bars):
        if not song.level(at)[1]:
            for i in range(4): hit("hat", at + i, .8)
            continue
        order = list(range(16))
        if bar % 8 == 7: order[12:] = [8, 9, 6, 7]       # one small stumble
        if at == song.bars[-1]: order[8:] = [*range(4), *range(8, 12)]       # and a turn before the song begins again
        for i, from_ in enumerate(order):
            for kind, bars in BRUSHES.items():
                c = bars[bar % 2][from_]
                if c != ".": hit(kind, at + i / 4 + (.02 if i % 2 else 0), 1. if c == "x" else .65)

    dry, wet = np.zeros((2, 2, song.long)); meter = pyloudnorm.Meter(RATE)
    for role, stem in stems.items():
        if role == "drums": high = abs(stem[0]).max() * .55; stem = np.tanh(stem / high) * high       # pressed together, like an old sampler
        g = 10 ** ((LOUDNESS[role] + (who["drums"] if role == "drums" else 0) - meter.integrated_loudness(stem[0].T.astype(float))) / 20); dry += stem[0] * g; wet += stem[1] * g
    finish(dry, wet, *who["room"], world)

def finish(dry, wet, seconds, dark, name):
    """Adds the echo of the place, and brings it to the same loudness as the others."""
    long = dry.shape[1]
    n = int(seconds * 1.3 * RATE); t = np.arange(n) / RATE; r = np.random.default_rng(5); room = np.zeros((2, long))
    for side in range(2):
        tail = r.standard_normal(n) * np.exp(-t * 6.9 / seconds); high = below(tail, dark); low = below(tail, dark * .3)
        mix = np.clip(t / (seconds * .5), 0, 1); room[side, int(.018 * RATE):int(.018 * RATE) + n] = high * (1 - mix) + low * mix * 1.5
        room[side] /= np.sqrt((room[side] ** 2).sum())
    v = dry + np.fft.irfft(np.fft.rfft(wet) * np.fft.rfft(room), long)
    three = np.tile(v, 3); three = signal.sosfiltfilt(signal.butter(2, 45, "highpass", fs=RATE, output="sos"), three); v = three[:, long:long * 2]
    meter = pyloudnorm.Meter(RATE); v = v * 10 ** ((LOUD - meter.integrated_loudness(v.T)) / 20)
    v = np.where(abs(v) < .5, v, np.sign(v) * (.5 + .4 * np.tanh((abs(v) - .5) / .4)))      # only the highest tips get rounder
    v *= 10 ** ((LOUD - meter.integrated_loudness(v.T)) / 20)
    # in pieces, because the encoder cannot take it all at once
    with sf.SoundFile(OUT / f"{name}.ogg", "w", RATE, 2, format="OGG", subtype="VORBIS", compression_level=.88) as f:
        for i in range(0, long, 8192): f.write(v.T[i:i + 8192])


# ---- The sounds. Short, one side only, and none of them as loud as it could be ----

def save(name, v, level):
    """level: how loud its loudest moment is, in dB, on the small speaker of a phone, which hardly plays low notes."""
    v = np.asarray(v, float); n = min(len(v), int(.012 * RATE)); v[-n:] *= np.linspace(1, 0, n); v[:32] *= np.linspace(0, 1, 32)
    heard = signal.sosfilt(signal.butter(1, 500, "highpass", fs=RATE, output="sos"), np.pad(v, (0, RATE // 20)))
    k = int(.05 * RATE); v = v * 10 ** (level / 20) / np.sqrt(np.convolve(heard ** 2, np.ones(k) / k).max())
    v *= min(1, .85 / abs(v).max())
    OUT.mkdir(exist_ok=True); sf.write(OUT / f"{name}.wav", (v * 32767).astype("int16"), RATE, subtype="PCM_16")

def add(v, w, at=0.):
    i = int(at * RATE); out = np.zeros(max(len(v), i + len(w))); out[:len(v)] += v; out[i:i + len(w)] += w; return out

def room(v, seconds, much, dark=3500):
    n = int(seconds * RATE); t = np.arange(n) / RATE; tail = below(np.random.default_rng(9).standard_normal(n), dark) * np.exp(-t * 6.9 / seconds)
    return add(v, signal.fftconvolve(v, tail / np.sqrt((tail ** 2).sum())) * much, .008)

def modes(hits, seconds):
    t = times(seconds); return sum(a * np.sin(2 * np.pi * f * t) * np.exp(-t * 4.6 / d) for f, a, d in hits) * np.minimum(t * 900, 1)

def step(kind, i):
    """One foot on the ground of a world. i: three of each, a little different."""
    r = np.random.default_rng(40 + i); t = times(.2); n = r.standard_normal(len(t)); up = 1 + (i - 1) * .09; soft = np.minimum(t * 180, 1)
    if kind == "garden": return band(n, 350 * up, 1700 * up) * np.exp(-t * 48) * soft + .9 * modes([(118 * up, 1, .07)], .2)
    if kind == "sky": return below(n, 750 * up) * np.sin(np.pi * np.clip(t / .15, 0, 1)) ** 1.5 * 1.6 + .25 * modes([(190 * up, 1, .09)], .2)
    if kind == "frost":        # snow is many small cracks, not one
        v = .55 * modes([(95 * up, 1, .08)], .2); crack = band(n, 1500 * up, 5200)
        for k in range(9): v += crack * np.exp(-((t - .008 - k * .011 - r.random() * .008) / .0035) ** 2) * r.uniform(.4, 1.1) * (1 - k * .08)
        return v
    if kind == "marsh":        # wet ground lets go of the foot
        f = (150 + 230 * np.clip(t / .09, 0, 1) ** 2) * up
        return .8 * np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-((t - .055) / .028) ** 2) + band(n, 300, 1400) * np.exp(-t * 42) * soft * .8
    if kind == "cave": return room(modes([(730 * up, 1, .035), (1290 * up, .6, .022), (2150 * up, .25, .012), (140, .9, .05)], .12) + .25 * band(n, 800, 3800)[:len(times(.12))] * np.exp(-times(.12) * 120), .3, .30)
    return modes([(196 * up, 1, .08), (372 * up, .7, .06), (655 * up, .4, .035), (1180 * up, .14, .015)], .2) + .18 * band(n, 700, 3000) * np.exp(-t * 150)      # wood

def bump(kind):
    r = np.random.default_rng(60); t = times(.32); n = r.standard_normal(len(t)); thud = modes([(88, 1, .13), (150, .4, .07)], .32)
    if kind in ("garden", "marsh"):     # leaves shake
        v = .8 * thud; leaves = band(n, 1100, 4600) if kind == "garden" else band(n, 500, 2400)
        for k in range(6): v += leaves * np.exp(-((t - .02 - k * .032 - r.random() * .012) / .011) ** 2) * (.55 - k * .07)
        return v
    if kind == "frost": return thud + band(n, 1300, 4000) * np.exp(-t * 17) * np.minimum(t * 60, 1) * .28
    if kind == "sky": return below(n, 500) * np.sin(np.pi * np.clip(t / .28, 0, 1)) ** 1.4 * 1.8 + .3 * thud
    if kind == "cave": return room(thud + modes([(330, .5, .05), (610, .3, .03)], .32), .45, .35, 1800)
    v = .3 * thud                       # water
    for k in range(5):
        s = times(.09); f = r.uniform(420, 900) * (1 + s * 6); v = add(v, np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-s * 45) * r.uniform(.2, .5), .03 + k * .035)
    return add(v, band(n, 700, 3200) * np.exp(-t * 19) * np.minimum(t * 80, 1) * .35)

def shift(up):
    """The rift opens with a breath of air, and nothing else: rising when she shifts up."""
    r = np.random.default_rng(90); t = times(.6); q = t / .6; n = r.standard_normal(len(t)); v = np.zeros(len(t))
    for k in range(7):                  # the breath goes up or down with her
        at = k / 6; f = 300 * (1900 / 300) ** (at if up else 1 - at); v += band(n, f * .72, f * 1.38) / np.sqrt(f / 300) * np.exp(-((q - .1 - at * .6) / .2) ** 2)
    v *= np.sin(np.pi * q) ** .8; return room(v / abs(v).max(), .7, .25)

def effects():
    for kind in ("sky", "frost", "garden", "marsh", "cave", "wood"):
        for i in range(3): save(f"step_{kind}_{i + 1}", step(kind, i), -22)
    for kind in ("sky", "frost", "garden", "marsh", "cave", "water"): save(f"bump_{kind}", bump(kind), -21)
    for up in (True, False): save(f"shift_{'up' if up else 'down'}", shift(up), -21)
    r = np.random.default_rng(80)
    save("blocked", add(modes([(220, 1, .12), (233, .7, .10), (110, .8, .16)], .25), modes([(196, 1, .16), (98, .9, .2)], .3), .09), -20)     # the other world does not open
    save("tap", modes([(880, .7, .05), (1760, .25, .025), (440, .6, .05)], .09), -22)
    save("undo", add(add(marimba(81, .1, r) * .6, marimba(76, .1, r) * .8, .055), marimba(69, .1, r), .11)[:int(.45 * RATE)], -18)
    t = times(.5); air = band(r.standard_normal(len(t)), 500, 1900) * np.sin(np.pi * t / .5) ** 2
    save("look", room(air / abs(air).max() * .5 + .5 * np.pad(celesta(86, .3, r)[:int(.4 * RATE)], (int(.1 * RATE), 0))[:len(t)], .6, .3), -18)
    v = np.zeros(1)
    for k, (note, at) in enumerate(((62, 0), (69, .13), (74, .26), (76, .39), (81, .52), (86, .70))): v = add(add(v, guitar(note, 1, r) * .5, at), musicbox(note + 12, 1, r) * (.4 if k < 5 else .6), at)
    for note in (74, 76, 81): v = add(v, celesta(note, 1, r) * .28, .70)
    save("done", room(v, 1.6, .35, 5000)[:int(3.0 * RATE)], -14)
    v = np.zeros(1)
    for k, note in enumerate((69, 64, 62, 57)): v = add(v, felt(note, 1, r) * .7, k * .17)
    save("lost", room(v, 1.2, .3)[:int(1.9 * RATE)], -16)

if __name__ == "__main__":
    OUT.mkdir(exist_ok=True); which = sys.argv[1:] or ["music", "effects"]
    if "effects" in which: effects()
    with Pool(4) as pool: pool.map(arrange, [w for w in BAND if "music" in which or w in which], chunksize=1)
