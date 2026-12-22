"""Render the result phrase and the four melody notes the memory games ask for.

    python tools/audio/build_phrases.py

quest_complete is the one place where the park's motif is allowed to resolve.
reward_phrase.gd fades it from 1.93 s and lets go at 2.39 s, so the last chord is
struck early enough to be heard and nothing new happens after that.
"""
from __future__ import annotations

from pathlib import Path

import numpy as np

import dsp as d
import instruments as i

OUT = Path(__file__).resolve().parents[2] / "assets/audio"
# The games name these pitches, so they stay: C5, E5, G5, C6.
NOTES = (72, 76, 79, 84)


def quest_complete() -> np.ndarray:
    rng = np.random.default_rng(62)
    x = np.zeros((d.frames(2.7), 2))

    def strike(note: float, at: float, gain: float, pan: float, last: bool = False) -> None:
        bell = i.bell(note, 0.8, 3.98, 1.5 if last else 0.7, 0.9)
        body = i.vibes(note - 12, 0.7, 1.4 if last else 0.6)
        for voice, level in ((bell, 0.55), (body, 0.6)):
            left, right = np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)
            d.place(x, np.stack([voice * left, voice * right], 1), at, gain * level)

    for at, note, gain, pan in ((0.0, 74, 0.8, -0.3), (0.24, 81, 0.9, 0.2), (0.36, 79, 0.75, 0.0), (0.54, 78, 0.8, -0.2)):
        strike(note, at, gain, pan)
    for k, note in enumerate((62, 69, 74, 78, 86)):
        strike(note, 0.84 + 0.012 * k, 0.72, (k - 2) * 0.3, True)
        swell = i.brass(note - 12, 1.3, rng, 0.45, 0.25, 0.5)
        d.place(x, np.stack([swell, swell], 1), 0.84, 0.16)
    d.place(x, np.repeat(i.kick(0.8, 120, 46, 0.24, 1.6, 0.2)[:, None], 2, 1), 0.84, 0.5)
    d.place(x, np.repeat(i.clank(1150, 0.35, 0.03, 1, 6)[:, None], 2, 1), 0.84, 0.12)
    x = d.reverb(d.highpass(x, 55), d.impulse(1.6, 0.42, rng, 260, 7000, 0.02, True), 0.28)[:d.frames(2.7)]
    return d.fade(d.level_to(x, -17, 0.4), 0.0005, 0.35)


def note(pitch: int) -> np.ndarray:
    """A struck tine: quick to place in time, clear in pitch on a phone speaker."""
    x = d.layer(0.3, (i.bell(pitch, 0.75, 3.98, 0.22, 0.8), 0, -4), (i.vibes(pitch, 0.7, 0.25), 0, -4))[: d.frames(0.3)]
    return d.fade(d.level_to(x, -18, 0.2), 0.001, 0.05)


def main() -> None:
    d.write_wav(OUT / "quest_complete.wav", quest_complete())
    for index, pitch in enumerate(NOTES):
        d.write_wav(OUT / f"note_{index}.wav", note(pitch))


if __name__ == "__main__":
    main()
