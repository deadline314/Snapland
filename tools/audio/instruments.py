"""Playable instruments for the soundtrack. Every call returns one note.

Notes are MIDI numbers and may be fractional. Lengths are seconds. Mono arrays
are panned by the score; stereo arrays keep their own width.
"""
from __future__ import annotations

from functools import lru_cache

import numpy as np
from scipy import signal

import dsp as d

SR = d.SR
TABLE = 4096


@lru_cache(maxsize=512)
def _table(shape: str, top: int) -> np.ndarray:
    phase = d.TAU * np.arange(TABLE) / TABLE
    out = np.zeros(TABLE)
    for k in range(1, top + 1):
        # Sigma factors round the last harmonics off so the edge does not ring.
        sigma = np.sinc(k / (top + 1))
        if shape == "saw":
            out += sigma * np.sin(k * phase) / k * 0.62
        elif shape == "square" and k % 2:
            out += sigma * np.sin(k * phase) / k
        elif shape == "pulse":
            out += sigma * np.sin(np.pi * k * 0.22) * np.cos(k * phase) / k * 0.9
        elif shape == "triangle" and k % 2:
            out += (-1) ** (k // 2) * np.sin(k * phase) / k ** 2 * 0.9
    return np.append(out, out[0])


def wave(shape: str, pitch: np.ndarray, phase: float = 0.0) -> np.ndarray:
    """Band-limited table read. `pitch` in Hz per sample."""
    if shape == "sine":
        return np.sin(d.TAU * np.cumsum(pitch) / SR + phase * d.TAU)
    table = _table(shape, int(np.clip(SR * 0.45 / float(pitch.max()), 1, 400)))
    at = np.mod(np.cumsum(pitch) / SR + phase, 1.0) * TABLE
    low = at.astype(np.int64) % TABLE
    part = at - np.floor(at)
    return table[low] * (1 - part) + table[low + 1] * part


def low4(cutoff: tuple[tuple[float, float], ...], bump: float = 0.0):
    """Four-pole-like slope with an optional resonant hump, for shape_spectrum."""
    ts, fs = zip(*cutoff)
    logs = np.log(fs)

    def gain(t: np.ndarray, hz: np.ndarray) -> np.ndarray:
        ratio = np.maximum(hz, 1.0) / np.exp(np.interp(t, ts, logs))
        return (1 + bump * np.exp(-0.5 * (np.log2(ratio) / 0.16) ** 2)) / np.sqrt(1 + ratio ** 8)

    return gain


def flat(hz: float, seconds: float) -> np.ndarray:
    return np.full(d.frames(seconds), hz)


def drift(seconds: float, cents: float, rng: np.random.Generator) -> np.ndarray:
    """Slow random pitch walk, as a multiplier: two oscillators never stay perfectly in tune."""
    n = d.frames(seconds)
    knots = rng.standard_normal(int(seconds * 1.7) + 4)
    walk = np.interp(np.linspace(0, len(knots) - 1.001, n), np.arange(len(knots)), knots)
    return 2.0 ** (walk * cents / 1200)


# --- sustained -----------------------------------------------------------------

def pad(note: float, seconds: float, rng: np.random.Generator, bright: float = 1800, dark: float = 320, attack: float = 0.9, release: float = 1.6, shape: str = "saw", spread: float = 9, bump: float = 0.15) -> np.ndarray:
    """Three detuned voices a side; the filter opens after the note has arrived and closes before it leaves."""
    total = seconds + release
    sides = []
    for side in (-1, 1):
        voice = np.zeros(d.frames(total))
        for cents in (-spread, 1.5 * side, spread * 0.8):
            hz = d.midi(note + (cents + 1.7 * side) / 100)
            voice += wave(shape, flat(hz, total) * drift(total, 2.5, rng), rng.random())
        sides.append(voice)
    raw = np.stack(sides, 1) / 3
    peak = attack + (seconds - attack) * 0.45
    sweep = low4(((0, dark), (max(peak, attack * 1.01), bright), (total, dark)), bump)
    filtered = np.stack([d.shape_spectrum(raw[:, i], sweep, 1024) for i in (0, 1)], 1)
    return filtered * d.adsr(total, attack, 6.0, 0.85, release)[:, None]


def strings(note: float, seconds: float, rng: np.random.Generator, vel: float = 0.7, attack: float = 0.35, release: float = 0.9) -> np.ndarray:
    """Section: five players a side with late, uneven vibrato and a wooden body."""
    total = seconds + release
    t = d.clock(total)
    sides = []
    for _ in range(2):
        section = np.zeros(len(t))
        for _ in range(5):
            onset = rng.uniform(0.2, 0.6)
            vibrato = np.clip((t - onset) / 0.5, 0, 1) * np.sin(d.TAU * rng.uniform(4.8, 5.8) * t + rng.uniform(0, 6)) * rng.uniform(6, 13)
            hz = d.midi(note) * 2 ** ((vibrato + rng.uniform(-7, 7)) / 1200)
            section += wave("saw", hz * drift(total, 3, rng), rng.random())
        sides.append(section / 5)
    x = np.stack(sides, 1)
    x = d.lowpass(x, 1500 + 3800 * vel, 2)
    x = d.peak_eq(d.peak_eq(d.highpass(x, 130), 480, 3, 1.2), 2600, 2.5, 1.0)
    return x * d.adsr(total, attack, 3.0, 0.8, release)[:, None] * vel


def brass(note: float, seconds: float, rng: np.random.Generator, vel: float = 0.8, attack: float = 0.05, release: float = 0.22) -> np.ndarray:
    """Loudness and brightness rise together, which is what makes it read as breath through metal."""
    total = seconds + release
    env = d.adsr(total, attack, 0.5, 0.72, release)
    out = np.zeros(len(env))
    for cents in (-5, 2, 8):
        scoop = d.curve(total, [(0, -45 * rng.uniform(0.4, 1)), (0.07, 0), (total, 0)])
        hz = d.midi(note) * 2 ** ((scoop + cents + 4 * np.sin(d.TAU * 5.1 * d.clock(total)) * np.clip(d.clock(total) - 0.35, 0, 1)) / 1200)
        out += wave("saw", hz * drift(total, 2, rng), rng.random())
    base = d.midi(note)
    points = tuple((float(a), float(base * 1.4 + (700 + 4600 * vel) * env[min(int(a * SR), len(env) - 1)] ** 1.5)) for a in np.linspace(0, total, 14))
    return d.peak_eq(d.shape_spectrum(out / 3, low4(points, 0.2), 512), 1200, 3, 0.9) * env * vel


VOWELS = {"ah": ((730, 0), (1090, -5), (2440, -18), (3300, -24)), "oo": ((310, 0), (870, -14), (2240, -32), (3000, -38)), "eh": ((530, 0), (1840, -10), (2480, -14), (3400, -24)), "mm": ((250, 0), (1000, -26), (2100, -36), (3000, -44))}


def choir(note: float, seconds: float, rng: np.random.Generator, vowel: str = "ah", to: str | None = None, attack: float = 0.9, release: float = 1.5, breath: float = 0.05) -> np.ndarray:
    """Four singers a side through moving formants. Low notes stay chesty, nobody attacks together."""
    total = seconds + release
    t = d.clock(total)
    begin, end = VOWELS[vowel], VOWELS[to or vowel]

    def throat(at: np.ndarray, hz: np.ndarray) -> np.ndarray:
        mix = np.clip(at / max(seconds, 0.1), 0, 1)
        out = 0.015
        for (fa, ga), (fb, gb) in zip(begin, end):
            centre, level = fa + (fb - fa) * mix, 10 ** ((ga + (gb - ga) * mix) / 20)
            width = 60 + centre * 0.07
            out = out + level / (1 + ((hz - centre) / width) ** 2)
        return out

    sides = []
    for _ in range(2):
        group = np.zeros(len(t))
        for _ in range(4):
            late = rng.uniform(0, attack * 0.4)
            vib = rng.uniform(9, 20) * np.sin(d.TAU * rng.uniform(4.6, 5.7) * t + rng.uniform(0, 6)) * np.clip((t - 0.5) / 1.0, 0, 1)
            hz = d.midi(note) * 2 ** ((vib + rng.uniform(-9, 9)) / 1200) * drift(total, 5, rng)
            group += wave("saw", hz, rng.random()) * np.clip((t - late) / attack, 0, 1)
        air = d.bandpass(rng.standard_normal(len(t)), 700, 6000) * breath
        sides.append(d.shape_spectrum(group / 4 + air, throat, 1024))
    return np.stack(sides, 1) * d.adsr(total, attack, 5.0, 0.9, release)[:, None] * 1.5


def reed(note: float, seconds: float, rng: np.random.Generator, vel: float = 0.7, beat: float = 13, attack: float = 0.03, release: float = 0.09) -> np.ndarray:
    """Accordion: two reeds tuned apart on purpose."""
    total = seconds + release
    x = wave("pulse", flat(d.midi(note - beat / 200), total) * drift(total, 2, rng), rng.random()) + wave("pulse", flat(d.midi(note + beat / 200), total) * drift(total, 2, rng), rng.random())
    x = d.peak_eq(d.lowpass(d.highpass(x, 170), 3400), 1100, 4, 0.8)
    return x * 0.5 * d.adsr(total, attack, 1.5, 0.75, release) * vel


def pipe(note: float, seconds: float, rng: np.random.Generator, vel: float = 0.7, sour: float = 0.0, release: float = 0.05) -> np.ndarray:
    """Steam calliope: chiff, a wavering column of air, nearly no decay."""
    total = seconds + release
    t = d.clock(total)
    hz = d.midi(note + sour / 100) * (1 + 0.004 * np.sin(d.TAU * rng.uniform(5, 6.5) * t) - 0.03 * np.exp(-t / 0.018)) * drift(total, 5, rng)
    x = wave("sine", hz) + 0.42 * wave("sine", hz * 2) + 0.2 * wave("sine", hz * 3) + 0.08 * wave("sine", hz * 5)
    chiff = d.bandpass(rng.standard_normal(len(t)), d.midi(note) * 1.6, d.midi(note) * 5 + 900) * (0.06 + 0.5 * np.exp(-t / 0.022))
    return (x * 0.55 + chiff * 0.5) * d.adsr(total, 0.012, 1.0, 0.9, release) * vel


# --- struck and plucked --------------------------------------------------------

@lru_cache(maxsize=1024)
def piano(note: float, seconds: float, vel: float = 0.6, felt: float = 0.0) -> np.ndarray:
    """Additive strings with stretch tuning, two-stage decay and hammer knock. `felt` softens the hammer."""
    total = min(seconds + 0.5, 9.0)
    t = d.clock(total)
    f0 = d.midi(note)
    stiff = 0.00028 * 2 ** ((note - 60) / 14)
    rng = np.random.default_rng(int(note * 100))
    long = 7.5 * 2 ** (-(note - 48) / 17)
    out = np.zeros(len(t))
    for k in range(1, 40):
        f = k * f0 * np.sqrt(1 + stiff * k * k)
        if f > 12000:
            break
        hammer = np.exp(-f / (900 + 5200 * vel * (1 - 0.75 * felt)))
        amp = abs(np.sin(np.pi * k * 0.121)) / k ** 0.75 * hammer
        tau = long / (1 + 0.32 * (k - 1))
        for cents in (-0.55, 0.62):
            shape = 0.72 * np.exp(-t / (tau * 0.28)) + 0.28 * np.exp(-t / tau)
            out += amp * 0.5 * np.sin(d.TAU * f * 2 ** (cents * rng.uniform(0.5, 1.4) / 1200) * t + rng.uniform(0, 0.6)) * shape
    knock = d.lowpass(rng.standard_normal(len(t)), 420 + 900 * vel) * np.exp(-t / 0.016) * (0.25 + 0.35 * felt)
    damp = np.exp(-np.maximum(t - seconds, 0) / 0.09)
    return d.fade((out + knock) * np.minimum(1, t / (0.0012 + 0.004 * felt)) * damp * (0.25 + 0.75 * vel), 0.0005, 0.06)


@lru_cache(maxsize=1024)
def electric(note: float, seconds: float, vel: float = 0.6) -> np.ndarray:
    """Tine piano: soft FM body, a bell on the attack that a harder touch brings out."""
    total = seconds + 0.25
    t = d.clock(total)
    f = d.midi(note)
    body = np.sin(d.TAU * f * t + (0.35 + 1.5 * vel) * np.exp(-t / 0.55) * np.sin(d.TAU * f * t))
    tine = np.sin(d.TAU * f * t + (0.25 + 1.1 * vel) * np.exp(-t / 0.09) * np.sin(d.TAU * f * 14.02 * t))
    fall = np.exp(-t / (3.4 * 2 ** (-(note - 55) / 22)))
    return d.fade((0.72 * body + 0.28 * tine) * fall * np.exp(-np.maximum(t - seconds, 0) / 0.07) * np.minimum(1, t / 0.002) * (0.35 + 0.65 * vel), 0.0005, 0.03)


@lru_cache(maxsize=1024)
def bell(note: float, vel: float = 0.6, ratio: float = 3.5, tau: float = 1.6, index: float = 2.2) -> np.ndarray:
    total = min(tau * 4.2, 8.0)
    t = d.clock(total)
    f = d.midi(note)
    strike = np.sin(d.TAU * f * t + index * vel * np.exp(-t / (tau * 0.35)) * np.sin(d.TAU * f * ratio * t))
    hum = 0.35 * np.sin(d.TAU * f * 0.5 * t) * np.exp(-t / (tau * 1.2))
    return d.fade((strike * np.exp(-t / tau) + hum) * np.minimum(1, t / 0.0015) * vel, 0.0004, 0.1)


@lru_cache(maxsize=1024)
def music_box(note: float, vel: float = 0.6, rust: float = 0.0) -> np.ndarray:
    """Steel comb. `rust` detunes each tooth by its own fixed amount and shortens it."""
    rng = np.random.default_rng(int(note * 31) + 5)
    f = d.midi(note + rust * rng.uniform(-0.4, 0.35))
    tau = (1.25 - 0.5 * rust * rng.random()) * 2 ** (-(note - 76) / 30)
    x = d.modal(min(tau * 4, 4), [(f, tau, 1), (f * 1.003, tau * 0.8, 0.3), (f * 6.27, tau * 0.16, 0.32), (f * 17.5, 0.018, 0.12), (f * 2.01, tau * 0.3, 0.07 + 0.2 * rust)], rng)
    tick = d.highpass(rng.standard_normal(d.frames(0.02)), 2600) * d.decay(0.02, 0.0025, 0.0002)
    d.place(x, tick, 0, 0.35)
    return d.fade(x * vel, 0.0004, 0.08)


@lru_cache(maxsize=1024)
def vibes(note: float, vel: float = 0.6, seconds: float = 2.5) -> np.ndarray:
    f = d.midi(note)
    rng = np.random.default_rng(int(note))
    x = d.modal(seconds, [(f, 1.5, 1), (f * 3.98, 0.4, 0.28 * vel + 0.05), (f * 9.6, 0.08, 0.14 * vel)], rng)
    return d.fade(x * vel * (1 + 0.16 * np.sin(d.TAU * 5.2 * d.clock(seconds))), 0.0005, 0.2)


@lru_cache(maxsize=1024)
def pluck(note: float, seconds: float, vel: float = 0.6, tone: float = 0.5, ring: float = 0.995) -> np.ndarray:
    """Karplus-Strong string. The loop runs at a whole number of samples and is resampled to pitch."""
    rng = np.random.default_rng(int(note * 10) + 77)
    f = d.midi(note)
    period = SR / f
    whole = max(4, int(np.floor(period - 0.5)))
    stretch = period / (whole + 0.5)
    total = d.frames(seconds + 0.3)
    n = int(total / stretch) + 8
    burst = np.zeros(n)
    burst[:whole] = d.lowpass(rng.uniform(-1, 1, whole + 64), f * 1.2 + 4200 * vel * tone, 1)[64:]
    burst[:whole] -= burst[:whole].mean()
    hole = max(1, int(whole * 0.17))
    burst[hole:whole + hole] -= 0.8 * burst[:whole].copy()
    gain = ring ** (1.0 if note > 45 else 0.5)
    back = np.zeros(whole + 2)
    back[0], back[whole], back[whole + 1] = 1.0, -0.5 * gain, -0.5 * gain
    x = signal.lfilter([1.0], back, burst)
    x = np.interp(np.arange(total) / stretch, np.arange(n), x)
    x /= max(np.max(np.abs(x)), 1e-6)
    t = np.arange(total) / SR
    return d.fade(x * np.exp(-np.maximum(t - seconds, 0) / 0.05) * vel, 0.0004, 0.04)


# --- synth lines ---------------------------------------------------------------

@lru_cache(maxsize=1024)
def bass(note: float, seconds: float, vel: float = 0.7, bright: float = 900, fall: float = 0.16, bump: float = 0.5, shape: str = "saw", sub: float = 0.5, grit: float = 1.8) -> np.ndarray:
    total = seconds + 0.05
    pitch = flat(d.midi(note), total)
    rng = np.random.default_rng(int(note * 7) + int(vel * 10))
    x = wave(shape, pitch, 0.02) * 0.6 + wave(shape, pitch * 1.004, 0.3) * 0.4
    base = d.midi(note) * 1.5
    x = d.shape_spectrum(x, low4(((0, base + bright * vel * 1.6), (fall, base + bright * vel * 0.45), (total, base + bright * 0.12)), bump), 512)
    x = d.drive(x + sub * wave("sine", pitch), grit) * d.adsr(total, 0.003, 0.35, 0.65, 0.05)
    return d.fade(x * (0.4 + 0.6 * vel) + 0 * rng.random(), 0.001, 0.01)


def reese(note: float, seconds: float, rng: np.random.Generator, bright: tuple[tuple[float, float], ...] = ((0, 500),), grit: float = 2.5, attack: float = 0.02) -> np.ndarray:
    total = seconds + 0.08
    x = sum(wave("saw", flat(d.midi(note + c / 100), total), rng.random()) for c in (-19, -4, 9, 22)) / 4
    x = d.drive(d.shape_spectrum(x, low4(bright, 0.5), 1024) * 1.4, grit) * 0.75
    low = wave("sine", flat(d.midi(note), total)) * 0.6
    wide = d.highpass(x, 140)
    lag = d.frames(0.009)
    return np.stack([low + wide, low + np.concatenate([np.zeros(lag), wide[:-lag]])], 1) * d.adsr(total, attack, 2, 0.85, 0.08)[:, None]


def line(notes: list[tuple[float, float, float, float]], seconds: float, rng: np.random.Generator, shape: str = "saw", glide: float = 0.05, vibrato: float = 16, bright: float = 2600, release: float = 0.25, breath: float = 0.0) -> np.ndarray:
    """One voice across a phrase: (start s, length s, note, velocity). It slides, it cannot re-attack a held note."""
    n = d.frames(seconds + release)
    t = np.arange(n) / SR
    pitch, level, age = np.zeros(n), np.zeros(n), np.zeros(n)
    previous = notes[0][2]
    for i, (at, length, note, vel) in enumerate(notes):
        a, b = d.frames(at) if at > 0 else 0, d.frames(notes[i + 1][0]) if i + 1 < len(notes) else n
        local = t[a:b] - at
        pitch[a:b] = note + (previous - note) * np.exp(-local / max(glide, 1e-4))
        level[a:b] = np.where(local < length, vel, vel * np.exp(-(local - length) / (release * 0.3)))
        age[a:b] = local
        previous = note
    pitch[:d.frames(notes[0][0]) if notes[0][0] > 0 else 0] = notes[0][2]
    level = signal.filtfilt(*signal.butter(1, 28, fs=SR), level).clip(0)
    wobble = vibrato / 100 * np.sin(d.TAU * 5.3 * t) * np.clip((age - 0.28) / 0.4, 0, 1)
    hz = d.midi(0) * 2 ** ((pitch + wobble) / 12) * drift(len(t) / SR, 3, rng)[:n]
    if shape == "whistle":
        x = wave("sine", hz) + 0.12 * wave("sine", hz * 2) + 0.04 * wave("sine", hz * 3)
    else:
        x = (wave(shape, hz) + wave(shape, hz * 1.006, 0.4)) * 0.5
        loud = tuple((float(a), float(300 + bright * level[min(int(a * SR), n - 1)])) for a in np.linspace(0, n / SR, max(8, int(n / SR * 12))))
        x = d.shape_spectrum(x, low4(loud, 0.35), 512)
    if breath:
        x = x + breath * d.shape_spectrum(rng.standard_normal(n), lambda at, f: np.exp(-0.5 * (np.log2(np.maximum(f, 1) / np.interp(at, t[::441], hz[::441])) / 0.22) ** 2), 1024) * 3
    return d.fade(x * level, 0.002, 0.03)


# --- kit -----------------------------------------------------------------------

@lru_cache(maxsize=256)
def kick(vel: float = 0.9, top: float = 170, low: float = 46, tau: float = 0.16, grit: float = 2.2, knock: float = 0.5) -> np.ndarray:
    rng = np.random.default_rng(3)
    t = d.clock(tau * 4)
    x = np.sin(d.TAU * np.cumsum(low + (top - low) * np.exp(-t / 0.021)) / SR) * np.exp(-t / tau)
    click = d.bandpass(rng.standard_normal(len(t)), 900, 5200) * np.exp(-t / 0.004) * knock
    return d.fade((d.drive(x, grit) + click) * vel, 0.0005, 0.02)


@lru_cache(maxsize=256)
def snare(vel: float = 0.8, tone: float = 186, tau: float = 0.12, seed: int = 0, gate: float = 0.0) -> np.ndarray:
    """`gate` seconds of held room that then stops dead."""
    rng = np.random.default_rng(100 + seed)
    total = max(tau * 4, gate + 0.05)
    t = d.clock(total)
    skin = d.modal(total, [(tone, 0.06, 1), (tone * 1.58, 0.045, 0.6), (tone * 2.4, 0.03, 0.35)], rng, 0.01)
    wires = d.bandpass(rng.standard_normal(len(t)), 1300, 9500) * np.exp(-t / tau) * 0.55
    crack = d.bandpass(rng.standard_normal(len(t)), 700, 3600) * np.exp(-t / 0.012) * 0.8
    x = 0.8 * skin + wires + crack
    if gate:
        x = x + d.bandpass(rng.standard_normal(len(t)), 350, 5200) * 0.33 * np.clip((gate - t) / 0.025, 0, 1) * np.minimum(1, t / 0.01)
    return d.fade(d.drive(x * 0.8, 1.6) * vel, 0.0003, 0.02)


@lru_cache(maxsize=256)
def hat(vel: float = 0.5, tau: float = 0.028, seed: int = 0, low: float = 7000) -> np.ndarray:
    rng = np.random.default_rng(200 + seed)
    t = d.clock(tau * 5 + 0.01)
    metal = sum(np.sign(np.sin(d.TAU * f * t + rng.uniform(0, 6))) for f in (3170, 4210, 5480, 6290, 7930, 8740)) / 6
    return d.fade(d.highpass(metal * 0.6 + rng.standard_normal(len(t)) * 0.35, low, 3) * np.exp(-t / tau) * vel, 0.0003, 0.006)


@lru_cache(maxsize=256)
def tom(note: float, vel: float = 0.8, tau: float = 0.22) -> np.ndarray:
    f = d.midi(note)
    t = d.clock(tau * 4)
    rng = np.random.default_rng(int(note))
    x = np.sin(d.TAU * np.cumsum(f * (1 + 0.55 * np.exp(-t / 0.03))) / SR) * np.exp(-t / tau) + 0.3 * np.sin(d.TAU * f * 1.59 * t) * np.exp(-t / (tau * 0.4))
    return d.fade(d.drive(x + 0.25 * d.lowpass(rng.standard_normal(len(t)), 2500) * np.exp(-t / 0.012), 1.5) * vel, 0.0005, 0.03)


@lru_cache(maxsize=256)
def brush(vel: float = 0.4, tau: float = 0.05, low: float = 2500, high: float = 9000, attack: float = 0.006, seed: int = 0) -> np.ndarray:
    rng = np.random.default_rng(300 + seed)
    seconds = tau * 5
    return d.fade(d.bandpass(rng.standard_normal(d.frames(seconds)), low, high) * d.decay(seconds, tau, attack) * vel, 0.001, 0.01)


@lru_cache(maxsize=256)
def clank(base: float, vel: float = 0.7, tau: float = 0.12, seed: int = 0, count: int = 11, grit: float = 1.6) -> np.ndarray:
    """Sheet metal, for machine-shop percussion."""
    rng = np.random.default_rng(400 + seed)
    seconds = tau * 5
    x = d.modal(seconds, d.plate_modes(base, count, tau, rng, 0.6), rng) * 0.5
    x += d.bandpass(rng.standard_normal(len(x)), 900, 6500) * np.exp(-d.clock(seconds) / 0.006) * 0.7
    return d.fade(d.drive(x, grit) * vel, 0.0003, 0.03)


@lru_cache(maxsize=256)
def wood(vel: float = 0.5, hz: float = 1650, tau: float = 0.022) -> np.ndarray:
    return d.fade(d.modal(tau * 6, [(hz, tau, 1), (hz * 1.63, tau * 0.6, 0.5), (hz * 0.52, tau * 0.8, 0.3)], np.random.default_rng(int(hz))) * vel, 0.0003, 0.005)


@lru_cache(maxsize=64)
def crash(vel: float = 0.6, tau: float = 0.9, seed: int = 0) -> np.ndarray:
    rng = np.random.default_rng(500 + seed)
    seconds = tau * 4
    t = d.clock(seconds)
    x = d.highpass(rng.standard_normal(len(t)), 2200) * np.exp(-t / tau) * 0.5 + d.modal(seconds, d.plate_modes(830, 26, tau, rng, 0.25, 0.1), rng) * 0.07
    return d.fade(x * np.minimum(1, t / 0.002) * vel, 0.0005, 0.2)
