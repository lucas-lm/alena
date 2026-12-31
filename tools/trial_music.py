"""PROTOTYPE: songs in the spirit of the online role-playing games of about 2000, each with five arrangements, into audio/try_<song>_<world>.ogg.

    python3 tools/trial_music.py                 # all
    python3 tools/trial_music.py castle garden   # one

road    a road through fields: flute, guitar and electric piano over a broken beat
castle  an old castle: organ, choir and harpsichord over a fast, cut-up break
walk    the old castle as an ordinary song, with a verse and a chorus, at the pace of a walk
candle  the same song in the evening: slower and softer, with brushes instead of drums
fair    a dance on the market square, faster and faster

The tunes are our own. As in sound.py, the five arrangements of a song have the same length, speed, chords and melody. What the owner does not choose goes.
"""
import sys
from multiprocessing import Pool
import numpy as np
import pyloudnorm
import sound as S
from sound import RATE, band, below, hertz, modes, ring, struck, times

NAMES = dict(C=0, D=2, E=4, F=5, G=7, A=9, B=11)
def pitch(name): return NAMES[name[0]] + {"#": 1, "b": -1}.get(name[1:-1], 0) + 12 * (int(name[-1]) + 1)
def line(text):
    """"D5 F5:.5 -:2" gives notes with their beats; one beat without a number."""
    out = []
    for word in text.replace("|", " ").split():
        n, _, b = word.partition(":"); out.append((None if n == "-" else pitch(n), float(b or 1)))
    return out

CHORD = dict(Dm=("D2", "A3 D4 F4 A4"), Dmc=("C#2", "A3 D4 F4 A4"), Dmb=("C2", "A3 D4 F4 A4"), Bo=("B1", "A3 D4 F4 A4"), Gm=("G2", "G3 Bb3 D4 G4"), A7=("A1", "G3 C#4 E4 A4"),
    Bb=("Bb1", "F3 Bb3 D4 F4"), Eb=("Eb2", "G3 Bb3 Eb4 G4"), F=("F2", "A3 C4 F4 A4"), C7=("C2", "G3 Bb3 E4 G4"), D7=("D2", "A3 C4 Eb4 F#4"), E7=("E2", "G#3 B3 D4 E4"), Ed=("E2", "G3 Bb3 D4 E4"),
    Fd=("F#2", "A3 C4 Eb4 F#4"), As=("A1", "A3 D4 E4 A4"), Am=("A1", "G3 C4 E4 A4"), C=("C2", "G3 C4 E4 G4"), Dm9=("D2", "F3 C4 E4 A4"), Bb7=("Bb1", "F3 A3 D4 F4"), C9=("C2", "G3 B3 D4 E4"), Am7=("A1", "G3 B3 C4 E4"),
    Gm9=("G1", "F3 A3 Bb3 D4"), F7=("F1", "G3 A3 C4 E4"), Ce=("E2", "G3 C4 D4 G4"), Fa=("A1", "F3 A3 C4 G4"), Dma=("A1", "A3 D4 F4 A4"), Ebm=("Eb2", "G3 Bb3 D4 G4"))
def chord(name): low, notes = CHORD[name]; return [pitch(n) for n in notes.split()], pitch(low)


# ---- The three songs ----

class Song:
    def __init__(s, swing=.5):
        s.tune, s.chords, s.bars, s.levels, s.speeds, s.runs, s.stops, s.jokes = [], [], [], [], [], [], [], []; s.beats = 0.; s.swing = swing; s.calm = False
    def part(s, level, speed, meter, chords, tune, who=0, extra=0):
        """level: 0 calm, 1 livelier, 2 wild. chords: bars, each with one chord or more, such as "Eb:2,A7". extra: beats too many at the end."""
        at = s.beats; s.levels.append((at, level, who)); s.speeds.append((at, speed))
        for bar in chords.split():
            b = at; parts = bar.split(",")
            for c in parts:
                name, _, beats = c.partition(":"); beats = float(beats or meter / len(parts)); s.chords.append((b, beats, *chord(name))); b += beats
            assert b - at == meter, bar
            s.bars.append((at, meter)); at += meter
        b = s.beats
        for note, beats in (line(tune) if isinstance(tune, str) else tune):
            if note: s.tune.append((b, beats, note))
            b += beats
        assert abs(b - at) < 1e-6, (b - s.beats, at - s.beats)
        if extra: s.jokes.append(at + extra / 2 - .5); s.stops.append((at - .01, at + extra - .01)); at += extra
        s.speeds.append((at - 1, speed)); s.beats = at
    def run(s, end, a, b, step=.125):
        """Little feet: from one note to another in half tones, there on the beat."""
        a, b = pitch(a), pitch(b); way = 1 if b > a else -1; notes = list(range(a, b, way))
        for i, n in enumerate(notes): s.runs.append((end - (len(notes) - i) * step, n, i / len(notes)))
    def ready(s):
        """Where each beat falls, in dots of sound."""
        fine = np.arange(0, s.beats + 1e-9, 1 / 48); at, speed = zip(*s.speeds, (s.beats, s.speeds[0][1])); bpm = np.interp(fine, at, speed)
        s.fine = fine; s.where = np.concatenate([[0], np.cumsum(60 / bpm[:-1] / 48 * RATE)]); s.long = int(round(s.where[-1])); return s
    def at(s, beat):
        beat = beat % s.beats; half = beat % 1; beat = beat - half + (half * 2 * s.swing if half < .5 else s.swing + (half - .5) * 2 * (1 - s.swing)); return np.interp(beat, s.fine, s.where)
    def seconds(s, beat, beats):
        end = beat + beats; return max(((s.at(end) + (s.long if end % s.beats < beat % s.beats and beats > 0 else 0)) - s.at(beat)) / RATE, .05)
    def level(s, beat):
        beat %= s.beats; return [l for l in s.levels if l[0] <= beat + .01][-1]
    def quiet(s, beat): return any(a <= beat % s.beats < b for a, b in s.stops)

