"""Sequencer and mixer for looping cues.

A Score is a ring of samples. Notes, echoes and reverb that run past the last
bar continue at the first one, and every effect is applied around the ring, so
the loop point is not an edit: there is no moment where the music could seam.
"""
from __future__ import annotations

from typing import Callable, Iterable

import numpy as np
from scipy import fft, signal
from scipy.ndimage import minimum_filter1d, uniform_filter1d

import dsp as d
from motif import BEATS, MAJOR, MINOR

SR = d.SR


class Score:
    def __init__(self, bpm: float, beats: float, seed: int, swing: float = 0.0, loose: float = 0.005, swing_unit: float = 0.5, tune: float = 0.0) -> None:
        """swing 0..1 delays every off-`swing_unit`; `loose` is the players' timing spread in seconds."""
        self.beats = beats
        # The nearest length with small prime factors: whole-loop FFTs run many times
        # faster and the tempo moves by well under one percent.
        self.n = fft.next_fast_len(int(round(beats * 60.0 / bpm * SR)), real=True)
        self.beat = self.n / SR / beats
        self.rng = np.random.default_rng(seed)
        self.swing, self.unit, self.loose = swing, swing_unit, loose
        self.tune = tune
        self.buses: dict[str, np.ndarray] = {}

    # -- writing --

    def seconds(self, beat: float) -> float:
        half = beat / self.unit
        late = self.swing * self.unit / 3 if abs(half - round(half)) < 1e-6 and int(round(half)) % 2 else 0.0
        return (beat + late) * self.beat

    def add(self, bus: str, x: np.ndarray, beat: float, gain: float = 0.0, pan: float = 0.0, tight: bool = False, human: float = 1.0) -> None:
        """Place a sound (gain dB, pan -1..1). Velocity wavers by up to a decibel or so."""
        target = self.buses.setdefault(bus, np.zeros((self.n, 2)))
        level = d.db(gain) * (1 if tight else np.exp(0.09 * human * self.rng.standard_normal()))
        at = self.seconds(beat) + (0 if tight else self.loose * human * float(np.clip(self.rng.standard_normal(), -2, 2)))
        if x.ndim == 1:
            angle = (np.clip(pan, -1, 1) + 1) * np.pi / 4
            x = x[:, None] * np.array([np.cos(angle), np.sin(angle)]) * 1.2
        start = int(round(at * SR)) % self.n
        done = 0
        while done < len(x):
            take = min(len(x) - done, self.n - start)
            target[start:start + take] += x[done:done + take] * level
            done += take
            start = 0

    def play(self, bus: str, voice: Callable[..., np.ndarray], notes: Iterable, beat: float, length: float, gain: float = 0.0, pan: float = 0.0, strum: float = 0.0, **more) -> None:
        """A chord (or one note) on a pitched instrument that takes (note, seconds, ...)."""
        for i, note in enumerate([notes] if np.isscalar(notes) else notes):
            self.add(bus, voice(note + self.tune, round(length * self.beat, 4), **more), beat + i * strum, gain, pan)

    def motif(self, root: float, minor: bool = True, stretch: float = 1.0) -> list[tuple[float, float, float]]:
        """The Snapland call as (beat, length, note)."""
        out, at = [], 0.0
        for step, beats in zip(MINOR if minor else MAJOR, BEATS):
            out.append((at * stretch, beats * stretch, root + step))
            at += beats
        return out

    # -- effects, all around the ring --

    def bus(self, name: str) -> np.ndarray:
        return self.buses.setdefault(name, np.zeros((self.n, 2)))

    def around(self, name: str, effect: Callable[[np.ndarray], np.ndarray], warm: float = 3.0) -> None:
        """Run a causal effect after `warm` seconds of the loop's own ending."""
        x = self.bus(name)
        lead = min(d.frames(warm), self.n)
        self.buses[name] = effect(np.concatenate([x[-lead:], x]))[lead:lead + self.n]

    def eq(self, name: str, *moves: tuple) -> None:
        """Zero-phase: ("high", hz) ("low", hz) ("bell", hz, db, octaves) ("shelf", hz, db) above, ("floor", hz, db) below."""
        x = self.bus(name)
        hz = np.maximum(fft.rfftfreq(self.n, 1 / SR), 0.1)
        self.buses[name] = fft.irfft(fft.rfft(x, axis=0) * _curve(hz, moves)[:, None], self.n, axis=0)

    def reverb(self, name: str, seconds: float, wet: float, low: float = 220, high: float = 6500, predelay: float = 0.018, dry: float = 1.0) -> None:
        x = self.bus(name)
        room = d.impulse(min(seconds * 3.2, self.n / SR * 0.95), seconds / 2.2, self.rng, low, high, predelay, True)
        ring = np.zeros((self.n, 2))
        ring[:min(len(room), self.n)] = room[:self.n]
        blend = x * 0.82 + x[:, ::-1] * 0.18
        tail = fft.irfft(fft.rfft(blend, axis=0) * fft.rfft(ring, axis=0), self.n, axis=0)
        self.buses[name] = x * dry + tail * wet

    def echo(self, name: str, beats: float, feedback: float, wet: float, high: float = 3200, low: float = 300, turns: int = 6) -> None:
        """Ping-pong; each repeat is duller."""
        x = self.bus(name)
        hz = np.maximum(fft.rfftfreq(self.n, 1 / SR), 0.1)
        tone = _curve(hz, (("low", high), ("high", low)))[:, None]
        spectrum, out = fft.rfft(x, axis=0), x.copy()
        lag = int(round(beats * self.beat * SR))
        for turn in range(1, turns + 1):
            spectrum = spectrum * tone
            repeat = np.roll(fft.irfft(spectrum, self.n, axis=0), lag * turn, axis=0)
            if turn % 2:
                repeat = repeat[:, ::-1]
            out += repeat * wet * feedback ** (turn - 1)
        self.buses[name] = out

    def wobble(self, name: str, wow_ms: float, flutter_ms: float = 0.0, cents: float = 0.0) -> None:
        """Tape transport. Speeds are whole cycles per loop; a constant `cents` offset is not possible in a ring."""
        x = self.bus(name)
        t = np.arange(self.n) / self.n
        lag = np.zeros(self.n)
        for hz, share in ((0.31, 0.6), (0.53, 0.4), (1.1, 0.12)):
            lag += wow_ms * share * np.sin(d.TAU * max(1, round(hz * self.n / SR)) * t + self.rng.uniform(0, 6))
        lag += flutter_ms * np.sin(d.TAU * round(7.3 * self.n / SR) * t)
        at = np.arange(self.n) + lag * SR / 1000
        low = np.floor(at).astype(np.int64)
        part = (at - low)[:, None]
        self.buses[name] = x[low % self.n] * (1 - part) + x[(low + 1) % self.n] * part

    def chorus(self, name: str, depth_ms: float = 2.4, wet: float = 0.5) -> None:
        x = self.bus(name)
        t = np.arange(self.n) / self.n
        out = x.copy()
        for side, start in ((0, 0.0), (1, 2.1)):
            at = np.arange(self.n) - (9 + depth_ms * np.sin(d.TAU * round(0.6 * self.n / SR) * t + start)) * SR / 1000
            low = np.floor(at).astype(np.int64)
            part = at - low
            out[:, side] += wet * (x[low % self.n, 1 - side] * (1 - part) + x[(low + 1) % self.n, 1 - side] * part)
        self.buses[name] = out

    def pump(self, names: Iterable[str], beats: Iterable[float], depth: float = 0.6, release: float = 0.22) -> None:
        """Side-chain: the listed buses step back on every kick."""
        gain = np.ones(self.n)
        shape = 1 - depth * np.exp(-d.clock(release * 5) / release) * np.minimum(1, d.clock(release * 5) / 0.004)
        for beat in beats:
            idx = (int(self.seconds(beat) * SR) + np.arange(len(shape))) % self.n
            gain[idx] = np.minimum(gain[idx], shape)
        for name in names:
            self.buses[name] = self.bus(name) * gain[:, None]

    def ride(self, name: str, points: list[tuple[float, float]]) -> None:
        """Fader automation in (beat, dB); the last point runs back to the first."""
        beats, levels = zip(*points)
        at = np.arange(self.n) / SR / self.beat
        self.buses[name] = self.bus(name) * (10 ** (np.interp(at, beats, levels, period=self.beats) / 20))[:, None]

    # -- output --

    def mix(self, levels: dict[str, float]) -> np.ndarray:
        """Balance by measured loudness: levels are LUFS targets per bus, not fader guesses."""
        out = np.zeros((self.n, 2))
        for name, target in levels.items():
            x = self.bus(name)
            out += x * d.db(target - loudness(x))
        return out


