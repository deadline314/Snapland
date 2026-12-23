"""Pack the little photo stand and the residents' bubbles for the park.

    python tools/art/pack_photo_props.py <folder with the masters and jobs.json>

Masters come from qwen.py with their own transparency. Each is cropped to its
paint and brought down to the residents' pixel size (112 pixels a metre).
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "assets/world/photo"
PIXELS_PER_METRE = 112
TALL = {"stand": 1.28, "bubble_camera": 0.62, "bubble_heart": 0.62}


def small(master: Path, metres: float) -> Image.Image:
    art = Image.open(master).convert("RGBA")
    art = art.crop(art.getchannel("A").point(lambda a: 255 if a > 90 else 0).getbbox())
    tall = round(metres * PIXELS_PER_METRE)
    rgba = np.asarray(art, dtype=np.float32)
    # Average with the alpha as weight, so no colour from outside the paint creeps in.
    weight = rgba[..., 3:] / 255
    packed = Image.fromarray(np.uint8(np.clip(np.concatenate([rgba[..., :3] * weight, rgba[..., 3:]], 2), 0, 255)), "RGBA")
    packed = np.asarray(packed.resize((round(art.width * tall / art.height), tall), Image.BOX), dtype=np.float32)
    alpha = packed[..., 3:]
    colour = packed[..., :3] / np.maximum(alpha / 255, 1e-3)
    return Image.fromarray(np.uint8(np.clip(np.concatenate([colour, np.where(alpha > 127, 255, 0)], 2), 0, 255)), "RGBA")


def main() -> None:
    folder = Path(sys.argv[1])
    OUT.mkdir(parents=True, exist_ok=True)
    jobs = {job["name"]: job for job in json.loads((folder / "jobs.json").read_text(encoding="utf-8"))}
    for name, metres in TALL.items():
        art = small(folder / f"{name}.png", metres)
        art.save(OUT / f"{name}.webp", lossless=True)
        print(name, art.size)
    (OUT / "provenance.json").write_text(json.dumps({
        "model": "Qwen Image 2.1 (local)", "packed_by": "tools/art/pack_photo_props.py",
        "pictures": {name: {key: jobs[name][key] for key in ("prompt", "seed", "steps", "w", "h")} for name in TALL},
    }, indent="\t") + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
