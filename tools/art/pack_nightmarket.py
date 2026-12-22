"""Cut the painted sheets of the twelve night market games into one atlas.

    python tools/art/pack_nightmarket.py <folder with the pictures> <jobs.json>

Every sheet holds several figures on flat grey paper. They are cut out the way
pack_jobs.py does it, split into separate figures, shrunk to the height given
here and laid into sprites.webp; sprites.json says where each one is.
Backdrops become half the size of the design canvas. Prompts and seeds land in
provenance.json next to the pictures.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

from pack_jobs import cut, shrink

OUT = Path(__file__).resolve().parents[2] / "assets/minigames/nightmarket"
BACKDROPS = {"street": (832, 360), "grill": (640, 360), "table": (640, 360), "maze": (640, 360), "shopfront": (640, 360), "griddle": (640, 360),
             "plaza": (640, 360), "noodle": (640, 360), "alley": (640, 360), "sugar": (640, 360), "loading": (640, 360)}
# sheet: (names from left to right and top to bottom, height in texels of the tallest figure)
SHEETS = {
    "folk": (["folk_0", "folk_1", "folk_2", "folk_3", "folk_4", "folk_5"], 150),
    "folk_side": (["folk_side_0", "folk_side_1", "folk_side_2", "folk_side_3", "folk_side_4"], 120),
    "inspector": (["inspector_0", "inspector_1", "inspector_2", "inspector_3"], 140),
    "brawl": (["brawl_0", "brawl_1", "brawl_2", "brawl_3"], 150),
    "cat": (["cat_0", "cat_1", "cat_2", "cat_3", "cat_4"], 74),
    "thug": (["thug"], 120),
    "thug_mad": (["thug_mad"], 120),
    "carts": (["carts_0", "carts_1", "carts_2"], 140),
    "mycart": (["mycart"], 140),
    "food": ([f"food_{i}" for i in range(8)], 130),
    "goods": ([f"goods_{i}" for i in range(8)], 34),
    "umbrellas": ([f"umbrella_{i}" for i in range(6)], 84),
    "pack": ([f"pack_{i}" for i in range(8)], 110),
    "rooftop": ([f"rooftop_{i}" for i in range(6)], 110),
    "bowls": (["bowl", "tray", "boxes", "bowl_broken", "stool", "wok"], 70),
}
# Heads enlarged from a sheet: (sheet, which figure, left, top, right, bottom as fractions of it, height in texels).
FACES = {
    "face_clerk": ("folk_side", 2, 0.0, 0.0, 0.62, 0.26, 96),
    "face_gangster": ("carts", 1, 0.17, 0.0, 0.43, 0.36, 96),
    "face_drunk": ("carts", 2, 0.06, 0.0, 0.36, 0.4, 96),
    "face_granny": ("carts", 0, 0.02, 0.67, 0.235, 0.86, 96),
}
# How dark a shade of grey still counts as paper, for sheets painted with a pale cast shadow.
HALO: dict[str, float] = {"cat": 0.8, "carts": 0.7, "mycart": 0.7, "pack": 0.75, "bowls": 0.75, "umbrellas": 0.66, "food": 0.8, "goods": 0.75, "thug": 0.6, "thug_mad": 0.6}
# The part of a picture that is kept, as fractions of its height.
KEEP: dict[str, tuple[float, float]] = {"thug": (0.0, 0.625), "thug_mad": (0.0, 0.63)}
ROWS = {"food": 2, "goods": 2, "umbrellas": 2, "pack": 2}
WIDE = 1024
# The paintings are night all the way down; this opens the shadows so figures read on them.
LIFT = 0.66


def split(sheet: Image.Image, count: int, rows: int) -> list[Image.Image]:
    solid = np.asarray(sheet)[..., 3] > 0
    reach = max(3, sheet.width // 160)
    marks, found = ndimage.label(ndimage.binary_dilation(solid, iterations=reach))
    sizes = ndimage.sum(solid, marks, range(1, found + 1))
    kept = sorted(np.argsort(sizes)[::-1][:count] + 1)
    boxes = ndimage.find_objects(marks)
    order = sorted(kept, key=lambda i: (int((boxes[i - 1][0].start + boxes[i - 1][0].stop) / 2 * rows / sheet.height), boxes[i - 1][1].start))
    out = []
    for index in order:
        pixels = np.array(sheet)
        pixels[..., 3][marks != index] = 0
        figure = Image.fromarray(pixels, "RGBA")
        out.append(figure.crop(figure.getbbox()))
    return out


def main() -> None:
    art, jobs = Path(sys.argv[1]), json.loads(Path(sys.argv[2]).read_text(encoding="utf8"))
    OUT.mkdir(parents=True, exist_ok=True)
    pieces: dict[str, Image.Image] = {}
    for sheet, (names, tall) in SHEETS.items():
        if not (art / f"{sheet}.png").exists():
            print("missing", sheet)
            continue
        source = Image.open(art / f"{sheet}.png")
        if sheet in KEEP:
            top, bottom = KEEP[sheet]
            source = source.crop((0, int(source.height * top), source.width, int(source.height * bottom)))
        figures = split(cut(source, HALO.get(sheet, 0.0)), len(names), ROWS.get(sheet, 1))
        if len(figures) != len(names):
            raise SystemExit(f"{sheet}: {len(figures)} figures for {len(names)} names")
        scale = tall / max(figure.height for figure in figures)
        for name, figure in zip(names, figures):
            pieces[name] = shrink(figure, max(4, round(figure.height * scale)))
        for name, (owner, index, left, top, right, bottom, height) in FACES.items():
            if owner == sheet:
                wide, high = figures[index].size
                head = figures[index].crop((int(left * wide), int(top * high), int(right * wide), int(bottom * high)))
                pieces[name] = shrink(head, height)
    x = y = shelf = 0
    cells: dict[str, list[int]] = {}
    for name in sorted(pieces, key=lambda n: -pieces[n].height):
        piece = pieces[name]
        if x + piece.width + 2 > WIDE:
            x, y, shelf = 0, y + shelf + 2, 0
        cells[name] = [x, y, piece.width, piece.height]
        x, shelf = x + piece.width + 2, max(shelf, piece.height)
    atlas = Image.new("RGBA", (WIDE, y + shelf))
    for name, (left, top, _, _) in cells.items():
        atlas.paste(pieces[name], (left, top))
    atlas.save(OUT / "sprites.webp", lossless=True, method=6)
    (OUT / "sprites.json").write_text(json.dumps(dict(sorted(cells.items())), separators=(",", ":")) + "\n", encoding="utf8", newline="\n")
    for name, extent in BACKDROPS.items():
        if not (art / f"{name}.png").exists():
            print("missing", name)
            continue
        picture = Image.open(art / f"{name}.png").convert("RGB")
        tall = picture.width * extent[1] // extent[0]
        top = max(0, (picture.height - tall) // 2)
        small = picture.crop((0, top, picture.width, min(picture.height, top + tall))).resize(extent, Image.LANCZOS)
        small.point([round(255 * (value / 255) ** LIFT) for value in range(256)] * 3).save(OUT / f"{name}.webp", quality=90, method=6)
    kept = {j["name"]: {"prompt": j["prompt"], "seed": j["seed"], "reference": [Path(p).name for p in j.get("refs", [])]} for j in jobs if j["name"] in SHEETS or j["name"] in BACKDROPS}
    (OUT / "provenance.json").write_text(json.dumps({"model": "Qwen-Image", "tool": "tools/art/qwen.py, tools/art/pack_nightmarket.py", "pictures": kept}, ensure_ascii=False, indent=1) + "\n", encoding="utf8", newline="\n")
    print(len(cells), "sprites", atlas.size, sum(p.stat().st_size for p in OUT.glob("*.webp")) // 1024, "KB")


if __name__ == "__main__":
    main()
