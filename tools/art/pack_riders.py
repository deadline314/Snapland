"""Pack the residents who sit in a ride, one picture each.

    python tools/art/pack_riders.py D:/Cache/snapland/art/cast2

Masters s_<person>.png come from qwen.py on a transparent background, drawn over
the sitting player. Writes assets/characters/riders/<person>.webp; the soles stand on
the lower edge. Sitting takes SEATED of a person's height in game/data/residents.json.
"""
from __future__ import annotations

import json
from pathlib import Path
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from pack_residents import COLOURS, ROOT, TABLE, shrink, tidy  # noqa: E402

TARGET = ROOT / "assets/characters/riders"
SEATED, TALLEST = 0.93, 1.72


def main() -> int:
    table = json.loads(TABLE.read_text(encoding="utf-8"))
    TARGET.mkdir(parents=True, exist_ok=True)
    for master in sorted(Path(sys.argv[1]).glob("s_*.png")):
        person = master.stem[2:]
        art = np.asarray(Image.open(master).convert("RGBA")).copy()
        art[..., 3] = np.where(art[..., 3] > 127, 255, 0)
        tall = np.ptp(np.where(art[..., 3] > 0)[0]) + 1
        height = min(TALLEST, float(table["people"][person]["height"])) * SEATED
        cell = shrink(art, height * table["pixels_per_metre"] / tall)
        alpha = np.asarray(cell)[..., 3]
        flat = np.asarray(cell.convert("RGB").quantize(COLOURS, Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB"))
        out = np.dstack([flat, alpha])
        out[alpha == 0] = 0
        Image.fromarray(tidy(out, True)).save(TARGET / f"{person}.webp", lossless=True, quality=75, method=4)
        print(person, cell.size)
    return 0


if __name__ == "__main__":
    sys.exit(main())
