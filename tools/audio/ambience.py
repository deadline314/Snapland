"""What each district sounds like when nobody plays anything.

Beds are 24 s rings of shaped noise and slow machines. Spots are single distant
events the game drops in at random, so the bed never has to carry a landmark
that would give its loop away.
"""
from __future__ import annotations

from typing import Callable

import numpy as np
from scipy import fft

import dsp as d
import instruments as i
from motif import MAJOR
from score import Score, _curve

BEDS: dict[str, Callable[[Score], None]] = {}
SPOTS: dict[str, Callable[[np.random.Generator], np.ndarray]] = {}
SECONDS = 24


def bed(name: str) -> Callable:
    return lambda write: BEDS.setdefault(name, write)


def spot(name: str) -> Callable:
    return lambda write: SPOTS.setdefault(name, write)


def hiss(s: Score, bus: str, *moves: tuple, gain: float = 0.0, spread: float = 0.6) -> None:
    """Noise that is already periodic: random phases on the loop's own harmonics."""
    hz = np.maximum(fft.rfftfreq(s.n, 1 / d.SR), 0.1)
    shape = _curve(hz, moves) / np.sqrt(np.maximum(hz, 20) / 200)
    middle, side = (fft.irfft(shape * np.exp(1j * s.rng.uniform(0, d.TAU, len(hz))), s.n) for _ in range(2))
    x = np.stack([middle + spread * side, middle - spread * side], 1)
    s.buses[bus] = s.bus(bus) + x / np.sqrt(np.mean(x ** 2)) * 0.1 * d.db(gain)


def breathe(s: Score, bus: str, depth_db: float, cycles: tuple[int, ...]) -> None:
    """Slow swell made of whole cycles per loop."""
    t = np.arange(s.n) / s.n
    lfo = sum(np.sin(d.TAU * (c * t + s.rng.random())) for c in cycles) / len(cycles)
    s.buses[bus] = s.bus(bus) * (10 ** (depth_db * lfo / 20))[:, None]


def tone(s: Score, bus: str, hz: float, gain: float = 0.0, partials: tuple = ((1, 1.0),)) -> None:
    """Steady hum locked to a whole number of cycles."""
    t = np.arange(s.n) / s.n
    base = round(hz * s.n / d.SR)
    x = sum(a * np.sin(d.TAU * (base * k) * t + s.rng.uniform(0, 6)) for k, a in partials) * 0.1 * d.db(gain)
    s.buses[bus] = s.bus(bus) + np.stack([x, np.roll(x, 40)], 1)


def scatter(s: Score, bus: str, make: Callable[[], np.ndarray], count: int, low: float = -14, high: float = 0) -> None:
    for _ in range(count):
        s.add(bus, make(), s.rng.uniform(0, SECONDS), s.rng.uniform(low, high), s.rng.uniform(-0.9, 0.9), tight=True)


def creak(rng: np.random.Generator, low: float, seconds: float) -> np.ndarray:
    """Stick and slip: a slowing pulse train ringing a dull body."""
    out = np.zeros(d.frames(seconds))
    at, gap = 0.02, rng.uniform(0.009, 0.016)
    while at < seconds - 0.05:
        d.place(out, d.modal(0.05, [(low, 0.012, 1), (low * 2.3, 0.008, 0.6), (low * 4.1, 0.004, 0.3)], rng, 0.02), at, np.sin(np.pi * at / seconds))
        at += gap * (1 + 0.6 * np.sin(5 * at / seconds)) * rng.uniform(0.9, 1.1)
    return out


@bed("welcome")
def _(s: Score) -> None:
    hiss(s, "air", ("high", 180), ("low", 1600))
    breathe(s, "air", 3, (1, 3))
    hiss(s, "fountain", ("high", 1400), ("low", 7000), gain=-9)
    tone(s, "plant", 120, -14, ((1, 1), (2, 0.5), (3, 0.2)))


