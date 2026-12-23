"""Pack the plants, photo boards and bench beside the walks into one atlas.

    python tools/art/pack_avenue.py <folder with the masters and jobs.json>

Masters come from qwen.py with their own transparency. Two atlas pixels are one
painted pixel, at the density of the island's trees (about 104 a metre).
"""
import json
import sys
from pathlib import Path

from PIL import Image

from pack_photo_props import small

ROOT = Path(__file__).resolve().parents[2]
TALL = {"grass_tall": 0.62, "clover": 0.36, "daisies": 0.62, "lavender": 0.78, "board_wings": 2.35, "board_moon": 2.5, "board_shark": 2.3, "bench_painted": 1.05}
GAP = 4
WIDE = 1024


def main() -> None:
    folder = Path(sys.argv[1])
    jobs = {job["name"]: job for job in json.loads((folder / "jobs.json").read_text(encoding="utf-8"))}
    cut = {}
    for name, metres in TALL.items():
        art = small(folder / f"{name}.png", metres * 52 / 112)
        cut[name] = art.resize((art.width * 2, art.height * 2), Image.NEAREST)
    regions, x, y, row = {}, GAP, GAP, 0
    for name, art in sorted(cut.items(), key=lambda item: -item[1].height):
        if x + art.width + GAP > WIDE:
            x, y, row = GAP, y + row + GAP, 0
        regions[name] = [x, y, *art.size]
        x, row = x + art.width + GAP, max(row, art.height)
    sheet = Image.new("RGBA", (WIDE, y + row + GAP))
    for name, art in cut.items():
        sheet.paste(art, tuple(regions[name][:2]))
    sheet.save(ROOT / "assets/world/avenue-verge.webp", lossless=True)
    (ROOT / "assets/world/avenue-verge-regions.json").write_text(json.dumps(regions, indent=1) + "\n", encoding="utf-8")
    (ROOT / "assets/world/avenue-verge-provenance.json").write_text(json.dumps({
        "model": "Qwen Image 2.1 (local)", "packed_by": "tools/art/pack_avenue.py",
        "pictures": {name: {key: jobs[name][key] for key in ("prompt", "seed", "steps", "w", "h")} for name in TALL},
    }, indent=1) + "\n", encoding="utf-8")
    print(sheet.size, regions)


if __name__ == "__main__":
    main()
