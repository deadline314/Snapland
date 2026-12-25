"""Render every effect in sfx_recipes to assets/audio/sfx and write its provenance manifest.

    python tools/audio/build_sfx.py            # all
    python tools/audio/build_sfx.py hit_light  # only these ids (manifest keeps the rest)
"""
from __future__ import annotations

import hashlib
import json
import sys
import zlib
from pathlib import Path

import numpy as np

import dsp as d
from sfx_recipes import RECIPES

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/audio/sfx"
MANIFEST = OUT / "manifest.json"
LOOPS = {"charge_loop", "pen_loop"}


def trim_tail(x: np.ndarray, floor: float = -54.0) -> np.ndarray:
    """Drop the inaudible end; a voice that is only silence still occupies the pool."""
    level = np.abs(x) if x.ndim == 1 else np.max(np.abs(x), 1)
    loud = np.nonzero(level > np.max(level) * d.db(floor))[0]
    return d.fade(x[:min(len(x), loud[-1] + d.frames(0.02))], 0.0005, 0.03)


def render(name: str, variant: int) -> np.ndarray:
    recipe, _, lufs = RECIPES[name]
    rng = np.random.default_rng(zlib.crc32(f"{name}/{variant}".encode()))
    x = recipe(variant, rng)
    if name in LOOPS:
        return x * d.db(lufs - d.momentary(np.tile(x, 2)))
    x = d.highpass(x, 28)
    return trim_tail(d.level_to(x, lufs))


def main() -> None:
    wanted = sys.argv[1:] or list(RECIPES)
    manifest = json.loads(MANIFEST.read_text(encoding="utf-8")) if MANIFEST.exists() else {}
    files: dict = manifest.get("files", {}) if sys.argv[1:] else {}
    for name in wanted:
        for variant in range(RECIPES[name][1]):
            path = OUT / f"{name}_{variant + 1}.wav"
            x = render(name, variant)
            d.write_wav(path, x)
            data = path.read_bytes()
            files[path.name] = {
                "sha256": hashlib.sha256(data).hexdigest(), "bytes": len(data), "seconds": round(len(x) / d.SR, 3),
                "loudest_100ms_lufs": round(d.momentary(x), 1), "true_peak_db": round(20 * np.log10(d.true_peak(x)), 1),
            }
    if not sys.argv[1:]:
        for stale in OUT.glob("*.wav"):
            if stale.name not in files:
                stale.unlink()
    MANIFEST.write_text(json.dumps({
        "license": "CC0-1.0", "included_license": "assets/audio/cc0/licenses/generated-tones.txt",
        "origin": "Original synthesis by tools/audio/build_sfx.py; no recordings or third-party samples.",
        "human_listening": "pending", "files": dict(sorted(files.items())),
    }, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    for name in wanted:
        for key, row in files.items():
            if key.rsplit("_", 1)[0] == name:
                print(f"{key:26} {row['seconds']:6.3f}s {row['loudest_100ms_lufs']:6.1f} LUFS {row['true_peak_db']:6.1f} dBTP {row['bytes'] // 1024:5} KB")


if __name__ == "__main__":
    main()
