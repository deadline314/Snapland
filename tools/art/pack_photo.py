"""Pack the sticker machines' art and the rides' painted boards.

    python tools/art/pack_photo.py D:/Cache/snapland/ui2/qw [name ...]

Masters named st_* are sheets of sixteen stamps on flat green: the green goes and
every stamp is centred in its own cell. bg_* are booth backdrops, stage_* the
three small photo corners on the island, boards_* and
sets are painted panels; those are only scaled.
"""
from __future__ import annotations

from pathlib import Path
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
PHOTO, RIDES = ROOT / "assets/ui/photo", ROOT / "assets/world/rides"
GRID, CELL, ROOM = 4, 160, 147
# One painted pixel is three real ones, whatever the sheet came with.
BLOCK = 3
# Sheets with a hole right through a stamp. Elsewhere shut-in green is paint.
HOLED = {"st_sea"}


def keyed(picture: Image.Image, holed: bool = False) -> np.ndarray:
    """RGBA without the flat green, green light on the edges taken out too."""
    art = np.asarray(picture.convert("RGB"), np.float32)
    rim = np.concatenate([art[:6].reshape(-1, 3), art[-6:].reshape(-1, 3), art[:, :6].reshape(-1, 3), art[:, -6:].reshape(-1, 3)])
    back = np.median(rim, axis=0)
    near = np.abs(art - back).max(axis=2) < 46
    labels, count = ndimage.label(near)
    edge = np.unique(np.concatenate([labels[0], labels[-1], labels[:, 0], labels[:, -1]]))
    outside = np.isin(labels, edge[edge > 0])
    if holed:
        holes, count = ndimage.label(np.abs(art - back).max(axis=2) < 20)
        sizes = ndimage.sum_labels(np.ones_like(holes), holes, np.arange(count + 1))
        sizes[0] = 0
        outside |= ndimage.binary_dilation(np.isin(holes, np.flatnonzero(sizes > 400)), iterations=3)
    solid = ndimage.binary_erosion(~outside, iterations=2)
    spill = ndimage.binary_dilation(outside, iterations=5) & solid
    art[..., 1] = np.where(spill, np.minimum(art[..., 1], np.maximum(art[..., 0], art[..., 2])), art[..., 1])
    return np.dstack([art, solid * 255.0]).astype(np.uint8)


def stamps(name: str, picture: Image.Image) -> Image.Image:
    layer = keyed(picture, name in HOLED)
    solid = layer[..., 3] > 0
    parts, count = ndimage.label(ndimage.binary_dilation(solid, iterations=3))
    sizes = ndimage.sum_labels(solid, parts, np.arange(count + 1))
    side = picture.width / GRID
    cells: dict[tuple[int, int], list[int]] = {}
    for index in range(1, count + 1):
        if sizes[index] < 150:
            continue
        y, x = ndimage.center_of_mass(parts == index)
        cells.setdefault((min(GRID - 1, int(y / side)), min(GRID - 1, int(x / side))), []).append(index)
    missing = [(row, column) for row in range(GRID) for column in range(GRID) if (row, column) not in cells]
    if missing:
        raise SystemExit(f"{name}: nothing in cells {missing}")
    sheet = Image.new("RGBA", (CELL * GRID, CELL * GRID))
    for (row, column), found in cells.items():
        mask = np.isin(parts, found) & solid
        rows, columns = np.where(mask)
        own = layer.copy()
        own[~mask] = 0
        stamp = Image.fromarray(own).crop((columns.min(), rows.min(), columns.max() + 1, rows.max() + 1))
        factor = ROOM / max(stamp.size)
        small = (round(stamp.width * factor / BLOCK), round(stamp.height * factor / BLOCK))
        dots = np.asarray(stamp.convert("RGBa").resize(small, Image.Resampling.BOX).convert("RGBA")).copy()
        dots[..., 3] = np.where(dots[..., 3] > 120, 255, 0)
        stamp = Image.fromarray(dots).resize((small[0] * BLOCK, small[1] * BLOCK), Image.Resampling.NEAREST)
        sheet.paste(stamp, (column * CELL + (CELL - stamp.width) // 2, row * CELL + (CELL - stamp.height) // 2))
    return sheet


def main() -> int:
    masters = Path(sys.argv[1])
    for name in sys.argv[2:] or [path.stem for path in sorted(masters.glob("*.png"))]:
        source = masters / f"{name}.png"
        if not name.startswith(("st_", "bg_", "stage_", "boards_", "sets")) or source.stat().st_size == 0:
            continue
        picture = Image.open(source)
        if name.startswith("st_"):
            target, made = PHOTO / f"{name}.webp", stamps(name, picture)
        elif name.startswith("bg_"):
            target, made = PHOTO / f"{name}.webp", picture.convert("RGB").resize((640, 800), Image.Resampling.LANCZOS)
        elif name.startswith("stage_"):
            target, made = PHOTO / f"{name}.webp", picture.convert("RGB")
        else:
            target = RIDES / ("film_sets.webp" if name == "sets" else f"{name}.webp")
            made = picture.convert("RGB")
        target.parent.mkdir(parents=True, exist_ok=True)
        made.save(target, quality=90, method=6)
        print(target.relative_to(ROOT), made.size, target.stat().st_size // 1024, "KB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
