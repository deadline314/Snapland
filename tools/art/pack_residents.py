"""Cut the residents' painted sheets apart and pack one small sheet per person.

    python tools/art/pack_residents.py D:/Cache/snapland/story/art [person ...]
    python tools/art/pack_residents.py --tidy [person ...]     only cleans the packed sheets

Each master <r_person>.png shows one person four times in a row on a flat
backdrop: three moments of their work, then standing and looking up. Their faces
for the dialogue are cut by portraits.py. Writes assets/characters/residents/<person>.webp and
their "cells" in game/data/residents.json: x, y, width, height and the middle of the
soles, all in pixels; soles stand on the lower edge.
"""
from __future__ import annotations

import json
from pathlib import Path
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
TABLE = ROOT / "game/data/residents.json"
SOURCES = ROOT / "assets/characters/residents/provenance.json"
TARGET = ROOT / "assets/characters/residents"
GAP, COLOURS = 3, 72
# Paint below this value is outline; above it the curve opens the middle tones.
INK, LIFT = 0.14, 0.66


def lift(picture: Image.Image, tolerance: int = 24, trim: int = 2, glow: bool = False, shadow: bool = True) -> np.ndarray:
    """RGBA of the picture with its flat backdrop gone, soft shadows on it included.

    White shoes look like a painted shadow; a sheet without shadows says so."""
    art = np.asarray(picture.convert("RGB"), np.float32)
    rim = np.concatenate([art[:8].reshape(-1, 3), art[:, :8].reshape(-1, 3), art[:, -8:].reshape(-1, 3)])
    backdrop = np.median(rim, axis=0)
    grey = np.ptp(art, axis=2) < 26
    off = np.abs(art - backdrop).max(axis=2)
    # White hair is brighter than the backdrop; nothing of the backdrop is.
    near = (off < tolerance) & (art.mean(axis=2) < backdrop.mean() + 9)
    # A painted ground shadow is the backdrop, only darker, and never as dark as the outline.
    shade = grey & (art.mean(axis=2) > backdrop.mean() * 0.62) & (art.mean(axis=2) <= backdrop.mean() + tolerance)
    labels, count = ndimage.label(near)
    sizes = ndimage.sum_labels(near, labels, np.arange(count + 1))
    outside = np.unique(np.concatenate([labels[0], labels[-1], labels[:, 0], labels[:, -1]]))
    # A gap between arm and body is flat backdrop; grey cloth only comes close to it.
    drift = ndimage.mean(off, labels, np.arange(count + 1))
    clear = np.isin(labels, [index for index in range(1, count + 1) if index in set(outside) or (sizes[index] > 160 and drift[index] < 7)])
    rows = np.arange(art.shape[0])[:, None] > art.shape[0] * 0.72
    reached = ndimage.binary_propagation(clear, mask=clear | (shade & rows)) if shadow else clear
    if glow:  # sparks and dust: whatever pales into the backdrop goes, down to the bright core
        pale = (art.min(axis=2) > backdrop.min() - 14) & (art.min(axis=2) < 251)
        reached = ndimage.binary_propagation(reached, mask=reached | pale)
    # The outermost pixels are half backdrop.
    solid = ndimage.binary_erosion(~reached, iterations=trim) if trim else ~reached
    return np.dstack([art, solid * 255.0]).astype(np.uint8)


def figures(layer: np.ndarray, wanted: int, crumbs: int = 60) -> list[np.ndarray]:
    """The people from left to right, each on their own full-size layer."""
    solid = layer[..., 3] > 0
    parts, count = ndimage.label(ndimage.binary_dilation(solid, iterations=2))
    sizes = ndimage.sum_labels(solid, parts, np.arange(count + 1))
    bodies = sorted(np.argsort(sizes[1:])[::-1][:wanted] + 1, key=lambda index: np.where(parts == index)[1].mean())
    if len(bodies) < wanted or sizes[bodies].min() < sizes[bodies].max() * 0.3:
        raise SystemExit(f"expected {wanted} separate figures, sizes {np.sort(sizes)[::-1][:6]}")
    centres = [np.where(parts == index)[1].mean() for index in bodies]
    found = [np.zeros_like(layer) for _ in bodies]
    for index in range(1, count + 1):
        if sizes[index] < crumbs:
            continue
        # Loose bits (smoke, a spark, a bee) go with the nearest person.
        home = bodies.index(index) if index in bodies else int(np.argmin([abs(np.where(parts == index)[1].mean() - x) for x in centres]))
        mask = (parts == index) & solid
        found[home][mask] = layer[mask]
    return found