@bed("harbor")
def _(s: Score) -> None:
    hiss(s, "swell", ("high", 60), ("low", 900))
    breathe(s, "swell", 9, (4,))
    hiss(s, "foam", ("high", 1500), ("low", 8000), gain=-9)
    breathe(s, "foam", 11, (4,))
    tone(s, "engine", 47, -2, ((1, 1), (2, 0.6), (3, 0.35), (5, 0.12)))
    breathe(s, "engine", 2, (24,))
    for beat in (3.1, 9.4, 14.8, 21.0):
        s.add("hull", creak(s.rng, s.rng.uniform(260, 420), 1.3), beat, -8, s.rng.uniform(-0.7, 0.7))
    scatter(s, "hull", lambda: d.grains(0.6, 6, s.rng, 1400, 4200), 5, -22, -14)
    s.reverb("hull", 2.4, 0.5)


@bed("candy")
def _(s: Score) -> None:
    tone(s, "line", 60, -4, ((1, 1), (2, 0.8), (4, 0.3), (7, 0.1)))
    hiss(s, "line", ("high", 90), ("low", 700), gain=-3)
    hiss(s, "steam", ("high", 2600), gain=-12)
    breathe(s, "steam", 10, (3, 5))

    def bubble() -> np.ndarray:
        low = s.rng.uniform(120, 480)
        n = s.rng.uniform(0.05, 0.13)
        return d.osc(d.curve(n, [(0, low), (n, low * 2.2)], True), n) * d.decay(n, n * 0.3, 0.006)

    scatter(s, "vat", bubble, 150, -24, -8)
    for k in range(24):
        s.add("belt", i.clank(240, 0.3, 0.05, k % 2, 6), k + 0.5 * (k % 2 == 1) * 0.2, -16, 0.5)
    s.reverb("vat", 1.4, 0.4)
    s.reverb("belt", 1.8, 0.6)


@bed("nightmarket")
def _(s: Score) -> None:
    hiss(s, "rain", ("high", 700), ("low", 9000))
    breathe(s, "rain", 1.5, (2, 5))
    hiss(s, "street", ("high", 50), ("low", 260), gain=-1)
    breathe(s, "street", 4, (1, 2))
    tone(s, "neon", 120, -16, ((1, 0.6), (2, 1), (4, 0.7), (6, 0.5), (9, 0.3), (14, 0.15)))
    scatter(s, "drops", lambda: d.modal(0.05, [(s.rng.uniform(1400, 5200), 0.006, 1)], s.rng) * 0.6, 420, -22, -6)
    scatter(s, "gutter", lambda: d.osc(d.curve(0.05, [(0, 500), (0.05, 1100)], True), 0.05) * d.decay(0.05, 0.014, 0.002), 34, -18, -8)
    s.reverb("gutter", 1.2, 0.4)


@bed("circus")
def _(s: Score) -> None:
    hiss(s, "tent", ("high", 70), ("low", 420))
    breathe(s, "tent", 7, (2, 3))
    scatter(s, "canvas", lambda: d.lowpass(s.rng.standard_normal(d.frames(0.3)), 700) * d.decay(0.3, 0.06, 0.03), 26, -16, -4)
    for beat in (4.0, 11.5, 18.2):
        s.add("rope", creak(s.rng, s.rng.uniform(500, 760), 0.9), beat, -10, s.rng.uniform(-0.6, 0.6))
    for hz in (1870, 2214, 2963):
        tone(s, "glass", hz, -30)
    breathe(s, "glass", 9, (3, 7))
    s.reverb("rope", 2.6, 0.7)
    s.reverb("canvas", 1.6, 0.4)


@bed("toy")
def _(s: Score) -> None:
    tone(s, "motor", 73, -2, ((1, 1), (2, 0.7), (3, 0.5), (6, 0.25), (11, 0.12)))
    breathe(s, "motor", 2, (12,))
    hiss(s, "hall", ("high", 100), ("low", 1200), gain=-3)
    for k in range(12):
        s.add("press", i.kick(0.9, 90, 40, 0.2, 2.0, 0.5), k * 2, -2, -0.3, tight=True)
        s.add("press", i.clank(150, 0.6, 0.25, k % 3), k * 2 + 0.05, -10, -0.3, tight=True)
        s.add("press", i.brush(0.5, 0.18, 2500, 9000, 0.03), k * 2 + 0.7, -14, 0.5)
    s.reverb("press", 2.6, 0.7, 60, 3200, dry=0.3)
    scatter(s, "weld", lambda: d.highpass(s.rng.standard_normal(d.frames(0.25)), 3000) * (s.rng.random(d.frames(0.25)) > 0.9) * d.adsr(0.25, 0.01, 1, 1, 0.1), 5, -20, -10)


