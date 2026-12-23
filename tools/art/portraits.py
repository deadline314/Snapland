#!/usr/bin/env python3
"""Makes the portraits from the painted masters.

    python tools/art/portraits.py [id ...]      everything, or only the ones named
    python tools/art/portraits.py --take DIR    first reads new paintings, DIR/<id>_<mood>.png

Creatures: every tools/art/creatures/<id>.json with a "bust" ({"box": [x, y, side]}
in master pixels) gives assets/combat/portraits/<id>.webp, 512 x 512, facing right.
People: tools/art/people.json names everybody, their moods and the pose of each.
qwen.py paints them from the person's own figure in the park, straight onto a
transparent background, so nothing is ever cut out. --take keeps one sample for
each painted square (tools/art/people/<id>_<mood>.webp, 128 x 128); the game gets
the same squares three times as large, 384 x 384, and portraits.json.
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_sheet import ROOT, Sheet, compact  # noqa: E402

HERE = Path(__file__).resolve().parent
GRID = 128
MASTERS = HERE / "people"
CREATURES, PEOPLE = ROOT / "assets/combat/portraits", ROOT / "assets/characters/portraits"


def crop(picture: np.ndarray, box: list, side: int) -> Image.Image:
    x, y, size = box
    part = Image.fromarray(picture).crop((x, y, x + size, y + size)).resize((side, side), Image.Resampling.NEAREST)
    data = np.array(part)
    data[..., 3] = (data[..., 3] > 127) * 255
    # Specks the crop cut loose from the figure.
    pieces, count = ndimage.label(data[..., 3] > 0)
    size = ndimage.sum_labels(np.ones_like(pieces), pieces, np.arange(count + 1))
    data[(size[pieces] < side * side * 0.0006) & (pieces > 0)] = 0
    data[data[..., 3] == 0] = 0
    return Image.fromarray(data)


def fewer(image: Image.Image, colours: int) -> Image.Image:
    """The same picture in a small palette, about half the bytes."""
    data = np.array(image)
    data[..., :3] = np.asarray(image.convert("RGB").quantize(colours, Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB"))
    data[data[..., 3] == 0] = 0
    return Image.fromarray(data)


def take(path: Path) -> Image.Image:
    """One sample for every square of the painting, standing on the lower edge."""
    picture = Image.open(path).convert("RGBA")
    step = picture.width / GRID
    data = np.array(picture).astype(float)
    at = ((np.arange(GRID) + 0.5) * step).astype(int)
    near = [data[np.ix_(at + y, at + x)] for y in (-1, 0, 1) for x in (-1, 0, 1)]
    cells = np.median(near, axis=0).round().astype(np.uint8)
    cells[..., 3] = (cells[..., 3] > 127) * 255
    pieces, count = ndimage.label(cells[..., 3] > 0, np.ones((3, 3)))
    size = ndimage.sum_labels(np.ones_like(pieces), pieces, np.arange(count + 1))
    cells[(size[pieces] < 40) & (pieces > 0)] = 0
    # Single light squares on the outline are left over from the figure in the park.
    light = (cells[..., :3].min(axis=2) > 165) & (cells[..., 3] > 0)
    rim = ndimage.binary_dilation(cells[..., 3] == 0, np.ones((3, 3)))
    spots, count = ndimage.label(light, np.ones((3, 3)))
    size = ndimage.sum_labels(np.ones_like(spots), spots, np.arange(count + 1))
    cells[(size[spots] < 5) & light & rim] = 0
    # The lowest rows are often half painted: cut where the figure has its full width.
    wide = (cells[..., 3] > 0).sum(axis=1)
    last = int(np.nonzero(wide)[0].max())
    while wide[last] < 0.93 * wide[last - 6:last - 1].mean():
        last -= 1
    cells[last + 1:] = 0
    rows, columns = np.nonzero(cells[..., 3])
    figure = fewer(Image.fromarray(cells[rows.min():rows.max() + 1, columns.min():columns.max() + 1]), 64)
    whole = Image.new("RGBA", (GRID, GRID))
    whole.paste(figure, ((GRID - figure.width) // 2, GRID - figure.height))
    return whole


def save(image: Image.Image, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    image.save(path, lossless=True, quality=100, method=6)
    print(path.relative_to(ROOT).as_posix())


def main() -> int:
    words = sys.argv[1:]
    if words[:1] == ["--take"]:
        fresh = sorted(Path(words[1]).glob("*_*.png"))
        for path in fresh:
            save(take(path), MASTERS / f"{path.stem}.webp")
        words = sorted({path.stem.split("_")[0] for path in fresh})
    wanted = set(words)
    for path in sorted((HERE / "creatures").glob("*.json")):
        creature = json.loads(path.read_text(encoding="utf-8"))
        if "bust" in creature and (not wanted or creature["id"] in wanted):
            name = creature["bust"].get("picture", creature["master"])
            save(crop(Sheet._picture(name, creature["pictures"][name]), creature["bust"]["box"], 512), CREATURES / f"{creature['id']}.webp")
    if (HERE / "people.json").is_file():
        people = json.loads((HERE / "people.json").read_text(encoding="utf-8"))
        listing = {}
        for person, info in people.items():
            for mood in info["moods"]:
                if wanted and person not in wanted:
                    continue
                small = Image.open(MASTERS / f"{person}_{mood}.webp").convert("RGBA")
                save(small.resize((GRID * 3, GRID * 3), Image.Resampling.NEAREST), PEOPLE / f"{person}_{mood}.webp")
            listing[person] = {"name": info["name"], "moods": {mood: f"{person}_{mood}.webp" for mood in info["moods"]}}
        (PEOPLE / "portraits.json").write_text(compact({"size": 384, "faces": "right", "people": listing}), encoding="utf-8", newline="\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
