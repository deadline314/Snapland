"""Build the shared wear textures from generated masks (see decay.gdshaderinc).

    python tools/art/pack_grime.py <folder with grime_*.png and tex_deadground.png>

grime-v1.png packs cracks, stains, rust and puddles into one RGBA file;
grime-detail-v1.png is the same wear as a colour multiplier for engine
materials; dead-ground-v1.png is the ground beyond the maintained line.
"""
from __future__ import annotations

from pathlib import Path
import sys

import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
SIZE = 512


def seamless(picture: Image.Image, size: int) -> np.ndarray:
    """Cross-fade the picture with itself shifted by half, so its edges meet."""
    data = np.asarray(picture.resize((size, size), Image.LANCZOS), np.float32) / 255.0
    data = data if data.ndim == 3 else data[..., None]
    shifted = np.roll(data, (size // 2, size // 2), (0, 1))
    ramp = np.abs(np.linspace(-1, 1, size, endpoint=False, dtype=np.float32))
    edge = np.maximum(ramp[:, None], ramp[None, :])
    keep = np.clip((0.94 - edge) / 0.22, 0, 1)[..., None]
    keep = keep * keep * (3 - 2 * keep)
    return shifted * (1 - keep) + data * keep


def spread(mask: np.ndarray, low: float, high: float) -> np.ndarray:
    lo, hi = np.percentile(mask, (low, high))
    return np.clip((mask - lo) / max(hi - lo, 1e-4), 0, 1)


def smooth_noise(size: int, seed: int) -> np.ndarray:
    """Tileable low-frequency noise for where water stands."""
    rng = np.random.default_rng(seed)
    total = np.zeros((size, size), np.float32)
    for octave, weight in ((4, 1.0), (8, 0.55), (16, 0.3), (32, 0.14)):
        grid = rng.random((octave, octave), np.float32)
        tiled = Image.fromarray(np.tile(grid, (3, 3))).resize((size * 3, size * 3), Image.BICUBIC)
        total += np.asarray(tiled)[size:size * 2, size:size * 2] * weight
    return spread(total, 1, 99)


def main() -> int:
    source = Path(sys.argv[1])
    grey = {name: seamless(Image.open(source / f"grime_{name}.png").convert("L"), SIZE)[..., 0] for name in ("cracks", "stains", "rust")}
    cracks, stains, rust = spread(grey["cracks"], 55, 99.3), spread(grey["stains"], 4, 97), spread(grey["rust"], 5, 95)
    packed = np.stack([cracks, stains, rust, smooth_noise(SIZE, 7)], -1)
    out = ROOT / "assets/world"
    Image.fromarray((packed * 255).astype(np.uint8), "RGBA").save(out / "grime-v1.png", optimize=True)
    # Multiplier: neutral grey-white with damp shade, rust bleed and cracks.
    damp = np.clip((stains - 0.45) / 0.45, 0, 1)[..., None]
    bleed = np.clip((rust - 0.74) / 0.24, 0, 1)[..., None]
    colour = np.full((SIZE, SIZE, 3), 0.94, np.float32)
    colour = colour * (1 - damp * 0.34)
    colour = colour * (1 - bleed) + colour * np.array([0.84, 0.66, 0.54], np.float32) * bleed
    colour *= 1 - cracks[..., None] * 0.5
    Image.fromarray((np.clip(colour, 0, 1) * 255).astype(np.uint8), "RGB").save(out / "grime-detail-v1.png", optimize=True)
    ground = seamless(Image.open(source / "tex_deadground.png").convert("RGB"), 1024)
    Image.fromarray((ground * 255).astype(np.uint8), "RGB").filter(ImageFilter.UnsharpMask(1.2, 60, 2)).save(out / "dead-ground-v1.png", optimize=True)
    print("packed", [f"{p.name} {p.stat().st_size // 1024} KB" for p in out.glob("*-v1.png") if "g" in p.name and p.stem.split("-")[0] in ("grime", "dead")])
    return 0


if __name__ == "__main__":
    sys.exit(main())
