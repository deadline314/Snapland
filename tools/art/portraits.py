#!/usr/bin/env python3
"""Cuts portraits out of the painted masters.

    python tools/art/portraits.py [id ...]      everything, or only the ones named

Creatures: every tools/art/creatures/<id>.json with a "bust" ({"box": [x, y, side]}
in master pixels) gives assets/combat/portraits/<id>.webp, 512 x 512, facing right.
People: tools/art/people.json gives assets/characters/portraits/<id>_<mood>.webp,
384 x 384, and portraits.json. Two people may share one master ("picture"). Hard alpha, no background, made for nearest sampling.
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_sheet import ROOT, Sheet, compact, inside  # noqa: E402

HERE = Path(__file__).resolve().parent
CREATURES, PEOPLE = ROOT / "assets/combat/portraits", ROOT / "assets/characters/portraits"


def crop(picture: np.ndarray, box: list, side: int, hair: bool = False, keep: list = ()) -> Image.Image:
    x, y, size = box
    part = Image.fromarray(picture).crop((x, y, x + size, y + size)).resize((side, side), Image.Resampling.NEAREST)
    data = np.array(part)
    data[..., 3] = (data[..., 3] > 127) * 255
    if hair:  # crumbs of paper caught between strands, eaten from the outline inwards
        paper = np.median(picture[:12, :, :3].reshape(-1, 3), axis=0)
        crumb = np.abs(data[..., :3].astype(int) - paper).max(axis=2) < 34
        crumb &= np.ptp(data[..., :3].astype(int), axis=2) < 22
        if keep:  # eyes and glasses are never paper
            solid = Image.fromarray(inside(keep, picture.shape[:2]))
            crumb &= ~np.array(solid.crop((x, y, x + size, y + size)).resize((side, side), Image.Resampling.NEAREST))
        for _ in range(4):
            open_air = ndimage.binary_dilation(data[..., 3] == 0, np.ones((3, 3)))
            data[crumb & open_air, 3] = 0
        edge = ndimage.binary_dilation(data[..., 3] == 0, np.ones((3, 3)), iterations=7)
        crumbs, count = ndimage.label(crumb & (data[..., 3] > 0))
        for number in range(1, count + 1):
            spot = crumbs == number
            if spot.sum() < 40 and edge[spot].all():
                data[spot, 3] = 0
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


def save(image: Image.Image, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    image.save(path, lossless=True, quality=100, method=6)
    print(path.relative_to(ROOT).as_posix())


def main() -> int:
    wanted = set(sys.argv[1:])
    for path in sorted((HERE / "creatures").glob("*.json")):
        creature = json.loads(path.read_text(encoding="utf-8"))
        if "bust" in creature and (not wanted or creature["id"] in wanted):
            name = creature["bust"].get("picture", creature["master"])
            save(crop(Sheet._picture(name, creature["pictures"][name]), creature["bust"]["box"], 512), CREATURES / f"{creature['id']}.webp")
    if (HERE / "people.json").is_file():
        people = json.loads((HERE / "people.json").read_text(encoding="utf-8"))
        listing = {}
        for person, info in people.items():
            for mood, art in info["moods"].items():
                if wanted and person not in wanted:
                    continue
                face = crop(Sheet._picture("people/" + art.get("picture", f"{person}_{mood}"), {**info.get("cut", {}), **art}), art.get("box", info["box"]), 384, hair=True, keep=art.get("keep", []))
                save(fewer(face, art["colours"]) if "colours" in art else face, PEOPLE / f"{person}_{mood}.webp")
            listing[person] = {"name": info["name"], "moods": {mood: f"{person}_{mood}.webp" for mood in info["moods"]}}
        (PEOPLE / "portraits.json").write_text(compact({"size": 384, "faces": "right", "people": listing}), encoding="utf-8", newline="\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
