"""Turn the painted arena pictures into the files the fights load.

    python tools/art/pack_arenas.py <pictures> [jobs.json]

Without a job list only the backdrops are packed again.

Backdrops are photographs of the island's own districts at night, taken with

    python tools/run_native_capture.py res://game/tests/arena_photo.tscn --out <pictures>

so a fight always stands in front of the place it started in; take them again
when a district is rebuilt. Prop sheets are painted: they are cut into four
transparent cells, and the practice dummy becomes a one row sprite sheet.
"""

import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
SETS = ROOT / "assets/combat/sets"
WIDE = 1024
PROP_TALL = 192
## Props with paper-white surfaces of their own, which must not be cut open.
CLOSED = {"pr_candy": (0, 2, 3), "pr_circus": (0, 1, 3), "pr_hotel": (2, 3), "pr_garden": (0, 2)}


def cut(picture: Image.Image, holes: bool = True, tolerance: float = 30.0) -> Image.Image:
    """Clears the flat background reachable from the picture's edge, plus large
    enclosed holes of exactly that colour (between legs, under a frame)."""
    rgb = np.asarray(picture.convert("RGB")).astype(float)
    border = np.concatenate([rgb[:6].reshape(-1, 3), rgb[-6:].reshape(-1, 3), rgb[:, :6].reshape(-1, 3), rgb[:, -6:].reshape(-1, 3)])
    ground = np.median(border, axis=0)
    off = np.linalg.norm(rgb - ground, axis=2)
    flat = off < tolerance
    labels, _ = ndimage.label(flat)
    edge = np.unique(np.concatenate([labels[0], labels[-1], labels[:, 0], labels[:, -1]]))
    outside = np.isin(labels, edge[edge > 0])
    if holes:
        tight, count = ndimage.label(off < tolerance * 0.5)
        sizes = ndimage.sum(np.ones_like(tight), tight, np.arange(1, count + 1))
        outside |= np.isin(tight, np.flatnonzero(sizes > 200) + 1)
    else:
        outside = ~ndimage.binary_fill_holes(~outside)
    # The painter lays a pale shadow under everything; the arena draws its own.
    pale = (rgb.min(axis=2) > 150) & (np.ptp(rgb, axis=2) < 26)
    rows = np.flatnonzero((~outside).sum(axis=1) > 3)
    low = np.zeros_like(outside)
    low[int(rows[-1] - (rows[-1] - rows[0]) * 0.09):] = True
    outside |= ndimage.binary_propagation(outside, mask=outside | (pale & low))
    solid = ndimage.binary_erosion(~outside, iterations=1)
    alpha = Image.fromarray((solid * 255).astype(np.uint8))
    result = picture.convert("RGBA")
    result.putalpha(alpha)
    return result


def props(picture: Image.Image, name: str) -> None:
    image, closed = cut(picture), cut(picture, holes=False)
    alpha = np.asarray(image)[:, :, 3] > 0
    # Bits of one prop sit close together; the wide gaps separate the four.
    blobs, count = ndimage.label(ndimage.binary_dilation(alpha, iterations=9))
    boxes = []
    for index, where in enumerate(ndimage.find_objects(blobs), 1):
        area = int((alpha[where] & (blobs[where] == index)).sum())
        if area > 2500:
            boxes.append([area, where[1].start, where[0].start, where[1].stop, where[0].stop, index])
    boxes = sorted(sorted(boxes, reverse=True)[:4], key=lambda box: box[1])
    if len(boxes) != 4:
        raise SystemExit(f"{name}: found {len(boxes)} props, expected 4")
    pieces = []
    for place, (_, x0, y0, x1, y1, index) in enumerate(boxes):
        piece = np.asarray((closed if place in CLOSED.get(name, ()) else image).crop((x0, y0, x1, y1))).copy()
        piece[blobs[y0:y1, x0:x1] != index] = 0
        part = Image.fromarray(piece)
        part = part.crop(part.getbbox())
        tall = PROP_TALL
        pieces.append(shrink(part, (max(8, round(part.width * tall / part.height)), tall)))
    wide = sum(piece.width + 8 for piece in pieces) + 8
    sheet = Image.new("RGBA", (wide, PROP_TALL + 8))
    cells, x = [], 8
    for piece in pieces:
        sheet.alpha_composite(piece, (x, 4))
        cells.append([x, 4, piece.width, piece.height])
        x += piece.width + 8
    sheet.save(SETS / f"{name}.webp", lossless=True)
    (SETS / f"{name}.json").write_text(json.dumps({"cells": cells}) + "\n", encoding="utf-8", newline="\n")