@bed("garden")
def _(s: Score) -> None:
    hiss(s, "leaves", ("high", 900), ("low", 5200), gain=-6)
    breathe(s, "leaves", 5, (2, 5))
    hiss(s, "damp", ("high", 80), ("low", 500), gain=-4)
    for k, hz in enumerate((4180, 4730, 5310)):
        tone(s, f"cricket{k}", hz, -20)
        t = np.arange(s.n) / s.n
        chirp = np.clip(np.sin(d.TAU * (31 + 5 * k) * SECONDS * t), 0, 1) * (np.sin(d.TAU * (17 + 6 * k) * t + k) > 0.35)
        s.buses[f"cricket{k}"] *= d.lowpass(chirp, 90)[:, None] * np.array([0.4 + 0.3 * k, 1.0 - 0.3 * k])
    scatter(s, "drip", lambda: d.osc(d.curve(0.07, [(0, 900), (0.07, 1900)], True), 0.07) * d.decay(0.07, 0.016, 0.002), 15, -16, -4)
    s.reverb("drip", 3.2, 0.7)
    tone(s, "glow", 138.6, -12, ((1, 1), (2, 0.4)))
    breathe(s, "glow", 6, (3,))


@bed("hotel")
def _(s: Score) -> None:
    tone(s, "tubes", 120, 0, ((0.5, 0.3), (1, 0.8), (2, 0.7), (3, 0.5), (5, 0.4), (8, 0.3), (12, 0.22), (20, 0.12), (31, 0.06)))
    hiss(s, "vent", ("high", 120), ("low", 800), gain=-3)
    breathe(s, "vent", 1.5, (2,))
    # A television through a wall: speech rhythm without a single consonant.
    speech = d.shape_spectrum(s.rng.standard_normal(s.n), lambda t, hz: np.exp(-0.5 * (np.log2(np.maximum(hz, 1) / (320 + 130 * np.sin(t * 9.1) * np.sin(t * 2.3))) / 0.3) ** 2), 1024)
    gate = np.clip(np.sin(d.TAU * 74 * np.arange(s.n) / s.n) * np.sin(d.TAU * 5 * np.arange(s.n) / s.n + 1), 0, 1)
    s.buses["wall"] = (speech * gate)[:, None] * np.array([1.0, 0.4]) * 0.16
    s.eq("wall", ("low", 520))


@bed("sky")
def _(s: Score) -> None:
    hiss(s, "wind", ("high", 110), ("low", 1500))
    breathe(s, "wind", 7, (2, 3, 5))
    howl = d.shape_spectrum(np.tile(s.rng.standard_normal(s.n), 3), lambda t, hz: np.exp(-0.5 * (np.log2(np.maximum(hz, 1) / (430 + 170 * np.sin(d.TAU * 2 * t / (s.n / d.SR)) + 60 * np.sin(d.TAU * 5 * t / (s.n / d.SR)))) / 0.07) ** 2), 2048)
    howl = howl[s.n:2 * s.n]  # the middle turn already knows what came before it
    s.buses["howl"] = np.stack([howl, np.roll(howl, 900)], 1) * 0.9
    breathe(s, "howl", 9, (3, 4))
    for beat in (6.0, 15.5):
        s.add("cable", i.pluck(28.3, 2.5, 0.6, 0.3), beat, -14, 0.5)
        s.add("cable", creak(s.rng, 330, 1.6), beat + 1.2, -14, -0.4)
    s.reverb("cable", 3.5, 0.8)


@bed("cinema")
def _(s: Score) -> None:
    hiss(s, "room", ("high", 60), ("low", 380))
    tone(s, "lamp", 60, -6, ((1, 1), (2, 1), (4, 0.4), (6, 0.2)))
    for k in range(24 * 8):
        s.add("camera", i.wood(0.4 if k % 2 == 0 else 0.25, 2900 if k % 2 == 0 else 2500, 0.005), k / 8, -18, -0.5, tight=True)
    hiss(s, "camera", ("high", 700), ("low", 3000), gain=-20)
    s.reverb("camera", 0.7, 0.4)


