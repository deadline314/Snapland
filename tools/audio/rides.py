"""What each ride sounds like from its own fence: its machine and its fairground tune.

Every tune is the park's five-note call in the ride's own instrument. The game plays
a ride slower and flatter until its sticker is on it, so a tune is written once, in
tune, and goes sour in the engine. Whoops are the people watching a run.
"""
from __future__ import annotations

from typing import Callable

import numpy as np

import dsp as d
import instruments as i
from ambience import breathe, creak, hiss, tone
from score import Score

RIDES: dict[str, tuple[float, float, Callable[[Score], dict[str, float]]]] = {}


def ride(name: str, bpm: float, beats: float) -> Callable:
    """The writer fills the score and returns its mix: bus -> LUFS."""
    return lambda write: RIDES.setdefault(name, (bpm, beats, write))


def tune(s: Score, bus: str, voice: Callable, notes: list, gain: float = 0.0, pan: float = 0.0) -> None:
    for beat, length, note in notes:
        s.add(bus, voice(note, length * s.beat), beat, gain, pan)


def waltz(s: Score, chords: list, low: Callable, high: Callable) -> None:
    """Oom-pah-pah, one chord a bar: root, then the rest of the chord twice."""
    for bar, (root, *rest) in enumerate(chords):
        s.add("oom", low(root, 0.8 * s.beat), bar * 3, 0, -0.1)
        for beat in (1, 2):
            for note in rest:
                s.add("pah", high(note, 0.4 * s.beat), bar * 3 + beat, -2.0 * beat, 0.25)


@ride("coaster", 120, 32)
def _(s: Score) -> dict[str, float]:
    """The chain first, then the drop goes by. The tune is only a bell on the station roof."""
    for k in range(64):
        s.add("chain", i.clank(340 if k % 2 else 300, 0.6, 0.035, k % 4, 7), k * 0.25, -abs(k - 40) * 0.12, -0.35)
    hiss(s, "rails", ("high", 70), ("low", 520))
    hiss(s, "wind", ("high", 900), ("low", 5200))
    for bus, top in (("rails", 0), ("wind", 0)):
        s.ride(bus, [(0, top - 20), (15, top - 18), (18, top), (24, top - 3), (29, top - 12), (31, top - 20)])
    for k in range(48):
        s.add("joints", i.clank(150, 0.5, 0.06, k % 3, 6), 16.5 + k * 0.25 + (k % 2) * 0.05, -abs(k - 16) * 0.35, (k / 24) - 1)
    tune(s, "bells", lambda n, sec: i.bell(n + 12, 0.5, 1.0, 0.7, 0.6), [(b, length, note) for b, length, note in s.motif(62, minor=False)])
    s.reverb("joints", 1.2, 0.3)
    s.reverb("bells", 1.8, 0.4)
    return {"chain": -29, "rails": -24, "wind": -29, "joints": -29, "bells": -31}


@ride("swing", 144, 36)
def _(s: Score) -> dict[str, float]:
    chords = [[38, 62, 66, 69], [38, 62, 66, 69], [33, 61, 64, 67], [33, 61, 64, 67], [33, 61, 64, 67], [33, 61, 64, 67], [38, 62, 66, 69], [38, 62, 66, 69], [43, 62, 67, 71], [38, 62, 66, 69], [33, 61, 64, 67], [38, 62, 66, 69]]
    waltz(s, chords, lambda n, sec: i.bass(n, sec, 0.7, 500, 0.2, 0.2, "triangle", 0.7, 1.4), lambda n, sec: i.reed(n, sec, s.rng, 0.6, 15))
    tune(s, "lead", lambda n, sec: i.reed(n, sec * 0.94, s.rng, 0.8, 17), [(0, 2, 74), (2, 1, 81), (3, 2, 79), (5, 1, 78), (6, 5, 73), (12, 2, 74), (14, 1, 81), (15, 2, 79), (17, 1, 76), (18, 5, 78), (24, 2, 83), (26, 1, 81), (27, 2, 78), (29, 1, 74), (30, 2, 76), (32, 1, 73), (33, 3, 74)])
    hiss(s, "chains", ("high", 1700), ("low", 6500))
    breathe(s, "chains", 7, (5,))
    s.reverb("lead", 1.4, 0.3)
    return {"oom": -27, "pah": -29, "lead": -24, "chains": -36}