def road():
    s = Song()
    a = "A5:1.5 F5:.5 E5:.5 D5:.5 E5 | F5:1.5 D5:.5 A4 C5 | E5:1.5 G5:.5 C6 G5 | A5:3 - | A5:.5 C6:.5 D6 C6:.5 A5:.5 G5 | A5:1.5 F5:.5 D5 F5 | G5:.5 A5:.5 Bb5 A5 F5 | E5:2 C#5 E5"
    b = "C6:2 A5 F5 | G5:1.5 E5:.5 C5 E5 | F5:.5 E5:.5 F5 A5 D6 | C6:2.5 -:.5 A5 | D6:1.5 C6:.5 A5 F5 | C6:1.5 A5:.5 F5 A5 | Bb5 A5:.5 G5:.5 F5 D5 | E5:1.5 G5:.5 C#6 -"
    c = "D6:3 - | E6:2 D6 C6 | C6:3 - | A5 F5 E5 D5 | D6:3 - | E6:2 C6 G5 | D6 Bb5 G5 E5 | C#6:3 -"
    ca, cb, cc = "Dm9 Bb7 C9 Am7 Dm9 Bb7 Gm9 As,A7", "F7 Ce Dm9 Am7 Bb7 Fa Gm9 A7", "Bb7 C9 Am7 Dm9 Bb7 C9 Ed A7"
    s.part(0, 106, 4, ca, a); s.part(1, 108, 4, cb, b, who=1); s.part(0, 106, 4, cc, c); s.part(2, 110, 4, ca, a); s.part(2, 112, 4, cb, b, who=1)
    s.run(32, "E5", "C6", .125); s.run(96, "C#5", "A5", .125); s.stops.append((94.9, 95.9)); return s.ready()

def castle():
    s = Song(); half = lambda x: " ".join(n + ":.5" for n in x.split())
    a = "D5:2 A5:2 | G5 F5 E5 F5 | D5:3 F5 | E5:2 C#5 A4 | D5:2 F5 A5 | Bb5:3 A5 | G5:2 Bb5:2 | A5:2 G5 E5"
    b = "D6:3 C6 | A5:2 C6:2 | G5:3 A5:.5 Bb5:.5 | Bb5:2 D6:2 | F6:3 D6 | A5:2 D6 F6 | E6 D6 Bb5 G5 | C#6:4"
    c = half("D5 F5 A5 D6 A5 F5 D5 A4 D5 G5 Bb5 D6 Bb5 G5 D5 Bb4 C#5 E5 G5 A5 G5 E5 C#5 A4 D5 F5 A5 F5") + " D5:2 " + half("D5 F5 Bb5 D6 Bb5 F5 D5 Bb4 Eb5 G5 Bb5 Eb6 Bb5 G5 Eb5 Bb4 E5 G5 Bb5 C#6 E6 C#6 Bb5 G5") + " A5:4"
    ca, cb, cc = "Dm Dmc Bb A7 Dm Gm Eb A7", "Dm F C7 Gm Bb Dma Ed A7", "Dm Gm A7 Dm Bb Eb Ed A7"
    s.part(0, 152, 4, cc, c, who=1); s.part(1, 160, 4, ca, a); s.part(1, 160, 4, cb, b); s.part(2, 164, 4, cc, c, who=1); s.part(2, 166, 4, ca, a); s.part(2, 168, 4, cb, b)
    s.run(32, "D5", "D6", .125); s.run(128, "A4", "D6", .125); s.run(192, "D6", "D5", .25); s.stops += [(30, 31.9), (126.9, 127.9)]; return s.ready()

