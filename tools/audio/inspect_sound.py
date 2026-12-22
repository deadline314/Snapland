"""Picture sheet and numbers for generated audio, for review without speakers.

    python tools/audio/inspect_sound.py out.png file.wav [file.ogg ...]
Prints peak time, rise, spectral centre and the share of energy per band.
"""
from __future__ import annotations

import subprocess
import sys
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
from scipy import signal

import dsp as d


def load(path: Path) -> np.ndarray:
    if path.suffix == ".wav":
        return d.read_wav(path)
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-ac", "2", "-ar", str(d.SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, "<f4").astype(float).reshape(-1, 2)


def numbers(x: np.ndarray) -> dict[str, float]:
    mono = x if x.ndim == 1 else x.mean(1)
    level = np.sqrt(signal.fftconvolve(mono ** 2, np.ones(88) / 88)[:len(mono)].clip(0))
    top = int(np.argmax(level))
    start = int(np.argmax(level > level[top] * 0.1))
    power = np.abs(np.fft.rfft(mono)) ** 2
    hz = np.fft.rfftfreq(len(mono), 1 / d.SR)
    total = power.sum() + 1e-12
    share = lambda a, b: 100 * power[(hz >= a) & (hz < b)].sum() / total
    return {"onset_ms": 1000 * start / d.SR, "peak_ms": 1000 * top / d.SR, "centre_hz": float((hz * power).sum() / total),
        "sub<80": share(0, 80), "low80-250": share(80, 250), "mid250-2k": share(250, 2000), "high2k-6k": share(2000, 6000), "air>6k": share(6000, 22050)}


def main() -> None:
    out, paths = Path(sys.argv[1]), [Path(p) for p in sys.argv[2:]]
    columns = min(6, len(paths))
    rows = -(-len(paths) // columns)
    figure, axes = plt.subplots(rows * 2, columns, figsize=(columns * 3.1, rows * 3.2), squeeze=False)
    for axis in axes.flat:
        axis.axis("off")
    for i, path in enumerate(paths):
        x = load(path)
        mono = x if x.ndim == 1 else x.mean(1)
        row = numbers(x)
        print(f"{path.stem:24}" + " ".join(f"{k}={v:.0f}" for k, v in row.items()))
        wave_axis, spec_axis = axes[(i // columns) * 2, i % columns], axes[(i // columns) * 2 + 1, i % columns]
        wave_axis.axis("on"), spec_axis.axis("on")
        t = np.arange(len(mono)) / d.SR
        step = max(1, len(mono) // 4000)
        wave_axis.plot(t[::step], mono[::step], lw=0.4)
        wave_axis.set_ylim(-1, 1), wave_axis.set_xlim(0, t[-1]), wave_axis.set_title(path.stem, fontsize=8)
        size = 512 if len(mono) < d.SR * 4 else 2048
        f, tt, s = signal.spectrogram(mono, d.SR, nperseg=size, noverlap=size * 3 // 4 if len(mono) < d.SR * 20 else 0)
        spec_axis.pcolormesh(tt, f + 1, 10 * np.log10(s + 1e-12), vmin=-95, vmax=-30, cmap="magma", shading="auto", rasterized=True)
        spec_axis.set_yscale("log"), spec_axis.set_ylim(40, 16000)
        for axis in (wave_axis, spec_axis):
            axis.tick_params(labelsize=5)
    figure.tight_layout(pad=0.3)
    figure.savefig(out, dpi=95)


if __name__ == "__main__":
    main()
