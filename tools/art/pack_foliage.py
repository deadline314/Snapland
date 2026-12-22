"""Cut painted plants off their flat backdrop and pack them into one atlas.

    python tools/art/pack_foliage.py D:/Cache/snapland/art

Writes assets/world/wild-foliage.png and wild-foliage-regions.json (x, y, width,
height per plant, base of the plant on the bottom edge).
"""
from __future__ import annotations

import json
from pathlib import Path
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
# Name in the game: (picture, height in pixels).
PLANTS = {"wild_palm": 300, "wild_oak": 300, "wild_pine": 300, "wild_shrub": 170}
GAP = 4


def cut(picture: Image.Image, height: int) -> Image.Image:
    art = np.asarray(picture.convert("RGB"), np.float32)
    edge = np.concatenate([art[:6].reshape(-1, 3), art[-6:].reshape(-1, 3), art[:, :6].reshape(-1, 3), art[:, -6:].reshape(-1, 3)])
    backdrop = np.median(edge, axis=0)
    distance = np.abs(art - backdrop).max(axis=2)
    # Backdrop is whatever matches it: reached from the rim, or a clean hole between branches.
    near = distance < 26
    labels, count = ndimage.label(near)
    sizes = ndimage.sum(near, labels, range(1, count + 1))
    rim = set(np.unique(np.concatenate([labels[0], labels[-1], labels[:, 0], labels[:, -1]]))) - {0}
    clear = np.isin(labels, [index + 1 for index, size in enumerate(sizes) if index + 1 in rim or size > 60])
    solid = ~clear
    parts, count = ndimage.label(ndimage.binary_dilation(solid, iterations=2))
    sizes = ndimage.sum(solid, parts, range(1, count + 1))
    keep = [index + 1 for index, size in enumerate(sizes) if size > sizes.max() * 0.004]
    solid &= np.isin(parts, keep)
    rows, columns = np.where(solid)
    box = (columns.min(), rows.min(), columns.max() + 1, rows.max() + 1)
    layers = np.dstack([art * solid[..., None], solid * 255.0]).astype(np.uint8)
    whole = Image.fromarray(layers, "RGBA").crop(box)
    size = (max(1, round(whole.width * height / whole.height)), height)
    small = np.asarray(whole.convert("RGBa").resize(size, Image.BOX).convert("RGBA")).copy()
    small[..., 3] = np.where(small[..., 3] > 120, 255, 0)
    small[small[..., 3] == 0] = 0
    return Image.fromarray(small, "RGBA")


def main() -> int:
    source = Path(sys.argv[1])
    sprites = {name: cut(Image.open(source / f"{name}.png"), height) for name, height in PLANTS.items() if (source / f"{name}.png").exists()}
    if not sprites:
        print("no plants found in", source)
        return 1
    atlas = Image.new("RGBA", (sum(art.width + GAP for art in sprites.values()) + GAP, max(art.height for art in sprites.values()) + GAP * 2))
    regions = {}
    x = GAP
    for name, art in sprites.items():
        atlas.paste(art, (x, GAP))
        regions[name] = [x, GAP, art.width, art.height]
        x += art.width + GAP
    target = ROOT / "assets/world/wild-foliage.png"
    atlas.save(target, optimize=True)
    (ROOT / "assets/world/wild-foliage-regions.json").write_text(json.dumps(regions, indent=1) + "\n", encoding="utf8")
    print(atlas.size, target.stat().st_size // 1024, "KB", regions)
    return 0


if __name__ == "__main__":
    sys.exit(main())