def fair():
    s = Song()
    a = "D5:.5 E5:.5 F5:.5 A5 G5:.5 | G5 E5:.5 C5 E5:.5 | F5:.5 E5:.5 D5:.5 A5 F5:.5 | E5:1.5 A4:1.5 | D5:.5 E5:.5 F5:.5 A5 D6:.5 | C6 G5:.5 E5 G5:.5 | Bb5:.5 A5:.5 G5:.5 F5:.5 G5:.5 E5:.5 | D5:1.5 -:1.5"
    b = "A5 C6:.5 F6 C6:.5 | G5 C6:.5 E6 C6:.5 | D6:.5 C6:.5 Bb5:.5 G5 Bb5:.5 | A5:1.5 F5:1.5 | D6 Bb5:.5 F5 Bb5:.5 | E6 C6:.5 G5 E5:.5 | C#6:.5 D6:.5 E6:.5 C#6 A5:.5 | D6:1.5 -:1.5"
    c = "A5:3 | Bb5:1.5 G5:1.5 | A5:3 | G5:1.5 Eb5:1.5 | F5 G5:.5 A5 F5:.5 | G5:1.5 D5:1.5 | E5 G5:.5 Bb5 G5:.5 | A5:3"
    ca, cb, cc = "Dm C Dm Am Dm C Gm Dm", "F C Gm Dm Bb C A7 Dm", "Dm Eb Dm Eb Bb Gm Ed A7"
    for level, speed, chords, tune, who in ((0, 176, ca, a, 0), (1, 180, ca, a, 0), (1, 182, cb, b, 1), (1, 182, cb, b, 1), (0, 172, cc, c, 0), (1, 176, cc, c, 0), (2, 192, ca, a, 0), (2, 194, ca, a, 0), (2, 198, cb, b, 1), (2, 202, cb, b, 1)): s.part(level, speed, 3, chords, tune, who=who)
    s.run(48, "D5", "A5", .25); s.run(144, "C#5", "A5", .25); s.run(240, "D6", "D5", .125); s.stops.append((141.4, 142)); return s.ready()

def _calm(speed, swing, bridge):
    """The leap and the harpsichord of the castle, but it breathes: warm chords, rests, a verse and a chorus."""
    s = Song(swing=swing); s.calm = True; half = lambda x: " ".join(n + ":.5" for n in x.split())
    verse = "D5 A5:1.5 -:.5 G5:.5 F5:.5 | D5:1.5 E5:.5 F5:1.5 -:.5 | A5 C6:1.5 -:.5 Bb5:.5 A5:.5 | G5:2 E5 - | D5 A5:1.5 -:.5 C6:.5 A5:.5 | Bb5:1.5 A5:.5 G5 F5 | F5:.5 G5:.5 A5 D5 F5 | E5:2.5 -:1.5"
    chorus = "D6:1.5 C6:.5 A5 F5 | G5:1.5 A5:.5 G5 E5 | C6:1.5 A5:.5 G5 E5 | F5:.5 E5:.5 D5 A5:2 | D6:1.5 C6:.5 A5 D6 | E6:1.5 D6:.5 C6 G5 | Bb5 A5:.5 G5:.5 F5 D5 | E5:2 C#5 -"
    one = half("D5 F5 A5 C6 A5 F5 D5 A4 D5 G5 Bb5 D6 Bb5 G5 D5 Bb4 C5 E5 G5 C6 G5 E5 C5 G4 C5 F5 A5 C6") + " A5:2"
    two = half("D5 F5 Bb5 D6 Bb5 F5 D5 Bb4 D5 G5 Bb5 D6 Bb5 G5 D5 Bb4 C#5 E5 G5 A5 G5 E5 C#5 A4") + " A5:2 -:2"
    cv, cc, c1, c2 = "Dm9 Bb7 F7 C9 Dm9 Gm9 Bb7 As,Am7", "Bb7 C9 Am7 Dm9 Bb7 C9 Gm9 As,A7", "Dm9 Gm C F", "Bb Gm A7 As"
    s.part(0, speed, 4, c1, one, who=2); s.part(1, speed, 4, cv, verse); s.part(1, speed + 2, 4, cc, chorus, who=1)
    if bridge: s.part(0, speed, 4, c1 + " " + c2, one + " " + two, who=2)
    s.part(1, speed, 4, cv, verse); s.part(2, speed + 2, 4, cc, chorus, who=1); return s.ready()
def walk(): return _calm(102, .5, True)
def candle(): return _calm(86, .57, False)

SONGS = dict(road=road, castle=castle, fair=fair, walk=walk, candle=candle)


# ---- More instruments. All are as loud as each other ----

