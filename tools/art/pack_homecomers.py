"""Pack the people the stickers bring back: one small sheet a look, three sets of clothes.

    python tools/art/pack_homecomers.py D:/Cache/snapland/art/home [look ...]

Each master <look>.png shows one person five times in a row, painted by qwen.py
straight onto a transparent background: a long stride, the passing step, standing,
a pose for a photo and a moment of their own. Writes
assets/characters/homecomers/<look>_<n>.webp (n = 0 as painted, 1 and 2 with other
colours) and the cells in game/data/homecomers.json: x, y, width, height and the
middle of the soles, in pixels; soles stand on the lower edge.
"""
from __future__ import annotations

import colorsys
import json
from pathlib import Path
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).resolve().parent))
from pack_residents import COLOURS, GAP, ROOT, figures, shrink, sole, tidy  # noqa: E402

TABLE = ROOT / "game/data/homecomers.json"
SOURCES = ROOT / "assets/characters/homecomers/provenance.json"
TARGET = ROOT / "assets/characters/homecomers"
NAMES = ["walk", "pass", "look", "pose", "own"]
# Skin, hair, leather and wood keep their colour: hue in degrees.
KEEP = (4.0, 47.0)
TURNS = (0.0, 130.0, 235.0)
# Clothes in a skin tone are told apart by stronger paint: hues and the least saturation.
SKIN_TONED = {"h02": (0.0, 13.0, 0.42), "h03": (10.0, 30.0, 0.8), "h05": (38.0, 47.0, 0.6), "h11": (30.0, 47.0, 0.72), "h21": (35.0, 47.0, 0.7)}
# Hair so red that its shadows look like cloth: nothing red darker than this is turned.
RED_HAIR = {"h05": 0.45, "h12": 0.66, "h19": 0.5}
# A suit paler than skin: hues and the saturation between paper white and a face.
PALE = {"h13": (12.0, 50.0, 0.1, 0.3)}
# Parts of such a sheet that are not the suit (grey hair and hat, a newspaper), as outlines.
NOT_SUIT = {"h13": [
    [(0, 0), (999, 0), (999, 62), (0, 62)],
    [(378, 97), (373, 113), (359, 123), (341, 123), (327, 113), (322, 97), (327, 81), (341, 71), (359, 71), (373, 81)],
    [(407, 67), (447, 78), (484, 62), (476, 122), (437, 133), (406, 124)],
]}
# Turned colours stay as faded as the rest of the park.
MOST_SATURATION, MOST_LIGHT = 0.58, 0.84


def recolour(art: np.ndarray, turn: float, look: str) -> np.ndarray:
    """Turns the hue of the clothes; skin and hair tones, greys and outline stay."""
    if not turn:
        return art
    rgb = art[..., :3].astype(np.float32) / 255
    high, low = rgb.max(axis=2), rgb.min(axis=2)
    spread = high - low
    safe = np.where(spread > 0, spread, 1)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    hue = np.where(high == r, ((g - b) / safe) % 6, np.where(high == g, (b - r) / safe + 2, (r - g) / safe + 4)) * 60
    saturation = spread / np.where(high > 0, high, 1)
    cloth = (saturation > 0.22) & (high > 0.16) & ((hue < KEEP[0]) | (hue > KEEP[1])) & (art[..., 3] > 0)
    # Hair with a red or violet shine is still hair, and blush and lips are tiny.
    patches = [(cloth & ~((hue > 280) & (saturation < 0.32)) & ~(((hue > 300) | (hue < KEEP[0])) & (high < RED_HAIR.get(look, 0.0))), 60)]
    if look in SKIN_TONED:
        first, last, least = SKIN_TONED[look]
        patches.append(((hue >= first) & (hue <= last) & (saturation >= least) & (high > 0.4) & (art[..., 3] > 0), 110))
    if look in PALE:
        first, last, least, most = PALE[look]
        suit = (hue >= first) & (hue <= last) & (saturation >= least) & (saturation <= most) & (high > 0.3) & (high < 0.88) & (art[..., 3] > 0)
        spared = Image.new("1", (suit.shape[1], suit.shape[0]))
        for outline in NOT_SUIT.get(look, []):
            ImageDraw.Draw(spared).polygon(outline, fill=1)
        suit &= ~np.asarray(spared)
        patches.append((suit, 60))
        saturation = np.where(suit, saturation * 1.7, saturation)
        high = np.where(suit, high * 0.78, high)
    cloth = np.zeros(cloth.shape, bool)
    for mask, least_pixels in patches:
        parts, count = ndimage.label(mask)
        sizes = ndimage.sum_labels(mask, parts, np.arange(count + 1))
        sizes[0] = 0
        cloth |= sizes[parts] > least_pixels
    out = art.copy()
    for y, x in zip(*np.where(cloth)):
        colour = colorsys.hsv_to_rgb(((hue[y, x] + turn) % 360) / 360, min(MOST_SATURATION, float(saturation[y, x]) * 0.85), min(MOST_LIGHT, float(high[y, x])))
        out[y, x, :3] = [round(part * 255) for part in colour]
    return out


def pack(look: str, height: float, masters: Path, density: float) -> dict:
    master = np.asarray(Image.open(masters / f"{look}.png").convert("RGBA")).copy()
    master[..., 3] = np.where(master[..., 3] > 127, 255, 0)
    people = dict(zip(NAMES, figures(master, len(NAMES), 60)))
    tall = np.ptp(np.where(people["look"][..., 3] > 0)[0]) + 1
    cells = {name: shrink(art, height * density / tall) for name, art in people.items()}
    width = sum(cell.width + GAP for cell in cells.values()) + GAP
    sheet = Image.new("RGBA", (width, max(cell.height for cell in cells.values()) + GAP * 2))
    regions, x = {}, GAP
    for name, cell in cells.items():
        top = sheet.height - GAP - cell.height
        sheet.paste(cell, (x, top))
        regions[name] = [x, top, cell.width, cell.height, sole(cell)]
        x += cell.width + GAP
    alpha = np.asarray(sheet)[..., 3]
    flat = np.asarray(sheet.convert("RGB").quantize(COLOURS, Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB"))
    out = np.dstack([flat, alpha])
    out[alpha == 0] = 0
    out = tidy(out, True)
    TARGET.mkdir(parents=True, exist_ok=True)
    for number, turn in enumerate(TURNS):
        Image.fromarray(recolour(out, turn, look)).save(TARGET / f"{look}_{number}.webp", lossless=True, quality=100, method=6)
    print(look, sheet.size)
    return regions


def main() -> int:
    masters = Path(sys.argv[1])
    table = json.loads(TABLE.read_text(encoding="utf-8"))
    for look in sys.argv[2:] or list(table["looks"]):
        table["looks"][look]["cells"] = pack(look, table["looks"][look]["height"], masters, table["pixels_per_metre"])
    write(table)
    return 0


def write(table: dict) -> None:
    dump = lambda value: json.dumps(value, ensure_ascii=False)  # noqa: E731
    lines = ["{", f' "schema_version": 1,\n "pixels_per_metre": {table["pixels_per_metre"]},', ' "looks": {']
    lines += [",\n".join(f"  {dump(key)}: {dump(value)}" for key, value in table["looks"].items()), " },", ' "people": {']
    zones = [f"  {dump(zone)}: [\n" + ",\n".join("   " + dump(row) for row in rows) + "\n  ]" for zone, rows in table["people"].items()]
    lines += [",\n".join(zones), " }", "}"]
    TABLE.write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")


if __name__ == "__main__":
    sys.exit(main())