@ride("ship", 96, 24)
def _(s: Score) -> dict[str, float]:
    """The hull groans at each end of the swing, and the air rushes in between."""
    hiss(s, "rush", ("high", 160), ("low", 1100))
    breathe(s, "rush", 12, (6,))
    for k in range(6):
        s.add("hull", creak(s.rng, 190 + 40 * (k % 2), 1.5), k * 4 + 1.6, -(k % 3), 0.6 if k % 2 else -0.6)
        s.add("hull", i.clank(88, 0.6, 0.2, k % 3, 9), k * 4 + 3.4, -9, -0.6 if k % 2 else 0.6)
    tune(s, "shanty", lambda n, sec: i.reed(n, sec * 0.92, s.rng, 0.7, 21), [(0, 1.5, 62), (1.5, 0.5, 69), (2, 1, 67), (3, 1, 66), (4, 3, 61), (8, 1.5, 62), (9.5, 0.5, 69), (10, 1, 71), (11, 1, 69), (12, 3, 66), (16, 1.5, 67), (17.5, 0.5, 66), (18, 1, 64), (19, 1, 61), (20, 3, 62)])
    s.reverb("hull", 1.8, 0.45)
    s.reverb("shanty", 1.6, 0.4)
    return {"rush": -26, "hull": -27, "shanty": -27}


@ride("cups", 108, 24)
def _(s: Score) -> dict[str, float]:
    for bar in range(4):
        for k, step in enumerate((0, 7, 12, 16, 12, 7)):
            s.add("comb", i.music_box(60 + step + (0, -3, 5, 7)[bar], 0.4, 0.15), bar * 6 + k, -6, -0.4)
    tune(s, "lead", lambda n, sec: i.music_box(n, 0.7, 0.1), [(0, 2, 84), (2, 1, 91), (3, 1.5, 89), (4.5, 1.5, 88), (6, 5, 83), (12, 2, 84), (14, 1, 91), (15, 1.5, 93), (16.5, 1.5, 91), (18, 5, 88)])
    tone(s, "motor", 62, 0, ((1, 1), (2, 0.6), (3, 0.3), (6, 0.12)))
    breathe(s, "motor", 3, (6,))
    for k in range(40):
        low = s.rng.uniform(140, 420)
        n = s.rng.uniform(0.06, 0.14)
        s.add("syrup", d.osc(d.curve(n, [(0, low), (n, low * 2)], True), n) * d.decay(n, n * 0.3, 0.006), s.rng.uniform(0, 24), s.rng.uniform(-12, 0), s.rng.uniform(-0.8, 0.8))
    s.reverb("lead", 1.8, 0.4)
    s.reverb("syrup", 1.0, 0.3)
    return {"comb": -28, "lead": -24, "motor": -30, "syrup": -33}


@ride("octopus", 128, 32)
def _(s: Score) -> dict[str, float]:
    roots = (38, 38, 35, 35, 31, 31, 33, 33)
    for bar, root in enumerate(roots):
        for k in range(8):
            s.add("bass", i.bass(root + (12 if k % 2 else 0), 0.42 * s.beat, 0.7, 1100, 0.12), bar * 4 + k * 0.5, -3 * (k % 2))
        for k, step in enumerate((0, 7, 12, 16, 19, 16, 12, 7)):
            s.add("arp", i.electric(root + 24 + step, 0.4 * s.beat, 0.7), bar * 4 + k * 0.5, -2, 0.6 if k % 2 else -0.6)
        for beat in range(4):
            s.add("drums", i.kick(0.8), bar * 4 + beat, 0)
            s.add("drums", i.hat(0.5, 0.03, beat), bar * 4 + beat + 0.5, -8, 0.3)
    s.pump(("bass", "arp"), range(32), 0.4)
    for k in range(8):
        n = 3.4 * s.beat
        speed = d.curve(n, [(0, 120), (n * 0.5, 260), (n, 120)], True)
        s.add("arms", d.bandpass(d.fm(speed, 0.5, 1.2, n), 160, 2400) * d.adsr(n, 0.3, 2, 0.8, 0.5), k * 4, 0, -0.7 + k * 0.2)
    s.echo("arp", 0.75, 0.4, 0.35)
    return {"bass": -26, "arp": -26, "drums": -27, "arms": -32}