def harpsichord(n, held, r):
    v = struck(n, [(k * (1 + .00006 * k * k), abs(np.sin(np.pi * k * .13)) / k ** .55, ring(n, 1.5) / k ** .35) for k in range(1, 15)] + [(2.004 * k, .35 / k ** .8, ring(n, 1.1) / k ** .4) for k in range(1, 6)], .0015, .06, r)
    t = np.arange(len(v)) / RATE; return below(v * np.where(t < held, 1, np.exp(-(t - held) * 16)), 5200)      # the damper falls
def toypiano(n, held, r): return struck(n + r.normal(0, .07), [(1, 1, 1.0), (2.01, .25, .5), (2.93, .22, .3), (5.4, .12, .12), (8.6, .05, .05)], .0015, .10, r)
def bones(n, held, r): return struck(n, [(1, 1, .32), (3.0, .38, .13), (6.1, .15, .05), (9.8, .05, .03)], .0015, .10, r)
def glassbell(n, held, r): return struck(n + r.normal(0, .05), [(1, 1, 1.5), (2.76, .25, .7), (5.4, .10, .25)], .002, .03, r)
def bell(n, held, r): return struck(n, [(.5, .5, 4), (1, 1, 3.2), (1.19, .5, 2.4), (1.5, .3, 2), (2, .5, 1.6), (2.74, .2, 1), (4.1, .1, .5)], .003, .02, r)
def fiddle(n, held, r):
    t = times(held + .16); f = hertz(n); late = np.clip((t - .14) / .25, 0, 1); turn = np.cumsum(f * (1 + .006 * late * np.sin(2 * np.pi * 5.8 * t + r.random() * 6) - .025 * np.exp(-t * 38))) / RATE
    def body(q): return .35 + np.exp(-((q - 480) / 190) ** 2) + .9 * np.exp(-((q - 1150) / 380) ** 2) + .45 * np.exp(-((q - 2700) / 700) ** 2)
    v = sum(body(f * k) / k ** 1.05 * np.sin(2 * np.pi * k * turn + k) for k in range(1, 14) if f * k < 6500) + .05 * band(r.standard_normal(len(t)), 1500, 5000) * (1 + 3 * np.exp(-t * 30))
    return v * np.minimum(t / .035, 1) * np.clip((t[-1] - t) / .14, 0, 1) ** 1.3 * (.75 + .25 * np.sin(np.pi * np.clip(t / held, 0, 1)))
def accordion(n, held, r):
    t = times(held + .09); f = hertz(n); v = np.zeros(len(t))
    for off, much in ((-7, .8), (6, 1)):
        q = f * 2 ** (off / 1200); v += much * sum(np.sin(2 * np.pi * q * k * t + k * 1.7 + off) * (1.25 if k % 2 else .8) / k ** 1.25 for k in range(1, 11) if q * k < 6000)
    return v * np.minimum(t / .03, 1) * np.clip((t[-1] - t) / .08, 0, 1)
def organ(n, held, r):
    t = times(held + .14); f = hertz(n); v = sum(a * np.sin(2 * np.pi * f * k * (1 + d) * t + k) for k, a, d in ((1, 1, 0), (1, .5, .002), (2, .6, .001), (3, .25, 0), (4, .35, -.001), (6, .12, 0), (8, .12, .001)) if f * k < 7000)
    return (v + .04 * band(r.standard_normal(len(t)), f, min(f * 4, 9000))) * np.minimum(t / .025, 1) * np.clip((t[-1] - t) / .13, 0, 1)
def bassoon(n, held, r): return S.blown(n, held, r, [(1, .5), (2, 1), (3, .8), (4, .35), (5, .25), (6, .1)], .02, .03, .002)
def tuba(n, held, r): return S.blown(n, min(held, .45), r, [(1, 1), (2, .6), (3, .3), (4, .12)], .02, .03, .001)
def calliope(n, held, r): return S.blown(n + r.normal(0, .06), held, r, [(1, 1), (2, .3), (3, .1), (4, .06)], .13, .025, .004)
def ghost(n, held, r, before=None):
    """A singing saw: it slides from the note before."""
    t = times(held + .2); f = hertz(n) * 2 ** (((before or n - 1) - n) * np.exp(-t * 22) / 12); turn = np.cumsum(f * (1 + .011 * np.clip(t / .2, 0, 1) * np.sin(2 * np.pi * 6.1 * t))) / RATE
    return (np.sin(2 * np.pi * turn) + .13 * np.sin(4 * np.pi * turn) + .05 * np.sin(6 * np.pi * turn)) * np.minimum(t / .05, 1) * np.clip((t[-1] - t) / .18, 0, 1) ** 1.4

def epiano(n, held, r):
    """An electric piano: a soft tone with a little tine at its start."""
    t = times(min(held, 2.5) + .25); f = hertz(n); w = 2 * np.pi * f * t; v = np.sin(w + 1.1 * np.exp(-t * 3.2) * np.sin(w)) + .10 * np.exp(-t * 16) * np.sin(14 * w if f * 14 < 9000 else 7 * w)
    return v * np.exp(-t * 1.5) * np.minimum(t / .004, 1) * np.clip((t[-1] - t) / .2, 0, 1)
