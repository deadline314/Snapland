"""Offline synthesis building blocks shared by every generated Snapland sound.

Only numpy and scipy. Everything is a float64 array at SR, mono (n,) unless a
function says stereo (n, 2). Randomness always comes from a caller's Generator,
so running a recipe twice writes identical bytes.
"""
from __future__ import annotations

import wave
from pathlib import Path
from typing import Callable, Sequence

import numpy as np
from scipy import signal

SR = 44100
TAU = 2 * np.pi


def frames(seconds: float) -> int:
    return max(1, int(round(seconds * SR)))


def clock(seconds: float) -> np.ndarray:
    return np.arange(frames(seconds)) / SR


def db(value: float) -> float:
    return 10.0 ** (value / 20.0)


def midi(note: float) -> float:
    return 440.0 * 2.0 ** ((note - 69.0) / 12.0)


# --- envelopes -----------------------------------------------------------------

def decay(seconds: float, tau: float, attack: float = 0.0006) -> np.ndarray:
    """Exponential fall with a soft first millisecond, so a hit never starts on a step."""
    t = clock(seconds)
    return np.minimum(1.0, t / max(attack, 1e-6)) * np.exp(-t / tau)


def adsr(seconds: float, attack: float, fall: float, sustain: float, release: float) -> np.ndarray:
    """`seconds` includes the release."""
    n = frames(seconds)
    t = np.arange(n) / SR
    hold = max(seconds - release, attack)
    env = np.where(t < attack, t / max(attack, 1e-5), sustain + (1 - sustain) * np.exp(-(t - attack) / max(fall, 1e-5)))
    return env * np.clip(1 - (t - hold) / max(release, 1e-5), 0, 1) ** 1.6


def curve(seconds: float, points: Sequence[tuple[float, float]], log: bool = False) -> np.ndarray:
    """Breakpoints (seconds, value); `log` interpolates in octaves for frequencies."""
    t = clock(seconds)
    x, y = zip(*points)
    if log:
        return np.exp(np.interp(t, x, np.log(y)))
    return np.interp(t, x, y)


def fade(x: np.ndarray, head: float = 0.0004, tail: float = 0.012) -> np.ndarray:
    y = x.copy()
    a, b = min(frames(head), len(y)), min(frames(tail), len(y))
    ramp_in, ramp_out = np.linspace(0, 1, a), np.linspace(1, 0, b) ** 2
    if y.ndim == 2:
        ramp_in, ramp_out = ramp_in[:, None], ramp_out[:, None]
    y[:a] *= ramp_in
    y[-b:] *= ramp_out
    return y


# --- sources -------------------------------------------------------------------

