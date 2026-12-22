"""Turn generated material pictures into the pixel-grain set cold_kit.gd uses.

    python tools/art/pack_surfaces.py <folder with mat_*.png, tex_plates.png, tex_wetasphalt.png>

Each becomes a seamless 256 px tile (about 64 px per metre, matching the world
sprites), levelled to the same brightness so one paint colour reads the same on
all of them, and reduced to a small palette.
"""
from __future__ import annotations

from pathlib import Path
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from pack_grime import ROOT, seamless

SIZE = 256
MEAN = 0.52
SOURCES = {
    "concrete": "mat_concrete", "corrugated": "mat_corrugated", "panel": "mat_panel", "tile": "mat_tile", "brick": "mat_brick",
    "planks": "mat_planks", "grate": "mat_grate", "asphalt": "tex_wetasphalt", "plates": "tex_plates",
}
# How much of the picture's own hue stays under the paint colour.
HUE = 0.55


def main() -> int:
    source = Path(sys.argv[1])
    out = ROOT / "assets/world/cold"
    out.mkdir(parents=True, exist_ok=True)
    for name, file in SOURCES.items():
        path = source / f"{file}.png"
        if not path.exists():
            print("missing", path.name)
            continue
        art = seamless(Image.open(path).convert("RGB"), SIZE * 2)
        art = np.asarray(Image.fromarray((art * 255).astype(np.uint8)).resize((SIZE, SIZE), Image.BOX), np.float32) / 255
        grey = art @ np.array([0.3, 0.59, 0.11], np.float32)
        art = grey[..., None] + (art - grey[..., None] - (art - grey[..., None]).mean((0, 1)) * 0.85) * HUE * 1.4
        spread = max(np.percentile(grey, 97) - np.percentile(grey, 3), 0.08)
        art = (art - grey.mean()) * min(0.62 / spread, 2.2) + MEAN
        picture = Image.fromarray((np.clip(art, 0.02, 1) * 255).astype(np.uint8), "RGB").quantize(48, dither=Image.Dither.NONE)
        picture.convert("RGB").save(out / f"{name}.png", optimize=True)
        print(name, (out / f"{name}.png").stat().st_size // 1024, "KB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