def panflute(n, held, r):
    t = times(.05); return S.add(S.blown(n, held, r, [(1, 1), (2, .10), (3, .13), (5, .03)], .16, .05, .006), .25 * band(r.standard_normal(len(t)), hertz(n) * 1.5, 6000) * np.exp(-t * 60))
def fretless(n, held, r):
    t = times(min(held, 1.4) + .12); f = hertz(n); turn = 2 * np.pi * np.cumsum(f * (1 - .03 * np.exp(-t * 30))) / RATE
    return (np.sin(turn) + .55 * np.sin(2 * turn) * np.exp(-t * 3) + .30 * np.sin(3 * turn) * np.exp(-t * 5) + .12 * np.sin(5 * turn) * np.exp(-t * 9)) * np.exp(-t * 1.3) * np.minimum(t / .006, 1) * np.clip((t[-1] - t) / .1, 0, 1)
def zither(n, held, r):
    """Silk strings: plucked hard, and bent up to the note."""
    t = times(1.5); f = hertz(n); turn = 2 * np.pi * np.cumsum(f * (1 - .035 * np.exp(-t * 26) + .004 * np.sin(2 * np.pi * 5.5 * t) * np.clip((t - .2) * 4, 0, 1))) / RATE
    return sum(abs(np.sin(np.pi * k * .11)) / k ** .7 * np.sin(k * turn) * np.exp(-t * (2.2 + k * .9)) for k in range(1, 13) if f * k < 9000) * np.minimum(t / .002, 1) * np.clip((1.5 - t) * 10, 0, 1)
def saws(n, held, r, bright=2200, attack=.05, voices=3):
    t = times(held + .22); f = hertz(n); v = np.zeros(len(t))
    for i in range(voices):
        q = f * 2 ** ((i - (voices - 1) / 2) * 9 / 1200); phase = r.random() * 6.28
        for k in range(1, 22):
            if q * k > 7500: break
            v += np.sin(2 * np.pi * q * k * t + phase * k) / k * np.exp(-(q * k / bright) ** 1.3)
    return v * np.minimum(t / attack, 1) * np.clip((t[-1] - t) / .2, 0, 1) ** 1.3
def strings(n, held, r): return saws(n, held, r, 2100, .09)
def synth(n, held, r):
    t = times(held + .22); return saws(n, held, r, 2600, .012, 2) * (.75 + .25 * np.exp(-t * 6))
def squelch(n, held, r):
    """A saw whose tone closes as it fades."""
    t = times(.32); f = hertz(n); cut = 380 + 2400 * np.exp(-t * 15); return sum(np.sin(2 * np.pi * f * k * t) / k * (np.exp(-(f * k / cut) ** 2) + .5 * np.exp(-((f * k - cut) / 260) ** 2)) for k in range(1, 26) if f * k < 7000) * np.exp(-t * 8) * np.minimum(t / .003, 1)
def dulcimer(n, held, r): return S.add(struck(n, [(1, 1, 1.0), (2.002, .6, .8), (3.01, .35, .5), (4.02, .22, .35), (6.05, .1, .2)], .001, .1, r), .6 * struck(n + .06, [(1, 1, .9), (2, .5, .6)], .001))

def drum(r, kind, deep=1.):
    t = times(.45); n = r.standard_normal(len(t))
    if kind == "kick": return np.tanh(1.8 * np.sin(2 * np.pi * np.cumsum(deep * (50 + 130 * np.exp(-t * 42))) / RATE) * np.exp(-t * 11)) + .12 * band(n, 1500, 5000) * np.exp(-t * 180)
    if kind == "snare": return np.tanh(1.5 * (.9 * band(n, 1100, 7500) * np.exp(-t * 19) + modes([(195 * deep, 1, .11), (335 * deep, .5, .07)], .45)))
    if kind == "ghost": return .8 * band(n, 1300, 6000) * np.exp(-t * 45) + modes([(205 * deep, .7, .05)], .45)
    if kind == "hat": return band(n, 6500, 14500) * np.exp(-t * 75)
    if kind == "open": return band(n, 6000, 14000) * np.exp(-t * 13)
    if kind == "crash": t = times(1.6); return band(r.standard_normal(len(t)), 3500, 13000) * np.exp(-t * 3.4)
    if kind == "low": return np.sin(2 * np.pi * np.cumsum(deep * (105 + 40 * np.exp(-t * 30))) / RATE) * np.exp(-t * 10) + .1 * band(n, 600, 2500) * np.exp(-t * 80)          # drums for the hands
    if kind == "slap": return modes([(310 * deep, 1, .09), (560 * deep, .5, .05)], .45) + .35 * band(n, 900, 4500) * np.exp(-t * 60)
    if kind == "jingle": return sum(band(n, 5200, 11000) * np.exp(-((t - .012 - i * .021) / .010) ** 2) * (1 - i * .22) for i in range(4))


