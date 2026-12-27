"""Pack the people the stickers bring back: one small sheet a look, five sets of clothes.

    python tools/art/pack_homecomers.py D:/Cache/snapland/art/cast2 [look ...]

Each master <look>.png shows one person six times, three over three, painted by
qwen.py straight onto a transparent background over six drawings of the player, so
everybody has the player's build: a long stride, the passing step, standing; a pose
for a photo, a moment of their own, and sitting. Writes
assets/characters/homecomers/<look>_<n>.webp (n = 0 as painted, the others with other
colours) and the cells in game/data/homecomers.json: x, y, width, height and the
middle of the soles, in pixels; soles stand on the lower edge.
"""
from __future__ import annotations

import json
from pathlib import Path
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).resolve().parent))
from pack_residents import COLOURS, GAP, ROOT, shrink, sole, tidy  # noqa: E402

TABLE = ROOT / "game/data/homecomers.json"
SOURCES = ROOT / "assets/characters/homecomers/provenance.json"
TARGET = ROOT / "assets/characters/homecomers"
NAMES = ["walk", "pass", "look", "pose", "own", "sit"]
# Skin, hair, leather and wood keep their colour: hue in degrees.
KEEP = (4.0, 47.0)
TURNS = (0.0, 130.0, 235.0, 60.0, 290.0)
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
# Anything darker is a shadow, black hair or an eye.
DARK = 0.36


# The player's outline is this navy, and a pixel thicker than the painter's.
RIM = (14, 14, 38)
# In the passing step: share of the height between the shoes, and how high the back one is.
FEET_TOGETHER, FOOT_LIFT = 0.1, 0.025
# Columns a leg may move from one row to the next before it looks torn.
STEEPEST = 0.75


def outlined(cell: Image.Image) -> Image.Image:
    """One more pixel of outline all round, so nobody looks thinner drawn than the player."""
    art = np.pad(np.asarray(cell), ((1, 1), (1, 1), (0, 0)))
    solid = art[..., 3] > 0
    rim = ndimage.binary_dilation(solid) & ~solid
    art[rim] = (*RIM, 255)
    return Image.fromarray(art)


def passing(cell: Image.Image) -> Image.Image:
    """The step in between, with one leg going past the other. The painter leaves both far
    apart; each leg is moved inwards from the hip as it is, its shoe whole."""
    art = np.asarray(cell).copy()
    tall = art.shape[0]

    def between(row: int) -> tuple[int, int] | None:
        """The widest gap in this row, as first and last empty column."""
        filled = np.where(art[row, :, 3] > 0)[0]
        if len(filled) < 2:
            return None
        wide = int(np.argmax(np.diff(filled)))
        return (int(filled[wide]) + 1, int(filled[wide + 1])) if filled[wide + 1] - filled[wide] > 2 else None

    ankle = round(tall * 0.9)
    if between(ankle) is None:
        return cell
    fork = ankle
    while fork > tall * 0.62 and between(fork - 1):
        fork -= 1
    # Two legs below the fork, each in one piece.
    parts, count = ndimage.label(art[fork:, :, 3] > 0, structure=np.ones((3, 3)))
    sizes = ndimage.sum_labels(parts > 0, parts, np.arange(1, count + 1))
    if count < 2:
        return cell
    centre = lambda leg: np.where((parts == leg)[ankle - fork:].any(axis=0))[0].mean()  # noqa: E731
    legs = [int(leg) + 1 for leg in np.argsort(sizes)[::-1][:2] if (parts == leg + 1)[ankle - fork:].any()]
    if len(legs) < 2:
        return cell
    legs.sort(key=centre)
    room = ankle - fork
    move = min((centre(legs[1]) - centre(legs[0]) - tall * FEET_TOGETHER) / 2, room * STEEPEST)
    if move < 2:
        return cell
    out = art.copy()
    for leg in legs:
        out[fork:][parts == leg] = 0
    for leg, way in zip(legs, (1, -1)):
        rows, columns = np.where(parts == leg)
        share = np.minimum(1.0, (rows + 1) / room)
        lift = np.rint(tall * FOOT_LIFT * share * min(1.0, move / 10)).astype(int) if way > 0 else 0
        out[fork + rows - lift, columns + np.rint(move * share).astype(int) * way] = art[fork + rows, columns]
    return Image.fromarray(out)


def body_parts(cloth: np.ndarray, hue: np.ndarray, high: np.ndarray, art: np.ndarray) -> np.ndarray:
    """Black hair, eyes and open mouths: too dark or too red for skin, yet not clothes."""
    apart = lambda a, b: np.abs((a - b + 180) % 360 - 180)  # noqa: E731
    bright = cloth & (high >= DARK)
    out = np.zeros(cloth.shape, bool)
    # Navy blacks go with the clothes only next to brighter cloth of their own hue.
    gap, (rows, columns) = ndimage.distance_transform_edt(~bright, return_indices=True)
    ink = cloth & (high < DARK) & (hue > 200) & (hue < 292)
    out |= ink & ~((gap <= 5) & (apart(hue[rows, columns], hue) < 28))
    return out | mouths(cloth & ((hue > 325) | (hue < KEEP[0])), hue, high, art)


