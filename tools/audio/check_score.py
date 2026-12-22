"""Does the written harmony survive the synthesis? Prints the strongest pitch classes per section."""
from __future__ import annotations

import sys
from pathlib import Path

import numpy as np

import dsp as d
from build_music import decode

NAMES = "C C# D Eb E F F# G Ab A Bb B".split()


def main() -> None:
    for path in map(Path, sys.argv[1:]):
        x = decode(path).mean(1)
        out = []
        for part in np.array_split(x, 8):
            power = np.abs(np.fft.rfft(part * np.hanning(len(part)))) ** 2
            hz = np.fft.rfftfreq(len(part), 1 / d.SR)
            use = (hz > 60) & (hz < 2200)
            pitch = np.round(12 * np.log2(hz[use] / 440) + 69).astype(int) % 12
            chroma = np.sqrt(np.bincount(pitch, np.sqrt(power[use]), 12))
            order = np.argsort(-chroma)[:5]
            level = 10 * np.log10(np.mean(part ** 2) + 1e-12)
            out.append(f"{level:5.1f}dB " + " ".join(NAMES[k] for k in order))
        print(path.stem, " | ".join(out))


if __name__ == "__main__":
    main()