# ---- Who plays in each world. A voice: instrument, up or down in half tones ----

BAND = dict(
    garden=dict(lead=[(panflute, 0), (epiano, 0)], also=(strings, 0), arp=(S.guitar, 0), comp=(epiano, 0), bass=(fretless, 0), deep=1., choir=0, pad=.9, room=(1.4, 5800), echo=.24, drums=1.5),
    frost=dict(lead=[(S.musicbox, 12), (glassbell, 0)], also=(panflute, 0), arp=(S.celesta, 12), comp=(epiano, 12), bass=(fretless, 0), deep=1.25, choir=1, pad=1.1, room=(2.6, 6800), echo=.42, drums=-2.),
    sky=dict(lead=[(synth, 0), (panflute, 0)], also=(strings, 0), arp=(S.harp, 12), comp=(epiano, 0), bass=(fretless, 0), deep=1.1, choir=1, pad=1.5, room=(2.0, 7000), echo=.34, drums=0.),
    marsh=dict(lead=[(zither, 0), (S.reed, 0)], also=(panflute, 0), arp=(S.marimba, 0), comp=(epiano, 0), bass=(S.pizz, 0), deep=.9, choir=0, pad=.6, room=(1.5, 4600), echo=.26, drums=0., hands=True),
    cave=dict(lead=[(organ, 0), (synth, -12)], also=(strings, 0), arp=(squelch, 0), comp=(organ, 0), bass=(fretless, 0), deep=.8, choir=1, pad=.7, room=(2.8, 4000), echo=.40, drums=0.),
)
OTHER = dict(      # what is different in a song
    walk=dict(garden=dict(lead=[(panflute, 0), (strings, 0)], also=(epiano, 0), arp=(harpsichord, 0), comp=(S.guitar, 0), drums=0.), frost=dict(also=(S.celesta, 12), arp=(S.harp, 12), choir=0, drums=-3.), sky=dict(lead=[(S.flute, 0), (strings, 0)], also=(S.harp, 0), arp=(harpsichord, 0), drums=-1.), marsh=dict(lead=[(S.reed, 0), (zither, 0)], also=(panflute, 0), drums=-1.), cave=dict(lead=[(S.chime, 0), (organ, 0)], also=(S.chime, 0), arp=(harpsichord, 0), comp=(epiano, 0), drums=-2.)),
    candle=dict(garden=dict(lead=[(S.reed, 0), (fiddle, 0)], also=(S.felt, 0), arp=(S.harp, 0), comp=(S.felt, 0), drums=-4.), frost=dict(lead=[(S.celesta, 0), (S.musicbox, 0)], also=(ghost, 0), arp=(S.harp, 12), choir=0, drums=-5.), sky=dict(lead=[(S.flute, 0), (fiddle, 0)], also=(S.harp, 0), arp=(S.guitar, 0), comp=(S.felt, 0), drums=-4.), marsh=dict(lead=[(S.reed, -12), (panflute, 0)], also=(S.marimba, 0), drums=-3.), cave=dict(lead=[(S.felt, 0), (organ, 0)], also=(S.chime, 0), arp=(S.harp, 0), comp=(S.felt, 0), choir=1, drums=-4.)),
    castle=dict(garden=dict(lead=[(strings, 0), (harpsichord, 0)], also=(organ, 0), arp=(harpsichord, 0), comp=(organ, 0), choir=1), frost=dict(lead=[(glassbell, 0), (S.musicbox, 0)]), sky=dict(lead=[(strings, 0), (organ, 0)]), marsh=dict(lead=[(S.reed, 0), (zither, 0)]), cave=dict(lead=[(strings, 0), (organ, 0)])),
    fair=dict(garden=dict(lead=[(panflute, 0), (fiddle, 0)], also=(fiddle, 0), arp=(S.guitar, 0), comp=(accordion, 0), hands=True), sky=dict(lead=[(calliope, 0), (accordion, 0)], comp=(accordion, 0)), frost=dict(lead=[(dulcimer, 0), (glassbell, 0)]), cave=dict(lead=[(bones, 0), (organ, 0)]), marsh=dict(lead=[(zither, 0), (S.reed, 0)])),
)
LOUDNESS = dict(lead=-20, also=-27, arp=-26, comp=-26.5, bass=-24.5, runs=-27, drums=-25, pad=-29, bell=-28)       # in LUFS, each while it plays

