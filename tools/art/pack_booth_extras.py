"""Pack the odd guests of the sticker machine and the curtain that hides them.

    python tools/art/pack_booth_extras.py <folder with the masters and jobs.json>

Every guest is packed twice from one master: large enough for a printed sticker,
and at the residents' pixel size for the foot of the plaza wall. The model likes to
put a white sticker rim round a cut-out; it is peeled off down to the dark outline.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

from pack_photo_props import OUT, small

ROOT = Path(__file__).resolve().parents[2]
PRINT = ROOT / "assets/ui/photo"
PRINT_PIXELS = 256
# The widest rim to peel, in master pixels: a gap in the outline never eats a white body.
RIM = 30


def peel(master: Path) -> Path:
    rgba = np.asarray(Image.open(master).convert("RGBA")).copy()
    colour = rgba[..., :3].astype(int)
    if master.stem == "robot":  # A painted puddle; the wall has its own shadow.
        rgba[(abs(colour - (120, 180, 214)) < 16).all(2) & (np.arange(len(rgba)) > 850)[:, None], 3] = 0
    if master.stem == "octopus":  # Something unreadable in its left hand.
        held = colour[480:640, 80:215]
        rgba[480:640, 80:215, 3][held[..., 0] <= held[..., 2] + 5] = 0
    pale = (colour.min(2) > 150) & (colour.max(2) - colour.min(2) < 45)
    outside = rgba[..., 3] < 128
    rim = ndimage.binary_dilation(outside, iterations=RIM, mask=outside | pale) & ~outside
    rgba[rim | outside, 3] = 0
    # Crumbs of the rim that no longer touch the figure.
    parts, count = ndimage.label(rgba[..., 3] > 0)
    sizes = ndimage.sum_labels(rgba[..., 3] > 0, parts, range(1, count + 1))
    rgba[~np.isin(parts, 1 + np.flatnonzero(sizes > sizes.max() * 0.02)), 3] = 0
    clean = master.with_name(master.stem + "-clean.png")
    Image.fromarray(rgba).save(clean)
    return clean


def main() -> None:
    folder = Path(sys.argv[1])
    jobs = {job["name"]: job for job in json.loads((folder / "jobs.json").read_text(encoding="utf-8"))}
    guests = json.loads((ROOT / "game/data/booth_fun.json").read_text(encoding="utf-8"))["extras"]
    for name, row in guests.items():
        master = peel(folder / f"{name}.png")
        small(master, PRINT_PIXELS / 112).save(PRINT / f"extra_{name}.webp", lossless=True)
        stood = small(master, row["tall"])
        stood.save(OUT / f"extra_{name}.webp", lossless=True)
        print(name, stood.size)
    curtain = Image.open(folder / "cover.png").convert("RGB").resize((480, 600), Image.LANCZOS)
    curtain.save(PRINT / "extra_cover.webp", quality=90, method=6)
    record = {"model": "Qwen Image 2.1 (local)", "packed_by": "tools/art/pack_booth_extras.py",
              "pictures": {name: {key: job[key] for key in ("prompt", "seed", "steps", "w", "h")} for name, job in jobs.items()}}
    (PRINT / "booth-extras-provenance.json").write_text(json.dumps(record, indent="\t") + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