def _curve(hz: np.ndarray, moves: Iterable[tuple]) -> np.ndarray:
    gain = np.ones(len(hz))
    for kind, *args in moves:
        if kind == "high":
            gain /= np.sqrt(1 + (args[0] / hz) ** 6)
        elif kind == "low":
            gain /= np.sqrt(1 + (hz / args[0]) ** 6)
        elif kind == "bell":
            gain *= 10 ** (args[1] / 20 * np.exp(-0.5 * (np.log2(hz / args[0]) / args[2]) ** 2))
        elif kind == "shelf":
            gain *= 10 ** (args[1] / 20 / (1 + (args[0] / hz) ** 2))
        elif kind == "floor":
            gain *= 10 ** (args[1] / 20 / (1 + (hz / args[0]) ** 2))
    return gain


def loudness(x: np.ndarray) -> float:
    """BS.1770 integrated loudness with both gates, measured around the ring."""
    lead = min(len(x), SR)
    y = d.k_weight(np.concatenate([x[-lead:], x]))[lead:]
    power = np.concatenate([np.sum(y ** 2, 1), np.sum(y[:int(0.4 * SR)] ** 2, 1)])
    total = np.cumsum(np.concatenate([[0.0], power]))
    size = int(0.4 * SR)
    starts = np.arange(0, len(x), size // 4)
    blocks = (total[starts + size] - total[starts]) / size
    level = -0.691 + 10 * np.log10(np.maximum(blocks, 1e-12))
    kept = blocks[level > -70]
    if not len(kept):
        return -70.0
    gate = -0.691 + 10 * np.log10(kept.mean()) - 10
    return float(-0.691 + 10 * np.log10(blocks[(level > -70) & (level > gate)].mean()))


def master(x: np.ndarray, lufs: float, ceiling_db: float = -1.6, squeeze: float = 2.0, tone: tuple = ()) -> np.ndarray:
    """High-pass, mono lows, slow glue, then loudness and true peak. Still a ring."""
    n = len(x)
    hz = np.maximum(fft.rfftfreq(n, 1 / SR), 0.1)
    spectrum = fft.rfft(x, axis=0) * _curve(hz, (("high", 30.0), ("low", 17500.0)) + tuple(tone))[:, None]
    middle, side = spectrum.sum(1) / 2, (spectrum[:, 0] - spectrum[:, 1]) / 2 / np.sqrt(1 + (130 / hz) ** 4)
    x = fft.irfft(np.stack([middle + side, middle - side], 1), n, axis=0)
    x = x * d.db(lufs - loudness(x))
    if squeeze > 1:
        level = np.mean(d.k_weight(np.concatenate([x, x])) ** 2, 1)
        slow = np.sqrt(signal.lfilter([1 - np.exp(-1 / (0.12 * SR))], [1, -np.exp(-1 / (0.12 * SR))], level))[n:]
        over = np.maximum(20 * np.log10(np.maximum(slow, 1e-6)) - (lufs + 0.5), 0)
        x = x * (10 ** (-over * (1 - 1 / squeeze) / 20))[:, None]
    ceiling = d.db(ceiling_db)
    for _ in range(5):
        x = _limit_ring(x * d.db(lufs - loudness(x)), ceiling)
    return x


def _limit_ring(x: np.ndarray, ceiling: float) -> np.ndarray:
    """Look-ahead limiter: gain dips are smoothed both ways, so peaks round off without clipping."""
    n = len(x)
    pad = 64
    up = signal.resample_poly(np.concatenate([x[-pad:], x, x[:pad]]), 4, 1, axis=0)[pad * 4:(pad + n) * 4]
    peak = np.max(np.abs(up).reshape(n, -1), 1)
    need = np.minimum(1.0, ceiling / np.maximum(peak, 1e-9))
    if need.min() >= 1.0:
        return x
    ring = np.concatenate([need[-SR:], need, need[:SR]])
    dip = minimum_filter1d(ring, d.frames(0.03) | 1)
    gain = np.minimum(uniform_filter1d(dip, d.frames(0.028) | 1), ring)
    return x * gain[SR:SR + n][:, None]