@ride("carousel", 138, 48)
def _(s: Score) -> dict[str, float]:
    chords = [[31, 59, 62, 67], [31, 59, 62, 67], [38, 57, 60, 66], [38, 57, 60, 66], [38, 57, 60, 66], [38, 57, 60, 66], [31, 59, 62, 67], [31, 59, 62, 67], [36, 60, 64, 67], [31, 59, 62, 67], [33, 60, 64, 69], [38, 57, 60, 66], [31, 59, 62, 67], [36, 60, 64, 67], [38, 57, 60, 66], [31, 59, 62, 67]]
    organ = lambda n, sec: i.pipe(n, max(sec * 0.88, 0.09), s.rng, 0.8, (-9, 6, 0, 12, -5)[int(n) % 5])
    waltz(s, chords, organ, organ)
    tune(s, "lead", organ, [(0, 2, 79), (2, 1, 86), (3, 2, 84), (5, 1, 83), (6, 5, 78), (12, 2, 79), (14, 1, 86), (15, 2, 84), (17, 1, 81), (18, 5, 83), (24, 2, 88), (26, 1, 86), (27, 2, 83), (29, 1, 79), (30, 2, 81), (32, 1, 84), (33, 3, 78), (36, 2, 79), (38, 1, 83), (39, 2, 84), (41, 1, 88), (42, 2, 86), (44, 1, 81), (45, 3, 79)])
    for bar in range(16):
        s.add("bells", i.bell(91 if bar % 2 else 86, 0.35, 3.0, 0.5, 1.2), bar * 3, -4, 0.5)
    s.reverb("lead", 1.6, 0.3)
    s.reverb("pah", 1.2, 0.2)
    return {"oom": -28, "pah": -29, "lead": -23, "bells": -36}


@ride("spring", 120, 32)
def _(s: Score) -> dict[str, float]:
    """A crank that gets quicker, a breath, and then the lid."""
    at, gap = 0.0, 1.0
    while at < 21:
        s.add("ratchet", i.clank(620, 0.5, 0.025, int(at) % 4, 5), at, -8 + at * 0.35, -0.2)
        at, gap = at + gap, max(0.22, gap * 0.955)
    tune(s, "box", lambda n, sec: i.music_box(n, 0.7, 0.2), [(b + shift, length, note + up) for shift, up in ((0, 0), (8, 0), (16, 2)) for b, length, note in s.motif(74, minor=False)])
    n = 1.6
    s.add("boing", d.fm(d.curve(n, [(0, 90), (0.1, 420), (0.35, 210), (0.6, 330), (n, 240)], True), 1.4, 2.0, n) * d.decay(n, 0.42, 0.003), 24, 0)
    s.add("boing", i.crash(0.5, 0.8, 1), 24, -4)
    for k in range(6): s.add("boing", d.osc(d.curve(0.2, [(0, 700 - 60 * k), (0.2, 320 - 30 * k)], True), 0.2) * d.decay(0.2, 0.06, 0.002), 26 + k * 0.5, -8 - k)
    tone(s, "motor", 58, 0, ((1, 1), (2, 0.5), (5, 0.12)))
    s.reverb("box", 1.4, 0.35)
    s.reverb("boing", 1.6, 0.35)
    return {"ratchet": -28, "box": -26, "boing": -27, "motor": -34}


