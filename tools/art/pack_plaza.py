"""Pack the plaza's carved signs, counter goods and standing props into one atlas.

    python tools/art/pack_plaza.py <folder with the masters and jobs.json>

Masters come from qwen.py with their own transparency; the density is that of
the island's trees, like pack_avenue.py.
"""
import json
import sys
from pathlib import Path

from PIL import Image

from pack_photo_props import small

ROOT = Path(__file__).resolve().parents[2]
TALL = {"sign_map": 0.98, "sign_photo": 0.98, "sign_gear": 0.98, "goods_maps": 0.62, "goods_photo": 0.62, "goods_gear": 0.62, "prop_barrel": 1.3, "prop_cart": 2.2, "prop_camera": 1.75}
MASTER = {"prop_barrel": "barrel_gear", "prop_cart": "cart_film", "prop_camera": "camera_tripod"}
GAP = 4
WIDE = 1024


def main() -> None:
    folder = Path(sys.argv[1])
    jobs = {job["name"]: job for job in json.loads((folder / "jobs.json").read_text(encoding="utf-8"))}
    cut = {}
    for name, metres in TALL.items():
        art = small(folder / f"{MASTER.get(name, name)}.png", metres * 52 / 112)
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
    sheet.save(ROOT / "assets/world/plaza-props.webp", lossless=True)
    (ROOT / "assets/world/plaza-props-regions.json").write_text(json.dumps(regions, indent=1) + "\n", encoding="utf-8")
    (ROOT / "assets/world/plaza-props-provenance.json").write_text(json.dumps({
        "model": "Qwen Image 2.1 (local)", "packed_by": "tools/art/pack_plaza.py",
        "pictures": {name: {key: jobs[MASTER.get(name, name)][key] for key in ("prompt", "seed", "steps", "w", "h")} for name in TALL},
    }, indent=1) + "\n", encoding="utf-8")
    print(sheet.size, regions)


if __name__ == "__main__":
    main()