def tidy(art: np.ndarray, fringe: bool = False) -> np.ndarray:
    """Single pale pixels on the outline are left of the backdrop: they take the colour beside them.

    With fringe, so does every greyish pixel of the outline ("fringe" in the sources)."""
    solid = art[..., 3] > 0
    rim = solid & ndimage.binary_dilation(~solid, np.ones((3, 3)))
    pale = solid & (art[..., :3].min(axis=2) > 150)
    spots, count = ndimage.label(pale, np.ones((3, 3)))
    size = ndimage.sum_labels(np.ones_like(spots), spots, np.arange(count + 1))
    left = pale & (size[spots] < 6) & np.isin(spots, np.unique(spots[rim]))
    if fringe:
        left |= rim & (art[..., :3].min(axis=2) > 88) & (np.ptp(art[..., :3].astype(int), axis=2) < 70)
    near = ndimage.distance_transform_edt(~(solid & ~pale & ~left), return_distances=False, return_indices=True)
    out = art.copy()
    out[left, :3] = art[near[0][left], near[1][left], :3]
    return out


def light(layer: np.ndarray) -> np.ndarray:
    """Lifts work clothes off the dark ground; the outline keeps its ink."""
    art = layer[..., :3].astype(np.float32) / 255
    value = art.max(axis=2, keepdims=True)
    raised = np.where(value > INK, INK + (1 - INK) * ((value - INK).clip(0) / (1 - INK)) ** LIFT, value)
    return np.dstack([(art * raised / value.clip(1e-3) * 255).clip(0, 255), layer[..., 3]]).astype(np.uint8)


def shrink(layer: np.ndarray, factor: float) -> Image.Image:
    rows, columns = np.where(layer[..., 3] > 0)
    whole = Image.fromarray(layer).crop((columns.min(), rows.min(), columns.max() + 1, rows.max() + 1))
    size = (max(1, round(whole.width * factor)), max(1, round(whole.height * factor)))
    small = np.asarray(whole.convert("RGBa").resize(size, Image.Resampling.BOX).convert("RGBA")).copy()
    small[..., 3] = np.where(small[..., 3] > 118, 255, 0)
    small[small[..., 3] == 0] = 0
    return Image.fromarray(small)


def sole(cell: Image.Image) -> float:
    """Middle of what touches the ground."""
    solid = np.asarray(cell)[..., 3] > 0
    columns = np.where(solid[int(solid.shape[0] * 0.95):].any(axis=0))[0]
    return round(float(columns.min() + columns.max() + 1) / 2, 1)


def pack(person: str, entry: dict, source: dict, masters: Path, density: float) -> dict:
    layer = lift(Image.open(masters / f"{source['picture']}.png"), source.get("tolerance", 24), source.get("trim", 2), source.get("glow", False), source.get("shadow", True))
    names = source.get("order", ["a", "b", "c", "look"])
    people = dict(zip(names, figures(layer, len(names), source.get("crumbs", 60))))
    tall = np.ptp(np.where(people["look"][..., 3] > 0)[0]) + 1
    factor = entry["height"] * density / tall
    cells = {name: shrink(light(art), factor) for name, art in people.items()}
    width = sum(cell.width + GAP for cell in cells.values()) + GAP
    sheet = Image.new("RGBA", (width, max(cell.height for cell in cells.values()) + GAP * 2))
    regions, x = {}, GAP
    for name, cell in cells.items():
        top = sheet.height - GAP - cell.height
        sheet.paste(cell, (x, top))
        regions[name] = [x, top, cell.width, cell.height] + [sole(cell)]
        x += cell.width + GAP
    alpha = np.asarray(sheet)[..., 3]
    flat = np.asarray(sheet.convert("RGB").quantize(COLOURS, Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB"))
    out = np.dstack([flat, alpha])
    out[alpha == 0] = 0
    path = TARGET / f"{person}.webp"
    if not source.get("glow"):
        out = tidy(out, source.get("fringe", False))
    Image.fromarray(out).save(path, lossless=True, quality=100, method=6)
    print(person, sheet.size, path.stat().st_size // 1024, "KB")
    return regions


def main() -> int:
    if sys.argv[1] == "--tidy":
        sources = json.loads(SOURCES.read_text(encoding="utf-8"))["people"]
        for person in sys.argv[2:] or [name for name in sources if not sources[name].get("glow")]:
            path = TARGET / f"{person}.webp"
            Image.fromarray(tidy(np.asarray(Image.open(path).convert("RGBA")), sources[person].get("fringe", False))).save(path, lossless=True, quality=100, method=6)
        return 0
    masters = Path(sys.argv[1])
    table = json.loads(TABLE.read_text(encoding="utf-8"))
    sources = json.loads(SOURCES.read_text(encoding="utf-8"))["people"]
    for person in sys.argv[2:] or list(sources):
        table["people"][person]["cells"] = pack(person, table["people"][person], sources[person], masters, table["pixels_per_metre"])
    lines = ['{', f' "schema_version": {table["schema_version"]},', f' "pixels_per_metre": {table["pixels_per_metre"]},', ' "people": {']
    rows = [f'  {json.dumps(key)}: {json.dumps(value, ensure_ascii=False)}' for key, value in table["people"].items()]
    lines += [",\n".join(rows), ' },', ' "posts": [', ",\n".join("  " + json.dumps(post, ensure_ascii=False) for post in table["posts"]), ' ]', '}']
    TABLE.write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