@ride("seeds", 72, 18)
def _(s: Score) -> dict[str, float]:
    for bar, root in enumerate((50, 55, 57)):
        for k, step in enumerate((0, 7, 14, 16, 12, 7)):
            s.add("leaves", i.vibes(root + 12 + step, 0.4), bar * 6 + k, -4, 0.7 - 0.28 * k)
        for step in (0, 7, 16):
            s.add("air", i.choir(root + step, 5.4 * s.beat, s.rng, "oo"), bar * 6, 0, 0.0)
    tune(s, "lead", lambda n, sec: i.vibes(n, 0.7), [(0, 1.5, 86), (1.5, 0.5, 93), (2, 1, 91), (3, 3, 90), (6, 1.5, 86), (7.5, 0.5, 91), (8, 1, 90), (9, 3, 88), (12, 1.5, 85), (13.5, 0.5, 88), (14, 1, 86), (15, 3, 81)])
    hiss(s, "wind", ("high", 400), ("low", 2600))
    breathe(s, "wind", 8, (2, 3))
    s.reverb("lead", 2.8, 0.6)
    s.reverb("leaves", 2.4, 0.5)
    return {"leaves": -28, "air": -29, "lead": -26, "wind": -33}


@ride("lift", 100, 32)
def _(s: Score) -> dict[str, float]:
    """Lobby bossa from a small speaker. The cable is much closer than the music."""
    for bar, chord in enumerate(([50, 57, 61, 64, 66], [47, 57, 61, 62, 66], [52, 55, 59, 62, 66], [45, 55, 59, 61, 66]) * 2):
        for beat in (0, 1.5, 3):
            for note in chord[1:]: s.add("lobby", i.electric(note, 0.4 * s.beat, 0.4), bar * 4 + beat, -beat, 0.1)
        for beat, step in ((0, 0), (1.5, 7), (2, 7), (3.5, 0)): s.add("lobby", i.bass(chord[0] - 12 + step, 0.4 * s.beat, 0.6, 500), bar * 4 + beat, -4)
        for beat in range(8): s.add("lobby", i.brush(0.3, 0.03, 3500, 9000, 0.003, beat % 3), bar * 4 + beat * 0.5, -10)
    tune(s, "lobby", lambda n, sec: i.electric(n, sec, 0.7), [(b * 1.0 + shift, length, note) for shift in (0, 16) for b, length, note in s.motif(74, minor=False, stretch=1.5)], 3)
    s.eq("lobby", ("high", 420), ("low", 3000), ("bell", 1300, 5, 0.6))
    s.wobble("lobby", 1.6, 0.2)
    tone(s, "cable", 49, 0, ((1, 1), (2, 0.7), (3, 0.5), (4, 0.2), (7, 0.1)))
    breathe(s, "cable", 5, (2, 3))
    for beat in (5.0, 13.6, 27.0): s.add("shaft", creak(s.rng, s.rng.uniform(180, 320), 1.2), beat, 0, s.rng.uniform(-0.6, 0.6))
    for beat in (9.0, 21.0): s.add("shaft", i.bell(84, 0.6, 1.0, 0.9, 0.5), beat, 2, 0.3)
    s.add("shaft", i.clank(70, 0.9, 0.35, 2, 12), 24, 4)
    s.reverb("shaft", 2.2, 0.6)
    return {"lobby": -27, "cable": -27, "shaft": -28}


@ride("wheel", 66, 18)
def _(s: Score) -> dict[str, float]:
    for bar, chord in enumerate(([38, 57, 62, 66, 73], [35, 57, 62, 66, 69], [43, 57, 59, 62, 66])):
        for k, note in enumerate(chord): s.add("keys", i.electric(note + 12 * (k > 0), 5.0 * s.beat, 0.45), bar * 6 + k * 0.06, -k)
        for note in chord[1:4]: s.add("air", i.strings(note, 5.2 * s.beat, s.rng, 0.5, 1.2, 1.4), bar * 6, 0, 0.0)
    tune(s, "lead", lambda n, sec: i.vibes(n, 0.6), [(0, 1.5, 74), (1.5, 0.5, 81), (2, 1, 79), (3, 3, 78), (6, 1.5, 73), (7.5, 0.5, 78), (8, 1, 76), (9, 3, 74), (12, 1.5, 71), (13.5, 0.5, 78), (14, 1, 76), (15, 3, 73)])
    hiss(s, "wind", ("high", 220), ("low", 1500))
    breathe(s, "wind", 7, (1, 3))
    for beat in (2.4, 8.2, 14.1): s.add("frame", creak(s.rng, s.rng.uniform(140, 210), 1.8), beat, 0, s.rng.uniform(-0.7, 0.7))
    s.reverb("frame", 2.6, 0.6)
    s.reverb("lead", 2.4, 0.5)
    return {"keys": -27, "air": -30, "lead": -27, "wind": -30, "frame": -33}