def shrink(picture: Image.Image, size: tuple[int, int]) -> Image.Image:
    """Area averaging with a hard edge, so a card keeps a drawn outline."""
    small = picture.convert("RGBa").resize(size, Image.Resampling.BOX).convert("RGBA")
    red, green, blue, alpha = small.split()
    return Image.merge("RGBA", (red, green, blue, alpha.point(lambda value: 255 if value > 110 else 0)))


def dummy(picture: Image.Image) -> None:
    """Three leaning poses from one drawing: it stands, rocks back, settles."""
    body = cut(picture)
    body = body.crop(body.getbbox())
    # A red cross is a protected emblem: repaint the target in hazard yellow.
    skin = np.asarray(body).astype(float)
    red = (skin[:, :, 0] > skin[:, :, 1] * 1.9) & (skin[:, :, 0] > skin[:, :, 2] * 1.7) & (skin[:, :, 0] > 90)
    skin[red] = np.stack([skin[red][:, 0] * 0.98, skin[red][:, 0] * 0.62, skin[red][:, 0] * 0.12, skin[red][:, 3]], axis=1)
    body = Image.fromarray(skin.astype(np.uint8), "RGBA")
    body = shrink(body, (round(body.width * 182 / body.height), 182))
    cell, feet = (256, 224), (128, 212)
    sheet = Image.new("RGBA", (cell[0] * 4, cell[1]))
    for column, lean in enumerate([0, -7, -17, 6]):
        frame = Image.new("RGBA", cell)
        frame.alpha_composite(body, (feet[0] - body.width // 2, feet[1] - body.height))
        frame = frame.rotate(lean, Image.Resampling.NEAREST, center=feet)
        sheet.alpha_composite(frame, (column * cell[0], 0))
    folder = ROOT / "assets/combat"
    sheet.save(folder / "dummy.webp", lossless=True)
    poses = {"idle": [0], "move": [0], "telegraph": [3], "attack": [1], "attack2": [1], "hurt": [2, 1], "stagger": [1, 3], "down": [2], "launch": [2]}
    row = {"id": "dummy", "cell": list(cell), "columns": 4, "feet": list(feet), "pixels_per_metre": 96, "faces": "left", "poses": poses, "height_m": 1.9}
    (folder / "dummy.json").write_text(json.dumps(row) + "\n", encoding="utf-8", newline="\n")


def main() -> int:
    pictures = Path(sys.argv[1])
    jobs = json.loads(Path(sys.argv[2]).read_text(encoding="utf-8")) if len(sys.argv) > 2 else []
    SETS.mkdir(parents=True, exist_ok=True)
    # Pictures packed on an earlier run keep their record.
    ledger = SETS / "provenance.json"
    made = json.loads(ledger.read_text(encoding="utf-8"))["pictures"] if ledger.is_file() else {}
    for source in sorted(pictures.glob("*.png")):
        if not (ROOT / "game/combat/data/arenas.gd").read_text(encoding="utf-8").count(f'"bg_{source.stem}"'):
            continue
        view = Image.open(source).convert("RGB")
        view.resize((WIDE, round(view.height * WIDE / view.width)), Image.Resampling.LANCZOS).save(SETS / f"bg_{source.stem}.webp", quality=88, method=6)
        print(f"packed bg_{source.stem}")
    for job in jobs:
        name = job["name"]
        if name.startswith("bg_"):
            continue
        source = pictures / f"{name}.png"
        if not source.is_file():
            print(f"waiting for {name}")
            continue
        picture = Image.open(source).convert("RGB")
        if name.startswith("pr_"):
            props(picture, name)
        elif name == "dummy":
            dummy(picture)
        else:
            tall = round(picture.height * WIDE / picture.width)
            picture.resize((WIDE, tall), Image.Resampling.LANCZOS).save(SETS / f"{name}.webp", quality=88, method=6)
        made[name] = {"prompt": job["prompt"], "seed": job["seed"]}
        print(f"packed {name}")
    record = {"model": "Qwen Image 2.1 (local)", "tool": "tools/art/pack_arenas.py", "backdrops": "photographed in the game, game/tests/arena_photo.tscn", "pictures": made}
    ledger.write_text(json.dumps(record, ensure_ascii=False, indent=1) + "\n", encoding="utf-8", newline="\n")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