@bed("theatre")
def _(s: Score) -> None:
    hiss(s, "deep", ("high", 32), ("low", 130), gain=4)
    breathe(s, "deep", 5, (1, 2))
    tone(s, "safelight", 60, -5, ((1, 1), (2, 0.5), (3, 0.2)))
    scatter(s, "water", lambda: d.osc(d.curve(0.09, [(0, 620), (0.09, 1250)], True), 0.09) * d.decay(0.09, 0.02, 0.002), 8, -18, -8)
    s.reverb("water", 5.0, 1.0, 200, 4000, 0.05)
    for beat in (5.0, 17.3):
        for k in range(18):
            s.add("reel", i.wood(0.4, 1400, 0.006), beat + k * 0.07, -16 - 0.3 * k, 0.6)
    s.reverb("reel", 2.0, 0.5)


def chat(rng: np.random.Generator) -> np.ndarray:
    """Somebody talking a few steps away: the tune of a sentence, no words in any language."""
    syllables = int(rng.integers(4, 11))
    base = rng.uniform(125, 215) if rng.random() < 0.5 else rng.uniform(205, 330)
    size = 0.9 + base / 900
    rise = rng.choice([-0.22, -0.16, 0.2])
    out = np.zeros(d.frames(syllables * 0.27 + 0.4))
    at = 0.02
    for k in range(syllables):
        n = rng.uniform(0.09, 0.17) * (1.6 if k == syllables - 1 else 1)
        f0 = base * (1 + rise * k / syllables) * rng.uniform(0.9, 1.12)
        a, b = rng.uniform(330, 760) * size, rng.uniform(950, 2100) * size
        mouth = lambda t, hz, a=a, b=b: 1 / (1 + ((hz - a) / 95) ** 2) + 0.55 / (1 + ((hz - b) / 140) ** 2) + 0.18 / (1 + ((hz - 2800 * size) / 260) ** 2)
        voice = d.shape_spectrum(i.wave("saw", d.curve(n, [(0, f0), (n, f0 * rng.uniform(0.86, 1.1))])) + 0.05 * rng.standard_normal(d.frames(n)), mouth, 512) * d.adsr(n, 0.025, 1, 0.85, 0.05)
        d.place(out, voice, at, rng.uniform(0.6, 1))
        at += n + rng.uniform(0.0, 0.05) + (0.16 if rng.random() < 0.12 else 0)
    return out


def laugh(rng: np.random.Generator) -> np.ndarray:
    """Four or five quick breaths falling in pitch."""
    base, out, at = rng.uniform(210, 420), np.zeros(d.frames(1.6)), 0.02
    for k in range(int(rng.integers(3, 6))):
        n = rng.uniform(0.09, 0.13)
        f0 = base * (1.1 - 0.08 * k)
        voice = d.shape_spectrum(i.wave("saw", d.curve(n, [(0, f0 * 1.1), (n, f0 * 0.85)])) + 0.25 * rng.standard_normal(d.frames(n)), lambda t, hz: 1 / (1 + ((hz - 820) / 130) ** 2) + 0.6 / (1 + ((hz - 1350) / 170) ** 2), 512)
        d.place(out, voice * d.adsr(n, 0.015, 1, 0.8, 0.04), at, 1 - 0.13 * k)
        at += n + rng.uniform(0.05, 0.08)
    return out


@bed("crowd")
def _(s: Score) -> None:
    """People out for the evening: a wash of talk, a few voices nearer, a laugh, shoes on stone."""
    scatter(s, "babble", lambda: far(chat(s.rng), s.rng, 0.35, 1900, 0.9), 74, -9, 0)
    scatter(s, "voices", lambda: far(chat(s.rng), s.rng, 0.22, 3400, 0.45), 17, -8, 0)
    scatter(s, "laughs", lambda: far(laugh(s.rng), s.rng, 0.3, 3200, 0.5), 7, -8, 0)
    scatter(s, "steps", lambda: d.modal(0.09, [(150, 0.018, 1), (410, 0.01, 0.5), (1300, 0.005, 0.25)], s.rng, 0.12), 90, -14, 0)