# Sixteen or twelve steps in a bar. x hard, o softer, . nothing. Two bars each, and the breaks are cut up anew in every fourth bar
BEATS = dict(
    walk=dict(kick=("x......x..x.....", "x......o..x..o.."), snare=("....x.......x...", "....x.......x..."), ghost=(".......o.......o", ".......o.o......"), hat=("x.o.x.o.x.o.x.oo", "x.o.x.o.x.o.x.o."), open=("................", "..............x.")),
    candle=dict(kick=("x.........o.....", "x......o..o....."), snare=("....o.......o...", "....o.......o..."), ghost=("..........o.....", ".......o........"), hat=("x...x..ox...x..o", "x...x..ox...x..."), open=("................", "................")),
    road=dict(kick=("x.....x..xo.....", "x..o..x...x....."), snare=("....x.......x...", "....x.......x..o"), ghost=(".......o.o.....o", ".......o.o....o."), hat=("x.o.x.o.x.o.x.o.", "x.o.x.oox.o.x.o."), open=("..............x.", "......x.........")),
    castle=dict(kick=("x.x.......xx....", "x.x.......x..x.."), snare=("....x.......x...", "....x.........x."), ghost=(".......o.o.....o", ".o.....o.o..o..o"), hat=("x.x.x.x.x.x.x.x.", "x.x.x.x.x.x.x.x."), open=("................", "..........x.....")),
    fair=dict(kick=("x.....o..x..", "x...o....x.."), snare=("......x.....", "......x....o"), ghost=("...oo....oo.", "..o..o...oo."), hat=("x.o.o.x.o.o.", "x.o.o.x.o.o."), open=("..........x.", "............")),
)
ARPS = dict(walk=[0, None, 2, None, 1, None, 3, 2, 0, None, 2, None, 3, None, 1, None], candle=[0, None, None, None, 1, None, 2, None, 3, None, None, None, 2, None, 1, None], road=[0, None, 2, 1, 3, None, 2, 1, 0, None, 3, 1, 2, None, 1, 2], castle=[0, 1, 2, 3, 4, 3, 2, 1, 0, 1, 2, 3, 4, 3, 2, 1], fair=[0, None, 2, None, 1, None, 3, None, 2, None, 1, None])
BASSES = dict(walk=[(0, 0, 1.3), (1.5, 0, .4), (2, 7, 1.2), (3.5, 12, .4)], candle=[(0, 0, 1.8), (2, 7, 1.6)], road=[(0, 0, 1.4), (1.75, 0, .25), (2.5, 7, .5), (3, 12, .5), (3.5, 7, .5)], castle=[(0, 0, .9), (1, 0, .4), (1.5, 12, .4), (2.5, 0, .4), (3, 7, .9)], fair=[(0, 0, 1.2), (1.5, 7, 1.2)])