@ride("tram", 112, 32)
def _(s: Score) -> dict[str, float]:
    """A silent-film piano, the projector, and four wheels over the same joint."""
    for bar, (root, *rest) in enumerate(([38, 62, 66, 69], [35, 62, 66, 71], [40, 62, 67, 71], [33, 61, 64, 67]) * 2):
        for beat in (0, 2): s.add("piano", i.piano(root + (12 if beat else 0), 0.6 * s.beat, 0.6), bar * 4 + beat, -2)
        for beat in (1, 3):
            for note in rest: s.add("piano", i.piano(note, 0.35 * s.beat, 0.45), bar * 4 + beat, -4)
    tune(s, "piano", lambda n, sec: i.piano(n, sec, 0.75), [(b + shift, length, note) for shift in (0, 16) for b, length, note in s.motif(74, minor=False)] + [(8, 0.5, 78), (8.5, 0.5, 79), (9, 1, 81), (10, 1, 78), (11, 1, 74), (12, 3, 76), (24, 0.5, 78), (24.5, 0.5, 79), (25, 1, 81), (26, 1, 79), (27, 1, 73), (28, 3, 74)], 2)
    s.eq("piano", ("high", 200), ("low", 4200))
    s.wobble("piano", 1.2, 0.15)
    for k in range(32 * 6): s.add("reel", d.bandpass(s.rng.standard_normal(d.frames(0.03)), 1500, 6000) * d.decay(0.03, 0.006), k / 6, -3 * (k % 2), 0.5, tight=True)
    for k in range(8):
        for lag in (0, 0.22): s.add("wheels", i.clank(120, 0.6, 0.09, k % 3, 8), k * 4 + lag + 1, 0, -0.3)
    hiss(s, "roll", ("high", 80), ("low", 460))
    s.reverb("wheels", 0.9, 0.25)
    return {"piano": -24, "reel": -36, "wheels": -30, "roll": -31}


def render_ride(name: str) -> np.ndarray:
    bpm, beats, write = RIDES[name]
    s = Score(bpm, beats, 900 + list(RIDES).index(name), loose=0.004)
    return s.mix(write(s))


def whoop(rng: np.random.Generator, people: int = 7) -> np.ndarray:
    """A handful of people seeing the same drop: up fast, held, falling off one by one."""
    out = np.zeros((d.frames(3.0), 2))
    for _ in range(people):
        n = rng.uniform(0.9, 1.7)
        high = rng.uniform(330, 760)
        pitch = d.curve(n, [(0, high * 0.62), (0.16, high), (n * 0.6, high * 0.96), (n, high * 0.6)], True) * (1 + 0.012 * np.sin(d.TAU * rng.uniform(5, 7) * d.clock(n)))
        first, second = rng.uniform(560, 760), rng.uniform(1100, 1500)
        throat = lambda t, hz, a=first, b=second: 1 / (1 + ((hz - a) / 110) ** 2) + 0.7 / (1 + ((hz - b) / 160) ** 2) + 0.25 / (1 + ((hz - 2900) / 300) ** 2)
        voice = d.shape_spectrum(i.wave("saw", pitch) + 0.12 * rng.standard_normal(d.frames(n)), throat, 512) * d.adsr(n, 0.05, 2, 0.8, 0.4)
        left = rng.uniform(0.25, 0.75)
        d.place(out, np.stack([voice * np.sqrt(1 - left), voice * np.sqrt(left)], 1), rng.uniform(0, 0.45), rng.uniform(0.5, 1))
    room = d.impulse(1.6, 0.4, rng, 200, 4200, 0.02, True)
    return d.fade(d.reverb(d.bandpass(out, 260, 4200), room, 0.7), 0.002, 0.4)
