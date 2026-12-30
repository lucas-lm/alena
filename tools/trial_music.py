"""PROTOTYPE: three darker, more chaotic songs, each with five arrangements, into audio/try_<song>_<world>.ogg.

    python3 tools/trial_music.py                 # all
    python3 tools/trial_music.py waltz garden    # one

dark    the song of the game in D minor, at twice the speed
waltz   a waltz with a beat too many, which gets faster until it trips
parade  a tiptoe march that runs wild

As in sound.py, the five arrangements of a song have the same length, speed, chords and melody. What the owner does not choose goes.
"""
import re, sys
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
    Fd=("F#2", "A3 C4 Eb4 F#4"), As=("A1", "A3 D4 E4 A4"))
def chord(name): low, notes = CHORD[name]; return [pitch(n) for n in notes.split()], pitch(low)


# ---- The three songs ----

class Song:
    def __init__(s, swing=.5):
        s.tune, s.chords, s.bars, s.levels, s.speeds, s.runs, s.stops, s.jokes = [], [], [], [], [], [], [], []; s.beats = 0.; s.swing = swing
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

def dark():
    s = Song(swing=.6); flat = {66: 65, 78: 77, 59: 58, 71: 70, 83: 82, 85: 85}
    bars = "Dm Bb Gm As,A7 Dm F Gm As,A7 Dm Bb Ed As,A7 Dm Gm Ed,A7 Dm Gm A7 F Bb Gm Ed Dm,Bb Ed,A7".split(); tune = []; at = 0.
    for a, beats, note in S.TUNE:
        if a > at: tune.append((None, a - at))
        n = flat.get(note, note); tune.append((n - 1 if n % 12 == 1 and int(a // 4) in (5, 18) else n, beats)); at = a + beats
    if at < 96: tune.append((None, 96 - at))
    def piece(a, b):
        out = []; at = 0.
        for n, beats in tune:
            if a <= at < b: out.append((n, beats))
            at += beats
        return out
    for level, speed in ((0, 126), (1, 140)):
        for i, (a, b) in enumerate(((0, 32), (32, 64), (64, 96))): s.part(min(level + (i > 0), 2), speed + i * 4, 4, " ".join(bars[a // 4:b // 4]), piece(a, b), who=(0, 1, 0)[i])
    for top in (0, 96):
        s.run(top + 16, "E5", "D6"); s.run(top + 32, "A5", "D5", .25); s.run(top + 64, "C#5", "D6", .125); s.run(top + 80, "D6", "G5", .25)
        s.stops.append((top + 93.9, top + 95.99)); s.jokes.append(top + 94)
    s.run(96, "A4", "D5", .25); s.run(192, "D6", "A4", .125)
    return s.ready()

def waltz():
    s = Song()
    head = "D5 F5 A5 | G#5:.5 A5:.5 F5 D5 | Bb5:1.5 A5:.5 G5 | G5:.5 A5:.5 G5:.5 F5:.5 E5"
    a1 = head + "| F5 E5:.5 F5:.5 A5 | D6 Bb5 F5 | G5 Eb5 C#5 | D5:2 -"
    a2 = head + "| A5:.5 Bb5:.5 A5:.5 G#5:.5 A5 | C6 Eb6 D6:.5 C6:.5 | Bb5 G5 C#5 | D5 D6 -"
    b = "C6:1.5 A5:.5 F5 | Bb5:1.5 G5:.5 E5 | A5 C6 F6 | Eb6 D6:.5 C6:.5 F#5 | G5 Bb5 D6 | A5:1.5 F5:.5 D5 | E5:.5 F5:.5 G#5 B5 | C#6 A5 -"
    ca, cb = "Dm Bb Gm A7 Dm Bb Eb:2,A7:1 Dm", "Dm Bb Gm A7 Dm Fd Gm:2,A7:1 Dm"; ca, cb = ca.replace("Dm Bb Gm", "Dm Dm Gm", 1), cb.replace("Dm Bb Gm", "Dm Dm Gm", 1)
    def turn(n, *four): return " ".join(f"{x}:.5" for x in (n, *four))
    low = [turn(n, "A5", "F5", "A5", n, "A5") for n in ("D5", "C#5", "C5", "B4")]
    c1 = " ".join(low) + " " + turn("Bb4", "Bb5", "F5", "D5", "F5", "Bb5") + " " + turn("A5", "G5", "E5", "C#5", "E5", "G5") + " F5 D5 A4 E5:.5 F5:.5 E5:.5 D5:.5 C#5:.5 E5:.5"
    c2 = " ".join(low) + " " + turn("Bb4", "Bb5", "F5", "D6", "Bb5", "F5") + " " + turn("A5", "Bb5", "B5", "C6", "C#6", "D6") + " " + turn("Eb6", "D6", "C#6", "D6", "Eb6", "E6") + " C#6 - -"
    s.part(0, 150, 3, ca, a1, extra=1); s.part(1, 156, 3, cb, a2, extra=1); s.part(0, 144, 3, "F C7 F D7 Gm Dm E7 A7", b, who=1); s.part(1, 160, 3, ca, a1, extra=1)
    s.part(1, 166, 3, "Dm Dmc Dmb Bo Bb A7 Dm A7", c1); s.part(2, 196, 3, "Dm Dmc Dmb Bo Bb A7 Eb A7", c2, extra=2)
    s.speeds[-2:] = [(s.beats - 10, 226), (s.beats - 5, 200), (s.beats - 3, 120)]; s.stops.append((s.beats - 4.01, s.beats - 2))
    s.run(25, "D5", "D6", .125); s.run(50, "C#5", "C6", .125); s.run(74, "E5", "D6", .25); s.run(99, "A5", "D5", .25); s.run(123, "G#4", "D5", .25)
    s.run(s.beats, "G#5", "D5", .25)
    return s.ready()

def parade():
    s = Song(swing=.53)
    a = "D5:.5 -:.5 F5:.5 -:.5 A5:.5 G#5:.5 A5 | F5:.5 E5:.5 F5:.5 G#5:.5 A5 - | Bb5:.5 -:.5 G5:.5 -:.5 D6:.5 C#6:.5 D6 | Bb5:.5 A5:.5 G5:.5 E5:.5 C#5 - |" \
        "D5:.5 -:.5 F5:.5 -:.5 A5:.5 G#5:.5 A5 | D6:.5 C6:.5 Bb5:.5 A5:.5 Bb5 F5 | E5:.5 G#5:.5 B5:.5 D6:.5 C#6:.5 Bb5:.5 G5:.5 E5:.5 | D5 A5:.5 A5:.5 D5 -"
    b = "C#6:1.5 Bb5:.5 A5 - | A5:.25 Bb5:.25 C#6:.5 D6:.5 C#6:.5 Bb5:.5 A5:.5 G5 | F5:.5 A5:.5 Bb5:.5 D6:.5 F6 D6 | E6:.5 D6:.5 C#6:.5 Bb5:.5 A5:2 |" \
        "G5:.5 Bb5:.5 D6:.5 Bb5:.5 G5 D6 | C#6:.5 D6:.5 C#6:.5 Bb5:.5 A5 E5 | D6:.5 C6:.5 Bb5:.5 A5:.5 G5:.5 F5:.5 E5:.5 D5:.5 | C#5:.5 E5:.5 G5:.5 Bb5:.5 A5 -"
    c = "A5:2 -:2 | A5 G#5:.5 A5:.5 F5 - | A5:2 G5:.5 F5:.5 E5 | B4:.5 D5:.5 G#5 F5 - | D5:.5 F5:.5 Bb5 A5 G5 | E5:.5 G5:.5 C#6 Bb5 - | A5:.5 -:3.5 | -:4"
    ca, cb = "Dm Dm Gm A7 Dm Bb E7,A7 Dm", "A7 A7 Bb A7 Gm A7 Bb A7"
    s.part(0, 138, 4, ca, a); s.part(1, 144, 4, ca, a); s.part(1, 146, 4, cb, b, who=1); s.part(1, 134, 4, "Dm Dmc Dmb Bo Bb A7 Dm A7", c)
    s.part(2, 160, 4, ca, a); s.part(2, 166, 4, cb, b, who=1); s.part(2, 176, 4, ca, a)
    s.levels[3] = (96., 0, 1); s.stops += [(120.6, 126.9), (s.beats - 1.01, s.beats)]; s.jokes += [122, 124]
    s.run(32, "A4", "D5", .25); s.run(64, "D5", "C#6", .125); s.run(80, "A5", "C#5", .25); s.run(128, "A4", "D6", .125); s.run(144, "E5", "D6", .125); s.run(160, "D5", "C#6", .125)
    s.run(176, "D6", "G5", .25); s.run(192, "C#5", "D6", .125); s.run(208, "E5", "D6", .125)
    return s.ready()

SONGS = dict(dark=dark, waltz=waltz, parade=parade)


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

def drum(r, kind):
    t = times(.4); n = r.standard_normal(len(t))
    if kind == "thud": return np.sin(2 * np.pi * np.cumsum(62 + 80 * np.exp(-t * 32)) / RATE) * np.exp(-t * 13) + .05 * band(n, 500, 2500) * np.exp(-t * 90)
    if kind == "brush": return band(n, 1800, 7500) * np.exp(-t * 24) * np.minimum(t * 180, 1)
    if kind == "snare": return band(n, 1200, 6500) * np.exp(-t * 20) + modes([(190, .8, .1), (330, .4, .07)], .4)
    if kind == "jingle": return sum(band(n, 5200, 11000) * np.exp(-((t - .012 - i * .021) / .010) ** 2) * (1 - i * .22) for i in range(4))
    if kind == "clack": return modes([(1750, 1, .05), (2900, .5, .03), (870, .4, .04)], .4)
    if kind == "clock": return modes([(1150, 1, .05), (610, .8, .05)], .4)
    if kind == "clop": return modes([(820, 1, .06), (430, .9, .07)], .4)
    if kind == "ice": return modes([(3300, 1, .10), (5150, .6, .07)], .4)
    if kind == "anvil": return modes([(1240, 1, .30), (2110, .7, .22), (3420, .4, .12)], .4)

def joke(world, r):
    """What is heard where everybody else has stopped."""
    if world == "garden":        # an owl
        t = times(.62); f = 392 * (1 - .05 * t); call = np.exp(-((t - .10) / .055) ** 2) * .8 + np.exp(-((t - .40) / .11) ** 2); return (np.sin(2 * np.pi * f * t) + .12 * np.sin(4 * np.pi * f * t)) * call
    if world == "marsh":         # a frog
        t = times(.34); return band(np.sign(np.sin(2 * np.pi * 96 * t)) * (.55 + .45 * np.sin(2 * np.pi * 27 * t)), 280, 1100) * np.sin(np.pi * t / .34) ** 1.2
    if world == "frost": return S.add(S.add(glassbell(93, 1, r), glassbell(92, 1, r) * .8, .11), glassbell(87, 1, r) * .7, .22)
    if world == "cave":          # two drops
        t = times(.12); d = lambda f: np.sin(2 * np.pi * f * t * (1 + t * 2)) * np.exp(-t * 38); return S.add(d(900), d(1300) * .8, .19)
    t = times(.5); return np.sin(2 * np.pi * np.cumsum(700 + 900 * np.sin(np.pi * t / .5) ** 2) / RATE) * np.sin(np.pi * t / .5) ** .7      # sky: a slide whistle


# ---- Who plays in each world. A voice: instrument, up or down in half tones ----

BAND = dict(
    garden=dict(lead=[(toypiano, 12), (fiddle, 0)], also=(fiddle, 0), comp=(harpsichord, 0), bass=(S.pizz, 0), runs=(toypiano, 12), hits=("thud", "brush", "jingle"), pad=.8, room=(1.3, 5600), echo=.24),
    frost=dict(lead=[(glassbell, 12), (ghost, 0)], also=(ghost, 0), comp=(S.celesta, 12), bass=(S.felt, 12), runs=(glassbell, 12), hits=("thud", "ice", "jingle"), pad=1.0, room=(2.6, 6800), echo=.42),
    sky=dict(lead=[(calliope, 0), (accordion, 0)], also=(calliope, 12), comp=(S.harp, 0), bass=(tuba, 0), runs=(S.harp, 12), hits=("thud", "snare", "jingle"), pad=1.4, room=(1.8, 7000), echo=.32),
    marsh=dict(lead=[(S.reed, -12), (accordion, 0)], also=(bones, 0), comp=(S.marimba, 0), bass=(bassoon, 0), runs=(S.reed, 0), hits=("thud", "clop", "clack"), pad=.55, room=(1.4, 4200), echo=.24),
    cave=dict(lead=[(organ, 0), (bones, 0)], also=(bones, 0), comp=(S.felt, 0), bass=(organ, 0), runs=(bones, 0), hits=("thud", "clock", "anvil"), pad=.42, room=(2.8, 3800), echo=.42),
)
LOUDNESS = dict(lead=-20, also=-26, comp=-24.5, bass=-25, runs=-25, hits=-29, pad=-30.5, bell=-28, joke=-24)       # in LUFS, each while it plays

def arrange(name, world):
    song = SONGS[name](); who = BAND[world]; r = np.random.default_rng(sum(map(ord, name + world))); S.LONG = song.long; stems = {k: np.zeros((2, 2, song.long), np.float32) for k in LOUDNESS}
    def put(role, v, beat, loud=1., pan=0., echo=None, loose=.004):
        if v.ndim == 1: v = np.array([v * np.cos((pan + 1) * np.pi / 4), v * np.sin((pan + 1) * np.pi / 4)]) * 1.2
        where = np.arange(v.shape[1]) + int(song.at(beat) + r.normal(0, loose) * RATE); where %= song.long; e = who["echo"] if echo is None else echo
        stems[role][0][:, where] += v * loud; stems[role][1][:, where] += v * loud * e
    def play(role, voice, beat, beats, note, loud=1., **how):
        if song.quiet(beat) and role not in ("runs", "joke"): return
        v = voice[0](note + voice[1], song.seconds(beat, beats), r); put(role, v / abs(v).max(), beat, loud * (1 + r.normal(0, .08)), **how)

    before = None
    for i, (at, beats, note) in enumerate(song.tune):
        _, level, part = song.level(at); voice = who["lead"][part]
        if not song.quiet(at):
            if voice[0] is ghost: v = ghost(note, song.seconds(at, beats * .97), r, before); put("lead", v / abs(v).max(), at, pan=.12, loose=0)
            else: play("lead", voice, at, beats * (.92 if beats > .5 else .8), note, 1.12 if at % 1 == 0 else .92, pan=.12)
            if beats >= 1 and level > 0 and r.random() < (.22, .3, .4)[level]: play("lead", voice, at - .14, .12, note - 1, .55, pan=.12)      # it slips on the way to a note
            if level == 2: play("also", who["also"], at, beats * .9, note, pan=-.35)
            elif level == 1 and beats >= 1.5: play("also", who["also"], at + .5, beats - .5, note - 12 if who["also"][1] <= 0 else note, .6, pan=-.4)       # it answers
        before = note
    for at, beats, notes, low in song.chords:
        _, level, part = song.level(at)
        if not song.quiet(at) and level < 2: 
            for n in notes[:3]: put("pad", S.pad(n, song.seconds(at, beats), r, bright=who["pad"]), at, echo=.5, loose=0)
        fifth = low + 7 if low < 41 else low - 5
        if name == "waltz":
            bassline = [(0, low, 1.)] + ([(2.5, low + 12, .5)] if level == 2 else []); chops = [(b, 1.) for b in (1, 2) if b < beats]
        elif name == "dark":
            bassline = [(0, low, 1.), (2, fifth, .85)] if beats > 2 else [(0, low, 1.)]
            chops = [(b, 1.) for b in (1, 3) if b < beats] + ([(b + .5, .6) for b in (1, 3) if b < beats] if level else [])
            if level == 2: bassline += [(b + .5, low + 12, .5) for b in range(0, int(beats), 2)]
        else:
            bassline = [(b, low if b % 4 == 0 else fifth, 1.) for b in range(0, int(beats), 2)]; chops = [(b + .5, 1.) for b in range(int(beats))] if level else [(b, .9) for b in (1, 3) if b < beats]
            if level == 2: bassline += [(b, low + 12, .7) for b in range(1, int(beats), 2)]
        for b, n, loud in bassline: play("bass", who["bass"], at + b, .7, n, loud, echo=.12)
        for b, loud in chops:
            for k, n in enumerate(notes[:3] if level < 2 else notes): play("comp", who["comp"], at + b + (k * .02), .4, n, loud * (.8 if k else 1), pan=-.4 + .12 * k)
    thud, tick, shine = who["hits"]
    def hit(kind, beat, loud, pan=0.):
        if not song.quiet(beat): v = drum(r, kind); put("hits", v / abs(v).max(), beat, loud, pan=pan, echo=.2 if kind == "thud" else None)
    for bar, (at, meter) in enumerate(song.bars):
        _, level, part = song.level(at)
        hit(thud, at, (.6, 1., 1.2)[level])
        if name == "waltz":
            for b in (1, 2): hit(tick, at + b, (.25, .45, .7)[level], .3)
            if level and bar % 2: hit(shine, at + 2.5, .35, .5)
            if level == 2: hit(shine, at + 1.5, .4, .5); hit(tick, at + .5, .35, -.3)
        else:
            if level or name == "parade": hit(thud, at + 2, (.4, .8, 1.)[level])
            for b in (1, 3): hit(tick, at + b, (.3, .6, .8)[level], .3)
            for b in range(4):
                if level == 2 or level and b % 2: hit(shine, at + b + .5, .4, .5)
            if level == 2 and bar % 4 == 3:
                for i in range(6): hit(tick, at + 2.5 + i * .25, .3 + i * .08, -.5 + i * .2)       # a roll that stumbles into the next bar
        if bar % 8 == 0 and (world in ("cave", "frost") or level == 2): play("bell", (bell, 0), at, 4, 62 if world != "cave" else 50, pan=-.2, echo=.6)
    for at, note, way in song.runs: play("runs", who["runs"], at, .12, note, .6 + .5 * way, pan=(way - .5) * 1.5, loose=.002)
    for at in song.jokes: v = joke(world, r); put("joke", v / abs(v).max(), at, pan=.3, echo=.6)
    m = S.Mix.__new__(S.Mix); m.dry = np.zeros((2, song.long)); m.wet = np.zeros((2, song.long)); m.rng = r; meter = pyloudnorm.Meter(RATE); told = []
    for role, (dry, wet) in stems.items():
        if not dry.any(): continue
        is_loud = meter.integrated_loudness(dry.T.astype(float)); g = 10 ** ((LOUDNESS[role] - is_loud) / 20); told.append(f"{role} {is_loud:.0f}")
        m.dry += dry * g; m.wet += wet * g
    v = m.done(*who["room"], f"try_{name}_{world}")
    print(f"{name:7}{world:7}{song.long / RATE:6.1f} s  peak {abs(v).max():.2f}  {', '.join(told)}", flush=True)

if __name__ == "__main__":
    songs = [n for n in sys.argv[1:] if n in SONGS] or list(SONGS); worlds = [n for n in sys.argv[1:] if n in BAND] or list(BAND)
    with Pool(4) as pool: pool.starmap(arrange, [(s, w) for s in songs for w in worlds], chunksize=1)