def mouths(red: np.ndarray, hue: np.ndarray, high: np.ndarray, art: np.ndarray) -> np.ndarray:
    """Tongues and lips: small red patches with a face all round them."""
    skin = (hue >= KEEP[0]) & (hue <= KEEP[1]) & (high > 0.7) & (art[..., 3] > 0)
    out = np.zeros(red.shape, bool)
    parts, _ = ndimage.label(red)
    for number, place in enumerate(ndimage.find_objects(parts), 1):
        around = tuple(slice(max(0, side.start - 9), side.stop + 9) for side in place)
        mine = parts[around] == number
        ring = ndimage.binary_dilation(mine, iterations=8) & ~ndimage.binary_dilation(mine, iterations=4)
        if mine.sum() < 320 and (skin[around] & ~red[around])[ring].mean() > 0.55:
            out[around] |= mine
    return out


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
    cloth &= ~body_parts(cloth, hue, high, art)
    # Hair with a red or violet shine is still hair, and blush and lips are tiny.
    patches = [(cloth & ~((hue > 280) & (saturation < 0.32)) & ~(((hue > 300) | (hue < KEEP[0])) & (high < RED_HAIR.get(look, 0.0))), 35)]
    if look in SKIN_TONED:
        first, last, least = SKIN_TONED[look]
        toned = (hue >= first) & (hue <= last) & (saturation >= least) & (high > 0.4) & (art[..., 3] > 0)
        patches.append((toned & ~mouths(toned, hue, high, art), 110))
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
        # A hair tie is small but strongly coloured; blush is small and pale.
        strong = ndimage.maximum(np.where(mask, saturation, 0), parts, np.arange(count + 1)) > 0.62
        cloth |= (sizes[parts] > least_pixels) & ((sizes[parts] > 60) | strong[parts])
    out = art.copy()
    sixth = ((hue[cloth] + turn) % 360) / 60
    strength, light = np.minimum(MOST_SATURATION, saturation[cloth] * 0.85), np.minimum(MOST_LIGHT, high[cloth])
    channels = [light * (1 - strength * np.clip(np.minimum(k, 4 - k), 0, 1)) for k in ((offset + sixth) % 6 for offset in (5, 3, 1))]
    out[cloth, :3] = np.rint(np.stack(channels, axis=1) * 255).astype(np.uint8)
    return out


def people_in(master: np.ndarray) -> list[np.ndarray]:
    """The six drawings, the upper row first, each on its own full-size layer."""
    solid = master[..., 3] > 0
    parts, count = ndimage.label(ndimage.binary_dilation(solid, iterations=2))
    sizes = ndimage.sum_labels(solid, parts, np.arange(count + 1))
    bodies = [int(index) for index in np.argsort(sizes[1:])[::-1][:len(NAMES)] + 1]
    if len(bodies) < len(NAMES) or sizes[bodies].min() < sizes[bodies].max() * 0.3:
        raise SystemExit(f"expected {len(NAMES)} separate figures, sizes {np.sort(sizes)[::-1][:8]}")
    centres = {index: ndimage.center_of_mass(parts == index) for index in bodies}
    bodies.sort(key=lambda index: (centres[index][0] > master.shape[0] / 2, centres[index][1]))
    found = [np.zeros_like(master) for _ in bodies]
    for index in range(1, count + 1):
        if sizes[index] < 60:
            continue
        # Loose bits (a bubble, a ball) go with the nearest person.
        middle = ndimage.center_of_mass(parts == index)
        home = bodies.index(index) if index in bodies else int(np.argmin([np.hypot(middle[0] - centres[body][0], middle[1] - centres[body][1]) for body in bodies]))
        mask = (parts == index) & solid
        found[home][mask] = master[mask]
    return found


def pack(look: str, height: float, masters: Path, density: float) -> dict:
    master = np.asarray(Image.open(masters / f"{look}.png").convert("RGBA")).copy()
    master[..., 3] = np.where(master[..., 3] > 127, 255, 0)
    people = dict(zip(NAMES, people_in(master)))
    tall = np.ptp(np.where(people["look"][..., 3] > 0)[0]) + 1
    cells = {name: outlined(shrink(art, (height * density - 2) / tall)) for name, art in people.items()}
    cells["pass"] = passing(cells["pass"])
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
        Image.fromarray(recolour(out, turn, look)).save(TARGET / f"{look}_{number}.webp", lossless=True, quality=75, method=4)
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