BED_LEVELS = {"foam": -34, "fountain": -36, "plant": -40, "hull": -33, "steam": -38, "belt": -35, "vat": -32, "neon": -40, "drops": -34, "gutter": -36, "street": -32,
    "canvas": -33, "rope": -38, "glass": -44, "press": -27, "weld": -35, "cricket0": -42, "cricket1": -44, "cricket2": -46, "drip": -36, "glow": -38, "wall": -37,
    "howl": -34, "cable": -37, "camera": -34, "water": -37, "reel": -38, "safelight": -35, "lamp": -36, "tubes": -31, "vent": -32,
    "babble": -30, "voices": -33, "laughs": -36, "steps": -43}


def render_bed(name: str) -> np.ndarray:
    s = Score(60, SECONDS, 700 + list(BEDS).index(name), loose=0)
    BEDS[name](s)
    return s.mix({bus: BED_LEVELS.get(bus, -30) for bus in s.buses})


# --- spots ---------------------------------------------------------------------

def far(x: np.ndarray, rng: np.random.Generator, tau: float = 0.7, high: float = 2600, wet: float = 1.0) -> np.ndarray:
    """Mostly room, little source: that is what distance is."""
    y = d.reverb(d.lowpass(x, high) * 0.4, d.impulse(tau * 4, tau, rng, 120, high, 0.03, True), wet)
    return d.fade(y, 0.002, 0.3)


def garble(rng: np.random.Generator, syllables: int) -> np.ndarray:
    """Announcer through a blown horn: real speech rhythm and formants, no words in any language."""
    out = np.zeros(d.frames(syllables * 0.21 + 0.6))
    at, pitch = 0.05, 148.0
    for k in range(syllables):
        n = rng.uniform(0.11, 0.21) * (1.7 if k == syllables - 1 else 1)
        f0 = pitch * (1.12 - 0.3 * k / syllables) * rng.uniform(0.94, 1.08)
        voice = i.wave("saw", d.curve(n, [(0, f0), (n, f0 * rng.uniform(0.88, 1.05))]))
        a, b = rng.uniform(320, 780), rng.uniform(900, 2300)
        a2, b2 = rng.uniform(320, 780), rng.uniform(900, 2300)
        mouth = lambda t, hz, a=a, b=b, a2=a2, b2=b2, n=n: sum(g / (1 + ((hz - (p + (q - p) * np.clip(t / n, 0, 1))) / w) ** 2) for p, q, w, g in ((a, a2, 90, 1.0), (b, b2, 130, 0.7), (2600, 2700, 200, 0.3)))
        voice = d.shape_spectrum(voice, mouth, 512) * d.adsr(n, 0.02, 1, 0.9, 0.05)
        if rng.random() < 0.6:
            d.place(out, d.bandpass(rng.standard_normal(d.frames(0.05)), 1800, 5000) * d.decay(0.05, 0.015, 0.008) * 0.3, at - 0.03)
        d.place(out, voice, at)
        at += n + (rng.uniform(0.18, 0.3) if rng.random() < 0.18 else rng.uniform(0.0, 0.03))
    return out


def announcement(rng: np.random.Generator, syllables: int, chime: bool) -> np.ndarray:
    x = np.zeros(d.frames(syllables * 0.21 + 3.2))
    begin = 0.0
    if chime:
        for k, step in enumerate(MAJOR[:4]):
            d.place(x, i.bell(74 + step - 0.3, 0.6, 1.0, 0.5, 0.3), k * 0.32, 0.5)
        begin = 1.7
    d.place(x, garble(rng, syllables), begin)
    x = d.drive(d.bandpass(x, 480, 2500, 3) * 3, 3)
    slap = x.copy()
    d.place(slap, x[:-d.frames(0.21)], 0.21, 0.5)
    d.place(slap, x[:-d.frames(0.34)], 0.34, 0.3)
    return far(slap, rng, 0.75, 2600, 1.0)