def arrange(name, world):
    song = SONGS[name](); who = BAND[world] | OTHER.get(name, {}).get(world, {}); r = np.random.default_rng(sum(map(ord, name + world))); S.LONG = song.long; stems = {k: np.zeros((2, 2, song.long), np.float32) for k in LOUDNESS}; made = {}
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
    def play(role, voice, beat, beats, n, loud=1., **how):
        if not song.quiet(beat) or role == "runs": put(role, note(voice, n, song.seconds(beat, beats)), beat, loud * (1 + r.normal(0, .07)), **how)
    def soft(n, seconds, choir): return S.pad(n, seconds, r, bright=who["pad"] * (1.4 if choir else 1), vowel=choir)

    for at, beats, n in song.tune:
        _, level, part = song.level(at); voice = [*who["lead"], (harpsichord, 0)][part]
        play("lead", voice, at, beats * .95, n, 1.1 if at % 1 == 0 else .92, pan=.1)
        if beats >= 1 and level and r.random() < .2: play("lead", voice, at - .12, .1, n - 1, .5, pan=.1)
        if level == 2: play("also", who["also"], at, beats * .95, n - 12 if n > 81 else n, pan=-.35)
        elif level == 1 and beats >= 1.5: play("also", who["also"], at + 1, beats - 1 or 1, n - 5, .7, pan=-.4)
    for at, beats, notes, low in song.chords:
        _, level, part = song.level(at)
        for n in notes[:3] if level else notes:
            key = ("pad", n, round(song.seconds(at, beats), 1))
            if key not in made: made[key] = soft(n, key[2], who["choir"])
            if not song.quiet(at): put("pad", made[key], at, echo=.5, loose=0)
        for k, n in enumerate(notes):
            if name == "fair":
                for b in (.5, 1, 2, 2.5): play("comp", who["comp"], at + b, .3, n, .8, pan=-.4 + .15 * k)
            elif name in ("road", "walk", "candle"):
                for b in ((0, 1.5) if beats < 4 else (0, 1.5, 2.75) if level else (0,)): play("comp", who["comp"], at + b + k * .015, 1.2 if level else beats * .9, n, .9 if b else 1, pan=-.4 + .15 * k)
            else: play("comp", who["comp"], at, beats * .95 if level < 2 else 1.4, n, pan=-.4 + .15 * k)
        up = [*notes, notes[1] + 12]; steps = ARPS[name]
        for i in range(int(beats * 4)):
            k = steps[i % len(steps)]
            if k is None or not level and i % 2 and name != "road" and not song.calm: continue
            play("arp", who["arp"], at + i / 4, .3, up[k] + (12 if name == "castle" and level == 2 else 0), 1. if i % 4 == 0 else .75, pan=.45 - .1 * k)
        for b, up_by, long in BASSES[name]:
            if b < beats and (level or b == 0): play("bass", who["bass"], at + b, long if level else beats * .8, low + up_by + (12 if low < 32 else 0), 1. if b == 0 else .8, echo=.08)

    kit = {k: [drum(r, k, who["deep"]) for _ in range(3)] for k in ("kick", "snare", "ghost", "hat", "open", "crash", "low", "slap", "jingle")}
    if who.get("hands"): kit |= dict(kick=[a + .5 * b for a, b in zip(kit["low"], kit["kick"])], ghost=kit["slap"], snare=[.8 * a + .6 * b for a, b in zip(kit["slap"], kit["snare"])], open=kit["jingle"])
    where = dict(kick=0, snare=.05, ghost=-.2, hat=.35, open=.4, crash=-.3); force = dict(kick=1.1, snare=.9, ghost=.38, hat=.22, open=.24, crash=.35)
    def hit(kind, beat, loud=1.):
        if not song.quiet(beat): v = kit[kind][r.integers(3)]; put("drums", v / abs(v).max(), beat + (.02 if beat * 4 % 2 == 1 else 0), loud * force[kind] * (1 + r.normal(0, .08)), pan=where[kind], echo=.05 if kind == "kick" else .14, loose=.0015)
    for bar, (at, meter) in enumerate(song.bars):
        _, level, part = song.level(at); steps = int(meter * 4); beats = BEATS[name]; last = bar % 8 == 7
        if level and not song.calm and any(abs(l[0] - at) < .1 for l in song.levels): hit("crash", at)
        if level == 0:
            for i in range(0, steps, 4 if name != "fair" else 6): hit("hat", at + i / 4, .8)
            if last and not song.calm:                 # it wakes up
                for i in range(steps // 2, steps): hit("snare" if i % 4 == 0 else "ghost", at + i / 4, .4 + .6 * i / steps)
            continue
        order = list(range(steps))
        if last and song.calm: order[12:] = [8, 9, 6, 7]      # one small stumble
        elif level == 2 and bar % 4 == 3 or last:         # the break is cut up: pieces of it come again, or in another order
            piece = 3 if name == "fair" else 4; cuts = [list(range(a, a + piece)) for a in range(0, steps, piece)]; order = cuts[0] + [x for _ in range(len(cuts) - 1) for x in cuts[r.integers(len(cuts))]]
        for i, from_ in enumerate(order):
            for kind, lines in beats.items():
                c = lines[bar % 2][from_]
                if c != ".": hit(kind, at + i / 4, 1. if c == "x" else .65)
        if last and level == 2 and not song.calm:      # a roll into the next part
            for i in range(8): hit("snare", at + meter - 1 + i / 8, .3 + i * .08)
        if bar % 8 == 0 and name == "castle": play("bell", (bell, 0), at, 4, 50, pan=-.2, echo=.6)
    for at, n, way in song.runs: play("runs", who["arp"], at, .12, n, .6 + .5 * way, pan=(way - .5) * 1.5, loose=.002)

    m = S.Mix.__new__(S.Mix); m.dry = np.zeros((2, song.long)); m.wet = np.zeros((2, song.long)); meter = pyloudnorm.Meter(RATE); told = []
    for role, (dry, wet) in stems.items():
        if not dry.any(): continue
        if role == "drums": high = abs(dry).max() * .55; dry[:] = np.tanh(dry / high) * high; wet[:] = np.tanh(wet / high) * high       # pressed together, like an old sampler
        is_loud = meter.integrated_loudness(dry.T.astype(float)); g = 10 ** ((LOUDNESS[role] + (who["drums"] if role == "drums" else 0) - is_loud) / 20); told.append(f"{role} {is_loud:.0f}")
        m.dry += dry * g; m.wet += wet * g
    v = m.done(*who["room"], f"try_{name}_{world}"); print(f"{name:7}{world:7}{song.long / RATE:6.1f} s  peak {abs(v).max():.2f}  {', '.join(told)}", flush=True)

if __name__ == "__main__":
    songs = [n for n in sys.argv[1:] if n in SONGS] or list(SONGS); worlds = [n for n in sys.argv[1:] if n in BAND] or list(BAND)
    with Pool(4) as pool: pool.starmap(arrange, [(s, w) for s in songs for w in worlds], chunksize=1)