def osc(freq: np.ndarray | float, seconds: float, shape: str = "sine", phase: float = 0.0, partials: int = 40) -> np.ndarray:
    """Band-limited oscillator with a free frequency curve (harmonics fade before Nyquist)."""
    n = frames(seconds)
    f = np.broadcast_to(np.asarray(freq, float), (n,))
    ph = TAU * np.cumsum(f) / SR + phase
    if shape == "sine":
        return np.sin(ph)
    out = np.zeros(n)
    top = float(f.min())
    for k in range(1, partials + 1):
        if shape in ("square", "triangle") and k % 2 == 0:
            continue
        if k * top > SR * 0.47:
            break
        keep = np.clip((SR * 0.47 - k * f) / 2000.0, 0, 1)
        amp = {"saw": 1.0 / k, "square": 1.0 / k, "triangle": (-1) ** ((k - 1) // 2) / k ** 2}[shape]
        out += amp * keep * np.sin(k * ph)
    return out * {"saw": 0.6, "square": 1.0, "triangle": 0.85}[shape]


def fm(freq: np.ndarray | float, ratio: float, index: np.ndarray | float, seconds: float, phase: float = 0.0) -> np.ndarray:
    n = frames(seconds)
    f = np.broadcast_to(np.asarray(freq, float), (n,))
    base = TAU * np.cumsum(f) / SR
    return np.sin(base + np.asarray(index) * np.sin(base * ratio + phase))


def noise(seconds: float, rng: np.random.Generator) -> np.ndarray:
    return rng.standard_normal(frames(seconds)) * 0.35


def modal(seconds: float, modes: Sequence[tuple[float, float, float]], rng: np.random.Generator, spread: float = 0.0) -> np.ndarray:
    """Struck body: (frequency, decay tau, amplitude). `spread` detunes each mode a little."""
    t = clock(seconds)
    out = np.zeros(len(t))
    for f, tau, amp in modes:
        f *= 1 + spread * rng.uniform(-1, 1)
        if f < SR * 0.46:
            out += amp * np.sin(TAU * f * t + rng.uniform(0, TAU)) * np.exp(-t / tau)
    return out * np.minimum(1.0, t / 0.0004)


def plate_modes(base: float, count: int, tau: float, rng: np.random.Generator, tilt: float = 0.8, damp: float = 0.55) -> list[tuple[float, float, float]]:
    """Sheet-metal mode table: dense and inharmonic, high modes die first."""
    modes = []
    for k in range(count):
        ratio = (k + 1) ** 1.38 * (1 + 0.09 * rng.uniform(-1, 1))
        modes.append((base * ratio, tau / (1 + damp * k * 0.45), (k + 1) ** -tilt * rng.uniform(0.6, 1.0)))
    return modes


def grains(seconds: float, count: int, rng: np.random.Generator, low: float, high: float, start: float = 0.0, tau: float = 0.012, crowd: float = 2.0) -> np.ndarray:
    """Falling debris: tiny struck pieces, thinning out and getting quieter with time."""
    out = np.zeros(frames(seconds))
    span = seconds - start - 0.05
    for _ in range(count):
        at = start + span * rng.uniform(0, 1) ** crowd
        f = np.exp(rng.uniform(np.log(low), np.log(high)))
        piece = modal(0.07, [(f, tau * rng.uniform(0.5, 1.8), 1.0), (f * 1.71, tau * 0.6, 0.5), (f * 2.63, tau * 0.35, 0.35)], rng)
        piece *= rng.uniform(0.2, 1.0) * (1 - 0.75 * (at - start) / max(span, 1e-3))
        place(out, piece, at)
    return out


# --- filters -------------------------------------------------------------------

def lowpass(x: np.ndarray, hz: float, order: int = 2) -> np.ndarray:
    return signal.sosfilt(signal.butter(order, min(hz, SR * 0.48), "low", fs=SR, output="sos"), x, axis=0)


def highpass(x: np.ndarray, hz: float, order: int = 2) -> np.ndarray:
    return signal.sosfilt(signal.butter(order, hz, "high", fs=SR, output="sos"), x, axis=0)


def bandpass(x: np.ndarray, low: float, high: float, order: int = 2) -> np.ndarray:
    return signal.sosfilt(signal.butter(order, [low, min(high, SR * 0.48)], "band", fs=SR, output="sos"), x, axis=0)


def peak_eq(x: np.ndarray, hz: float, gain_db: float, q: float = 1.0) -> np.ndarray:
    a, w = 10 ** (gain_db / 40), TAU * hz / SR
    alpha = np.sin(w) / (2 * q)
    b = np.array([1 + alpha * a, -2 * np.cos(w), 1 - alpha * a])
    c = np.array([1 + alpha / a, -2 * np.cos(w), 1 - alpha / a])
    return signal.lfilter(b / c[0], c / c[0], x, axis=0)


def shape_spectrum(x: np.ndarray, gain: Callable[[np.ndarray, np.ndarray], np.ndarray], size: int = 512) -> np.ndarray:
    """Time-varying filter: gain(t[:,None], hz[None,:]) on overlapping windows.

    One vectorised pass replaces a per-sample state-variable filter, which plain
    Python cannot run fast enough on minutes of audio.
    """
    hop = size // 4
    window = np.sqrt(signal.windows.hann(size, sym=False))
    padded = np.concatenate([np.zeros(size), x, np.zeros(size + hop)])
    count = (len(padded) - size) // hop + 1
    out = np.zeros(len(padded))
    norm = np.zeros(len(padded))
    hz = np.fft.rfftfreq(size, 1 / SR)[None, :]
    for lead in range(0, count, 4096):
        idx = np.arange(lead, min(count, lead + 4096))
        block = padded[idx[:, None] * hop + np.arange(size)[None, :]] * window
        t = ((idx * hop + size / 2 - size) / SR)[:, None]
        block = np.fft.irfft(np.fft.rfft(block, axis=1) * gain(t, hz), size, axis=1) * window
        for row, i in enumerate(idx):
            out[i * hop:i * hop + size] += block[row]
            norm[i * hop:i * hop + size] += window ** 2
    return (out / np.maximum(norm, 1e-6))[size:size + len(x)]


def moving_band(x: np.ndarray, centre: Sequence[tuple[float, float]], octaves: float | Sequence[tuple[float, float]] = 0.7, size: int = 512) -> np.ndarray:
    """Band whose centre slides through (seconds, hz): the sound of something cutting air."""
    ts, fs = zip(*centre)

    def gain(t: np.ndarray, hz: np.ndarray) -> np.ndarray:
        middle = np.exp(np.interp(t, ts, np.log(fs)))
        width = octaves if isinstance(octaves, (int, float)) else np.interp(t, *zip(*octaves))
        return np.exp(-0.5 * (np.log2(np.maximum(hz, 1.0) / middle) / width) ** 2)

    return shape_spectrum(x, gain, size)


def drive(x: np.ndarray, amount: float) -> np.ndarray:
    """Saturation at 4x so the added harmonics do not fold back."""
    up = signal.resample_poly(x, 4, 1, axis=0)
    return signal.resample_poly(np.tanh(up * amount) / np.tanh(amount), 1, 4, axis=0)[:len(x)]


def crush(x: np.ndarray, rate: float, bits: int) -> np.ndarray:
    """Cheap speaker chip: held samples and few levels."""
    held = x[(np.arange(len(x)) // max(1, int(SR / rate))) * max(1, int(SR / rate))]
    levels = 2 ** (bits - 1)
    return np.round(held * levels) / levels


# --- space ---------------------------------------------------------------------

def impulse(seconds: float, tau: float, rng: np.random.Generator, low: float = 180, high: float = 6500, predelay: float = 0.004, stereo: bool = False) -> np.ndarray:
    """Synthetic concrete room / plate: decaying noise that loses its top as it fades."""
    n = frames(seconds)
    t = np.arange(n) / SR
    sides = []
    for _ in range(2 if stereo else 1):
        dull = lowpass(rng.standard_normal(n), high * 0.35)
        bright = rng.standard_normal(n)
        body = dull * np.exp(-t / tau) + 0.55 * bright * np.exp(-t / (tau * 0.38))
        body = bandpass(body, low, high)
        body = np.concatenate([np.zeros(frames(predelay)), body])
        sides.append(body / np.sqrt(np.sum(body ** 2)))
    return np.stack(sides, 1) if stereo else sides[0]


def reverb(x: np.ndarray, room: np.ndarray, wet: float, tail: bool = True) -> np.ndarray:
    if room.ndim == 2 and x.ndim == 1:
        x = np.stack([x, x], 1)
    size = len(x) + len(room) - 1
    out = signal.fftconvolve(x, room, axes=0)[:size]
    dry = np.zeros_like(out)
    dry[:len(x)] = x
    mix = dry + wet * out
    return mix if tail else mix[:len(x)]


# --- arranging -----------------------------------------------------------------

def place(bus: np.ndarray, x: np.ndarray, at: float, gain: float = 1.0) -> np.ndarray:
    """Add x into bus at `at` seconds, cutting whatever runs past the end."""
    i = int(round(at * SR))
    j = min(len(bus), i + len(x))
    if i < len(bus) and j > i >= 0:
        bus[i:j] += x[:j - i] * gain
    return bus


def layer(seconds: float, *parts: tuple[np.ndarray, float, float]) -> np.ndarray:
    """Sum of (signal, start seconds, gain dB)."""
    out = np.zeros(frames(seconds))
    for x, at, level in parts:
        place(out, x, at, db(level))
    return out


# --- measuring -----------------------------------------------------------------

_K = np.vstack([
    signal.tf2sos([1.5308412300503478, -2.6509799951547297, 1.169079079921587], [1.0, -1.6636551132560202, 0.7125954280732254]),
    signal.tf2sos([1.0, -2.0, 1.0], [1.0, -1.9891696736297957, 0.9891990357870394]),
])  # BS.1770 weighting at 44.1 kHz


def k_weight(x: np.ndarray) -> np.ndarray:
    return signal.sosfilt(_K, x, axis=0)


def momentary(x: np.ndarray, window: float = 0.1) -> float:
    """Loudest `window` seconds in LUFS terms. Integrated loudness is meaningless for a 0.2 s hit."""
    y = k_weight(np.concatenate([x, np.zeros((frames(window),) + x.shape[1:])]))
    power = y ** 2 if y.ndim == 1 else np.sum(y ** 2, 1)
    total = np.cumsum(np.concatenate([[0.0], power]))
    n = frames(window)
    return float(-0.691 + 10 * np.log10(max(np.max(total[n:] - total[:-n]) / n, 1e-12)))


def true_peak(x: np.ndarray) -> float:
    return float(np.max(np.abs(signal.resample_poly(x, 4, 1, axis=0))))


def limit(x: np.ndarray, ceiling: float = 0.86) -> np.ndarray:
    """Rounds what passes 70% of the ceiling. Worked at 4x, where the true peak is visible."""
    knee = ceiling * 0.7
    up = signal.resample_poly(x, 4, 1, axis=0)
    over = np.abs(up) > knee
    up[over] = np.sign(up[over]) * (knee + (ceiling - knee) * np.tanh((np.abs(up[over]) - knee) / (ceiling - knee)))
    y = signal.resample_poly(up, 1, 4, axis=0)[:len(x)]
    peak = true_peak(y)
    return y * (ceiling / peak) if peak > ceiling else y


def level_to(x: np.ndarray, lufs: float, window: float = 0.1, ceiling: float = 0.86) -> np.ndarray:
    """Limiting costs loudness, so repeat until variants of one sound land together."""
    for _ in range(10):
        x = limit(x * db(lufs - momentary(x, window)), ceiling)
    return x


# --- files ---------------------------------------------------------------------

def write_wav(path: Path, x: np.ndarray) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    pcm = np.clip(np.round(x * 32767), -32767, 32767).astype("<i2")
    with wave.open(str(path), "wb") as out:
        out.setnchannels(1 if x.ndim == 1 else x.shape[1])
        out.setsampwidth(2)
        out.setframerate(SR)
        out.writeframes(pcm.tobytes())


def read_wav(path: Path) -> np.ndarray:
    with wave.open(str(path), "rb") as source:
        data = np.frombuffer(source.readframes(source.getnframes()), "<i2") / 32768.0
        rate, channels = source.getframerate(), source.getnchannels()
    if channels > 1:
        data = data.reshape(-1, channels)
    if rate != SR:
        data = signal.resample_poly(data, SR, rate, axis=0)
    return data
