"""Composes the music and makes all sounds of the game into audio/.

    pip install numpy scipy soundfile pyloudnorm
    python3 tools/sound.py            # everything
    python3 tools/sound.py music      # only the song, or: effects

The game does not need this file. It is here so that the song or a sound can be changed.

There is one song with five arrangements, one for each world. They have the same length, speed, chords and melody, so
the game can go from one to another at any moment (scripts/sound.gd). To keep it that way, change CHORDS and TUNE for all
worlds together; what is different is only who plays. The marsh and the cave have other notes in the bass, mostly a third lower: that
alone makes the same chords darker.

The song is in D major. The sounds you hear all the time only use D, E and A, which fit nearly all of its chords.
"""
import sys
from pathlib import Path
import numpy as np
import soundfile as sf
import pyloudnorm
from scipy import signal

OUT = Path(__file__).resolve().parent.parent / "audio"
RATE = 32000
BEAT = 25264                       # dots of sound in a beat: 76 beats a minute
BARS = 24
LONG = BEAT * 4 * BARS             # 76 seconds, and it repeats without a seam
LOUD = -21.0                       # how loud each arrangement is, in LUFS

# bar, beat, beats, notes of the chord, bass, bass in the dark worlds
CHORDS = []
def _chords():
    D, D7, Bm, G, As, A = (57, 62, 66, 69), (57, 61, 66, 69), (59, 62, 66, 69), (55, 59, 62, 66), (57, 62, 64, 69), (57, 61, 64, 69)
    Fm, Em, Gm, A7s, A7 = (57, 61, 64, 66), (55, 59, 62, 64), (55, 58, 62, 64), (55, 57, 62, 64), (55, 57, 61, 64)
    song = [[(D, 38, 35)], [(Bm, 47, 43)], [(G, 43, 40)], [(As, 45, 42), (A, 45, 42)], [(D7, 38, 35)], [(Fm, 42, 38)], [(G, 43, 40)], [(As, 45, 42), (A, 45, 45)],
            [(D, 38, 35)], [(Bm, 47, 43)], [(Em, 40, 40)], [(As, 45, 42), (A, 45, 42)], [(D, 42, 35)], [(G, 43, 40)], [(Em, 40, 40), (A7, 45, 45)], [(D, 38, 35)],
            [(G, 43, 40)], [(A, 45, 42)], [(Fm, 42, 38)], [(Bm, 47, 43)], [(G, 43, 40)], [(Gm, 43, 40)], [(D, 42, 35), (Bm, 47, 43)], [(Em, 40, 40), (A7s, 45, 45)]]
    for bar, parts in enumerate(song):
        for i, (notes, low, dark) in enumerate(parts): CHORDS.append((bar * 4 + i * 2, 4 // len(parts), notes, low, dark))
_chords()

# the melody: a note and how many beats; 0 is a rest. One line for four bars
TUNE = []
def _tune():
    lines = [(78, 1.5, 76, .5, 74, 1, 69, 1, 71, 1.5, 74, .5, 78, 2, 76, 1.5, 74, .5, 71, 1, 74, 1, 76, 3, 0, 1),
             (78, 1.5, 76, .5, 74, 1, 69, 1, 69, 1, 73, 1, 76, 2, 74, 1.5, 71, .5, 69, 1, 71, 1, 69, 3, 0, 1),
             (78, 1.5, 76, .5, 74, 1, 69, 1, 71, 1.5, 74, .5, 78, 2, 79, 1.5, 78, .5, 76, 1, 71, 1, 76, 2, 74, 1, 73, 1),
             (74, 1, 78, 1, 81, 2, 83, 1.5, 81, .5, 78, 1, 74, 1, 76, 1, 78, 1, 76, 1, 73, 1, 74, 3, 0, 1),
             (71, 1, 74, 1, 79, 2, 81, 1.5, 79, .5, 76, 2, 73, 1, 76, 1, 81, 2, 78, 3, 0, 1),
             (71, 1, 74, 1, 79, 1, 83, 1, 82, 1.5, 81, .5, 79, 2, 78, 2, 74, 1, 78, 1, 76, 2, 74, 1, 76, 1)]
    at = 0.0
    for line in lines:
        for note, beats in zip(line[::2], line[1::2]):
            if note: TUNE.append((at, beats, note))
            at += beats
    assert at == BARS * 4
_tune()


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
def bass(note, held, rng): return struck(note, [(1, 1, 2.2), (2, .5, 1.5), (3, .22, .9), (4, .08, .5)], .012)

def blown(note, held, rng, partials, breath, attack, wide=.0035):
    t = times(held + .22); late = np.clip((t - .25) / .5, 0, 1); f = hertz(note)
    turn = np.cumsum(f * (1 + wide * late * np.sin(2 * np.pi * 4.7 * t + rng.random() * 6) - .012 * np.exp(-t * 40))) / RATE
    v = sum(a * np.sin(2 * np.pi * k * turn) for k, a in partials if f * k < RATE * .45)
    v += breath * band(rng.standard_normal(len(t)), f * .9, min(f * 2.4, RATE * .45)) * (1 + 2 * np.exp(-t * 14))
    return v * np.minimum(t / attack, 1) ** 1.3 * np.clip((t[-1] - t) / .2, 0, 1) ** 1.4 * (1 - .18 * np.clip(t / max(held, .01), 0, 1))
def flute(note, held, rng): return blown(note, held, rng, [(1, 1), (2, .16), (3, .06), (4, .015)], .10, .07)
def reed(note, held, rng): return blown(note, held, rng, [(1, 1), (2, .05), (3, .34), (4, .03), (5, .15), (7, .05)], .03, .05, .0025)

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


# ---- Mixing ----

class Mix:
    """A loop: what goes past its end comes in again at its start, and so does the echo."""
    def __init__(s, seed): s.dry = np.zeros((2, LONG)); s.wet = np.zeros((2, LONG)); s.rng = np.random.default_rng(seed)
    def put(s, v, beat, loud, pan=0., echo=.3, loose=.006):
        if v.ndim == 1: v = np.array([v * np.cos((pan + 1) * np.pi / 4), v * np.sin((pan + 1) * np.pi / 4)]) * 1.2
        at = int(beat * BEAT + s.rng.normal(0, loose) * RATE); where = np.arange(at, at + v.shape[1]) % LONG
        v = v * loud
        s.dry[:, where] += v; s.wet[:, where] += v * echo
    def play(s, who, beat, beats, note, loud, **how): s.put(who(note, beats * BEAT / RATE, s.rng), beat, loud * (1 + s.rng.normal(0, .07)), **how)
    def chords(s, loud, up=0, echo=.5, **how):
        for at, beats, notes, _, _ in CHORDS:
            for n in notes: s.put(pad(n + up, beats * BEAT / RATE, s.rng, **how), at, loud, echo=echo, loose=0)
    def bed(s, v, loud, echo=0.): s.dry += v * loud; s.wet += v * loud * echo
    def done(s, seconds, dark, name):
        """Adds the echo of the place, and brings it to the same loudness as the others."""
        n = int(seconds * 1.3 * RATE); t = np.arange(n) / RATE; r = np.random.default_rng(5); room = np.zeros((2, LONG))
        for side in range(2):
            tail = r.standard_normal(n) * np.exp(-t * 6.9 / seconds); high = below(tail, dark); low = below(tail, dark * .3)
            mix = np.clip(t / (seconds * .5), 0, 1); room[side, int(.018 * RATE):int(.018 * RATE) + n] = high * (1 - mix) + low * mix * 1.5
            room[side] /= np.sqrt((room[side] ** 2).sum())
        v = s.dry + np.fft.irfft(np.fft.rfft(s.wet) * np.fft.rfft(room), LONG)
        three = np.tile(v, 3); three = signal.sosfiltfilt(signal.butter(2, 45, "highpass", fs=RATE, output="sos"), three); v = three[:, LONG:LONG * 2]
        meter = pyloudnorm.Meter(RATE); v = v * 10 ** ((LOUD - meter.integrated_loudness(v.T)) / 20)
        v = np.where(abs(v) < .5, v, np.sign(v) * (.5 + .4 * np.tanh((abs(v) - .5) / .4)))      # only the highest tips get rounder
        v *= 10 ** ((LOUD - meter.integrated_loudness(v.T)) / 20)
        # in pieces, because the encoder cannot take it all at once
        with sf.SoundFile(OUT / f"{name}.ogg", "w", RATE, 2, format="OGG", subtype="VORBIS", compression_level=.88) as f:
            for i in range(0, LONG, 8192): f.write(v.T[i:i + 8192])
        return v

def smooth_noise(rng, low, high, slow, side=2):
    """Wind or water that swells and fades, and repeats without a seam."""
    f = np.fft.rfftfreq(LONG, 1 / RATE); out = []
    swell = sum(np.cos(2 * np.pi * (k * np.arange(LONG) / LONG + rng.random())) / k ** .5 for k in range(2, slow)); swell = .5 + .5 * swell / abs(swell).max()
    for _ in range(side):
        s = rng.standard_normal(len(f)) + 1j * rng.standard_normal(len(f)); s *= np.exp(-(np.log(np.maximum(f, 1) / np.sqrt(low * high)) / np.log(high / low) * 2) ** 2)
        v = np.fft.irfft(s, LONG); out.append(v / v.std() * swell)
    return np.array(out)


# ---- The five arrangements ----

def garden():
    """Late sun: a guitar, a music box that hands the melody to a flute, and birds."""
    m = Mix(1); r = m.rng; m.chords(.018, bright=.8)
    for at, beats, notes, low, _ in CHORDS:
        m.play(bass, at, 2, low, .26, echo=.08)
        if beats == 4: m.play(bass, at + 2.5, 1.5, low + (7 if low < 43 else 0), .13, echo=.08)
        for i, k in enumerate((0, 2, 1, 3, 2, 3, 1, 2)[:beats * 2]): m.play(guitar, at + i / 2, .5, notes[k] + (12 if i == 3 else 0), .21 - .05 * (i % 2), pan=-.3, echo=.22)
    for at, beats, note in TUNE:
        if at < 32: m.play(musicbox, at, beats, note + 12, .15, pan=.25, echo=.4)
        else: m.play(flute, at, beats * .95, note, .145, pan=.12, echo=.42)
        if at >= 64 and beats >= 2: m.play(musicbox, at + 1, 1, note + 12, .06, pan=.4, echo=.5)
    for at in (6.6, 27.3, 47.4, 59.2, 78.7, 91.5): chirp(m, at, .022, r.uniform(-.8, .8))
    return m.done(1.5, 5200, "garden")

def chirp(m, at, loud, pan):
    r = m.rng; f0 = r.uniform(2600, 3600)
    for i in range(r.integers(2, 5)):
        t = times(.09); f = f0 * (1 + .22 * np.sin(np.pi * t / .09 * r.uniform(.8, 1.6)) + .04 * i)
        m.put(np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.sin(np.pi * t / .09) ** 2, at + i * r.uniform(.16, .22), loud, pan=pan, echo=.9)

def frost():
    """A cold evening: glass bells and high strings with much room between them, and a little wind."""
    m = Mix(2); r = m.rng; m.chords(.020, up=12, bright=1.0, echo=.8); m.chords(.012, bright=.6, echo=.6)
    for at, beats, notes, low, _ in CHORDS:
        m.play(felt, at, 3, low + 12, .14, echo=.4)
        if beats == 4:
            for i, k in ((1, 1), (2, 3), (3.5, 2)): m.play(celesta, at + i, 1, notes[k] + 24, .040, pan=(-.5, .5, -.2)[k % 3], echo=.8)
    for at, beats, note in TUNE:
        if beats >= 1: m.play(celesta, at, beats, note + 12, .155 if beats > 1 else .12, pan=.15, echo=.75)
    m.bed(smooth_noise(r, 260, 900, 9), .0045)
    return m.done(3.2, 6500, "frost")

def sky():
    """Noon above the clouds: a harp over two octaves, voices, and a flute."""
    m = Mix(3); m.chords(.026, up=0, bright=1.6, vowel=1, echo=.7); m.chords(.008, up=12, bright=1.6, echo=.8)
    for at, beats, notes, low, _ in CHORDS:
        m.play(bass, at, 3, low, .17, echo=.15)
        run = [low + 12, notes[1], notes[2], notes[3], notes[1] + 12, notes[2] + 12, notes[3] + 12, notes[2] + 12]
        for i in range(beats * 2): m.play(harp, at + i / 2, .5, run[i], .17 - .012 * i, pan=-.5 + i * .13, echo=.45)
    for at, beats, note in TUNE:
        if at < 32: m.play(celesta, at, beats, note + 12, .075, pan=.3, echo=.7)
        m.play(flute, at, beats * .95, note, .10 if at < 32 else .135, pan=.1, echo=.6)
    m.bed(smooth_noise(m.rng, 400, 1300, 7), .0025)
    return m.done(2.6, 7000, "sky")

def marsh():
    """Dusk: wood and a low reed, short bass notes beside the beat, bubbles and frogs."""
    m = Mix(4); r = m.rng; m.chords(.016, up=0, bright=.55, echo=.5)
    for at, beats, notes, _, dark in CHORDS:
        for i in range(0, beats, 2): m.play(pizz, at + i, 1, dark + (0 if i == 0 else 7), .34, echo=.15); m.play(pizz, at + i + 1.5, .5, dark + 12, .15, echo=.15)
        for i, k in enumerate((None, 1, 2, 0, None, 3, 1, 2)[:beats * 2]):
            if k is not None: m.play(marimba, at + i / 2, .5, notes[k], .20 - .05 * (i % 2), pan=-.35 + .2 * k, echo=.28)
    for at, beats, note in TUNE:
        if at < 32 or at >= 64: m.play(reed, at, beats * .9, note - 12, .105, pan=.2, echo=.4)
        else: m.play(marimba, at, beats, note, .20, pan=.3, echo=.45); m.play(marimba, at + .75, beats, note, .05, pan=-.4, echo=.6)
    for at in (3.5, 11.5, 19.75, 30.5, 38.25, 47.5, 55.5, 62.75, 70.5, 79.5, 86.25, 94.5):
        t = times(.16); f = r.uniform(230, 420) * np.exp(t * r.uniform(5, 8)); m.put(np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-t * 26) * np.minimum(t * 300, 1), at, .085, pan=r.uniform(-.7, .7), echo=.6)
    for at in (15.0, 16.0, 44.5, 76.0, 77.0):
        t = times(.34); m.put(band(np.sign(np.sin(2 * np.pi * 88 * t)) * (.6 + .4 * np.sin(2 * np.pi * 26 * t)), 300, 900) * np.sin(np.pi * t / .34) ** 1.5, at, .035, pan=.65 if at < 40 else -.6, echo=.7)
    m.bed(smooth_noise(r, 2600, 4200, 12), .0016)
    return m.done(1.9, 3800, "marsh")

def cave():
    """Deep below: a felt piano, stones that ring, a slow heartbeat, drops of water. Every note has an answer from far away."""
    m = Mix(5); r = m.rng
    for at, beats, notes, _, dark in CHORDS:
        for n in (dark + 12, notes[0], notes[2]): m.put(pad(n, beats * BEAT / RATE, r, bright=.42), at, .036, echo=.5, loose=0)
        m.play(felt, at, 4, dark + 12, .25, echo=.4); m.play(felt, at, 4, dark, .13, echo=.3)
        for i, n in enumerate(notes[:3]): m.play(felt, at + 1 + i * .02, 3, n, .085, pan=-.3, echo=.5)
        if beats == 4: m.play(felt, at + 2.5, 1.5, notes[3], .085, pan=-.2, echo=.5)
        t = times(.5)
        for off, loud in ((0, .20), (.5, .11)): m.put(np.sin(2 * np.pi * np.cumsum(58 + 60 * np.exp(-t * 28)) / RATE) * np.exp(-t * 11) * np.minimum(t * 200, 1), at + off, loud, echo=.25)
    for at, beats, note in TUNE:
        if beats >= 1:
            m.play(chime, at, beats, note, .125, pan=.2, echo=.55)
            for i in (1, 2): m.play(chime, at + .75 * i, beats, note, .125 * .27 ** i, pan=(-.7, .7)[i % 2], echo=.9)
    for at in (5.3, 13.7, 22.4, 29.2, 41.6, 50.9, 60.4, 68.2, 77.7, 88.6):
        t = times(.12); f = r.uniform(1100, 1900); m.put(np.sin(2 * np.pi * f * t * (1 + t * 1.4)) * np.exp(-t * 42), at, .035, pan=r.uniform(-.9, .9), echo=1.6)
    m.bed(smooth_noise(r, 70, 200, 6), .006)
    return m.done(3.6, 3000, "cave")

WORLDS = dict(sky=sky, frost=frost, garden=garden, marsh=marsh, cave=cave)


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

def shift(kind, up):
    """The rift opens like a breath, and the world she lands in answers with three notes of its own: rising when she shifts up."""
    r = np.random.default_rng(70); t = times(.62); q = t / .62; n = r.standard_normal(len(t)); air = np.zeros(len(t))
    low, high = dict(sky=(500, 2600), frost=(900, 4200), garden=(350, 2000), marsh=(220, 1100), cave=(130, 700))[kind]
    for k in range(6):                  # the breath goes up or down with her
        at = k / 5; f = low * (high / low) ** (at if up else 1 - at); air += band(n, f * .75, f * 1.33) / np.sqrt(f / low) * np.exp(-((q - .08 - at * .5) / .16) ** 2)
    air *= np.sin(np.pi * np.clip(q * 1.02, 0, 1)) ** .6; air /= abs(air).max()
    who, notes, wet, long = dict(sky=(harp, (74, 81, 86), .4, 1.3), frost=(celesta, (81, 86, 93), .45, 1.6), garden=(musicbox, (74, 81, 86), .28, .9),
        marsh=(marimba, (57, 62, 69), .35, .9), cave=(chime, (50, 57, 62), .5, 1.7))[kind]
    v = air * .5
    for k, note in enumerate(notes if up else notes[::-1]):
        w = who(note, .4, r) * (.62, .55, .7)[k]
        if kind == "marsh": w += .3 * modes([(hertz(note), 1, .3), (hertz(note) * 1.012, 1, .3)], len(w) / RATE)[:len(w)]
        v = add(v, w[:int(1.3 * RATE)], .10 + k * .085)
    return room(v, long, wet)[:int(1.75 * RATE)]

def effects():
    for kind in ("sky", "frost", "garden", "marsh", "cave", "wood"):
        for i in range(3): save(f"step_{kind}_{i + 1}", step(kind, i), -22)
    for kind in ("sky", "frost", "garden", "marsh", "cave", "water"): save(f"bump_{kind}", bump(kind), -21)
    for kind in WORLDS:
        for up in (True, False): save(f"shift_{kind}_{'up' if up else 'down'}", shift(kind, up), -15)
    r = np.random.default_rng(80)
    save("blocked", add(modes([(220, 1, .12), (233, .7, .10), (110, .8, .16)], .25), modes([(196, 1, .16), (98, .9, .2)], .3), .09), -20)     # the other world does not open
    save("tap", modes([(880, .7, .05), (1760, .25, .025), (440, .6, .05)], .09), -22)
    save("undo", add(add(marimba(81, .1, r) * .6, marimba(76, .1, r) * .8, .055), marimba(69, .1, r), .11)[:int(.45 * RATE)], -18)
    t = times(.5); air = band(r.standard_normal(len(t)), 500, 1900) * np.sin(np.pi * t / .5) ** 2
    save("look", room(air / abs(air).max() * .5 + .5 * np.pad(celesta(86, .3, r)[:int(.4 * RATE)], (int(.1 * RATE), 0))[:len(t)], .6, .3), -18)
    v = np.zeros(1)
    for k, (note, at) in enumerate(((62, 0), (69, .13), (74, .26), (78, .39), (81, .52), (86, .70))): v = add(add(v, guitar(note, 1, r) * .5, at), musicbox(note + 12, 1, r) * (.4 if k < 5 else .6), at)
    for note in (74, 78, 81): v = add(v, celesta(note, 1, r) * .28, .70)
    save("done", room(v, 1.6, .35, 5000)[:int(3.0 * RATE)], -14)
    v = np.zeros(1)
    for k, note in enumerate((69, 64, 62, 57)): v = add(v, felt(note, 1, r) * .7, k * .17)
    save("lost", room(v, 1.2, .3)[:int(1.9 * RATE)], -16)

if __name__ == "__main__":
    OUT.mkdir(exist_ok=True); which = sys.argv[1:] or ["music", "effects"]
    if "effects" in which: effects()
    for name, play in WORLDS.items():
        if "music" in which or name in which: play()