spot("pa_1")(lambda rng: announcement(rng, 11, True))
spot("pa_2")(lambda rng: announcement(rng, 14, False))
spot("pa_3")(lambda rng: announcement(rng, 7, True))
spot("foghorn")(lambda rng: far(d.lowpass(i.brass(33, 2.4, rng, 0.8, 0.35, 0.8) + 0.7 * i.brass(33.18, 2.4, rng, 0.8, 0.35, 0.8), 700), rng, 1.3, 900))
spot("metal_1")(lambda rng: far(i.clank(96, 1.0, 0.5, 3, 15), rng, 1.0, 2800))
spot("metal_2")(lambda rng: far(d.layer(1.2, (i.clank(210, 0.8, 0.2, 5), 0, 0), (i.clank(230, 0.6, 0.2, 6), 0.34, -4), (d.grains(0.6, 12, rng, 900, 3600), 0.4, -6)), rng, 0.8, 3200))
spot("creak")(lambda rng: far(creak(rng, 240, 1.9), rng, 0.8, 2400))
spot("thunder")(lambda rng: far(d.lowpass(rng.standard_normal(d.frames(3.2)), 160, 3) * 6 * d.curve(3.2, [(0, 0), (0.08, 1), (0.5, 0.45), (0.8, 0.8), (1.5, 0.3), (3.2, 0)]), rng, 1.6, 700))
spot("tube")(lambda rng: d.fade(d.reverb(sum((d.place(np.zeros(d.frames(1.2)), d.bandpass(i.wave("pulse", i.flat(120, 0.12)), 700, 6000) * d.decay(0.12, 0.04, 0.002), at) for at in (0.02, 0.11, 0.42, 0.47, 0.8)), np.zeros(d.frames(1.2))), d.impulse(0.9, 0.2, rng, 300, 5000, stereo=True), 0.4), 0.001, 0.2))


@spot("mascot")
def _(rng: np.random.Generator) -> np.ndarray:
    """The welcome laugh on a motor that is running down."""
    out = np.zeros(d.frames(3.0))
    at, speed = 0.05, 1.0
    for k in range(7):
        n = 0.15 / speed
        hz = d.curve(n, [(0, 330 * speed), (n, 220 * speed)], True)
        voice = d.shape_spectrum(i.wave("saw", hz), lambda t, f, v=speed: 1 / (1 + ((f - 780 * v) / 130) ** 2) + 0.6 / (1 + ((f - 1250 * v) / 170) ** 2), 512)
        d.place(out, voice * d.adsr(n, 0.02, 1, 0.8, 0.06 / speed), at)
        at += 0.23 / speed
        speed *= 0.87
    return far(d.bandpass(out, 350, 3000), rng, 0.6, 3000)


@spot("bird")
def _(rng: np.random.Generator) -> np.ndarray:
    """A gull, or the recording of one."""
    out = np.zeros(d.frames(2.0))
    for k, at in enumerate((0.0, 0.42, 0.78, 1.08)):
        n = 0.34 - 0.04 * k
        hz = d.curve(n, [(0, 900), (0.06, 1650), (n, 980)], True)
        call = d.bandpass(d.fm(hz, 0.5, 1.6, n), 700, 5200) * d.adsr(n, 0.03, 1, 0.8, 0.1)
        d.place(out, call, at, 1 - 0.18 * k)
    return far(out, rng, 0.8, 4200)


@spot("gust")
def _(rng: np.random.Generator) -> np.ndarray:
    n = 5.0
    x = d.moving_band(rng.standard_normal(d.frames(n)), [(0, 260), (2.2, 720), (n, 240)], 0.35, 1024) * np.sin(np.pi * d.clock(n) / n) ** 2
    return d.fade(np.stack([x, np.roll(x, 700)], 1), 0.05, 0.4)


@spot("servo")
def _(rng: np.random.Generator) -> np.ndarray:
    """A sweeper turning a corner two streets away."""
    n = 2.2
    speed = d.curve(n, [(0, 150), (0.4, 330), (1.4, 330), (1.8, 210), (n, 140)], True)
    x = d.fm(speed, 0.5, 1.3, n) + 0.4 * d.osc(speed * 3, n)
    return far(d.bandpass(x, 180, 2600) * d.adsr(n, 0.2, 2, 0.8, 0.5), rng, 0.7, 2200)
