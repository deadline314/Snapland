"""Pack the sunny versions of the minigame backdrops (ART-179, ART-180).

    python tools/art/pack_sunny.py <folder with <name>.png, where.json and j*.json>
    python tools/art/pack_sunny.py --pieces
    python tools/art/pack_sunny.py --grounds <flagstone.png> <asphalt.png> <wool_bg.png> <circus-dressing.png>

Every master was painted from the dark backdrop it replaces, in edit mode, so
each ledge, door and floor line stays where its game expects it. `--pieces`
brightens the cut-outs of the shared sheet that were painted for a night: run it
once on a sheet that pack_kit.py has just made. The gloomy districts and the side
jobs keep their own pictures.

`--grounds` packs the four pictures a plain repaint made too flat: the paving and
the road of the crossing and the lit tent of the balloon game come from the dark
masters, which hold the stones and the shadows; the wool hall is quilted from its
sunny painting along the joints of the floor, so no half mirrors the other.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

ART = Path(__file__).resolve().parents[2] / "assets/minigames"
## Floors and walls that repeat: one quarter, mirrored both ways.
TILES = {"flagstone": (512, 384), "asphalt": (512, 384), "rockface": (256, 256), "quay_top": (512, 512)}
## name: gamma, colour multiplier, saturation of the dark cut-outs.
PIECES = {
    "cloud_bank": (0.24, (1.08, 1.1, 1.14), 0.4), "cloud_small": (0.24, (1.08, 1.1, 1.14), 0.4),
    "ridge": (0.62, (1.0, 1.06, 0.92), 1.5), "ferry": (0.72, (0.94, 1.02, 1.12), 1.4),
    "islet": (0.62, (1.12, 1.0, 0.84), 1.6), "islet_bare": (0.62, (1.12, 1.0, 0.84), 1.6),
    "sea_night": (0.5, (0.62, 1.12, 1.3), 1.25), "mud": (0.6, (1.22, 1.06, 0.8), 1.4),
}

## Backdrops that came out paler than the pieces lying on them: gamma, then a
## multiplier, so white words and light props keep standing out.
GRADES = {
    "depot_bg": (2.0, (0.6, 0.68, 0.76)), "quay_top": (1.7, (0.92, 0.88, 0.82)), "bench_bg": (1.8, (0.78, 0.8, 0.8)),
    "freezer_bg": (1.8, (0.66, 0.74, 0.84)), "mould_bg": (1.7, (0.94, 0.85, 0.78)), "peg_bg": (2.0, (0.86, 0.64, 0.74)),
    "sky-isles": (1.9, (0.74, 0.88, 0.97)), "sky-dusk": (1.7, (0.78, 0.9, 0.98)), "sky-dock": (1.6, (0.82, 0.92, 1.0)),
    "garden-glass": (1.8, (0.78, 0.9, 0.76)), "garden-cellar": (1.3, (0.9, 0.94, 0.86)), "circus-dressing": (1.6, (0.86, 0.78, 0.74)),
    "toy-hall": (1.4, (0.92, 0.9, 0.86)), "mudflat_bg": (1.5, (0.9, 0.92, 0.95)), "ledge_bg": (1.6, (0.84, 0.91, 0.97)),
    "press_bg": (1.4, (0.88, 0.86, 0.86)), "room": (1.4, (0.94, 0.92, 0.88)),
    "circus-loft": (1.3, (0.94, 0.95, 0.98)), "circus-yard": (1.35, (0.95, 0.94, 0.92)), "circus-ring": (1.2, (0.95, 0.93, 0.92)),
    "toy-street": (1.4, (0.93, 0.94, 0.94)), "toy-tower": (1.4, (0.94, 0.9, 0.86)), "toy-shelves": (1.4, (0.95, 0.9, 0.86)),
    "garden-pond": (1.5, (0.88, 0.92, 0.84)), "garden-shed": (1.2, (0.95, 0.95, 0.92)),
    "wool_bg": (1.9, (0.78, 0.82, 0.8)), "shaft_bg": (1.8, (0.78, 0.82, 0.82)), "scale_bg": (1.7, (0.86, 0.82, 0.82)),
    "pipe_bg": (1.6, (0.72, 0.78, 0.76)), "crab_table": (1.6, (0.88, 0.86, 0.84)),
}
## A mark the painter made up, covered with the plain floor beside it: box, shift.
PATCHES = {"depot_bg": ((0.485, 0.38, 0.555, 0.56), 0.09)}


def graded(name: str, master: Image.Image) -> Image.Image:
    master = master.convert("RGB")
    if name in PATCHES:
        (left, top, right, bottom), shift = PATCHES[name]
        box = [round(v * size) for v, size in zip((left, top, right, bottom), master.size * 2)]
        aside = round(shift * master.width)
        master.paste(master.crop((box[0] + aside, box[1], box[2] + aside, box[3])), (box[0], box[1]))
    if name not in GRADES:
        return master
    gamma, hue = GRADES[name]
    rgb = np.asarray(master).astype(np.float32) / 255
    grey = (rgb @ np.array([0.3, 0.59, 0.11], np.float32))[..., None].clip(0.02, 1)
    lit = grey ** gamma
    out = (lit + (rgb - grey) * 1.4 * lit / grey) * np.array(hue, np.float32)
    return Image.fromarray((out.clip(0, 1) * 255).round().astype(np.uint8))


def backdrop(master: Image.Image) -> Image.Image:
    small = master.convert("RGB").resize((640, 360), Image.Resampling.BOX)
    return small.quantize(192, Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")


def tile(master: Image.Image, size: tuple[int, int]) -> Image.Image:
    quarter = master.convert("RGB").resize((size[0] // 2, size[1] // 2), Image.Resampling.BOX)
    whole = Image.new("RGB", size)
    for column in range(2):
        for row in range(2):
            part = quarter if column == 0 else quarter.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            part = part if row == 0 else part.transpose(Image.Transpose.FLIP_TOP_BOTTOM)
            whole.paste(part, (column * quarter.width, row * quarter.height))
    return whole


def cheapest_cut(cost: np.ndarray) -> np.ndarray:
    """For each row, the column where two overlapping pictures differ least."""
    total = cost.astype(np.float64).copy()
    for row in range(1, len(total)):
        above = np.pad(total[row - 1], 1, constant_values=np.inf)
        total[row] += np.minimum(np.minimum(above[:-2], above[1:-1]), above[2:])
    path = np.zeros(len(total), int)
    path[-1] = total[-1].argmin()
    for row in range(len(total) - 2, -1, -1):
        low = max(path[row + 1] - 1, 0)
        path[row] = low + total[row, low:path[row + 1] + 2].argmin()
    return path


def join(left: np.ndarray, right: np.ndarray, lap: int) -> np.ndarray:
    """Lay `right` over the last `lap` columns of `left` along the cheapest cut."""
    a, b = left[:, -lap:], right[:, :lap]
    path = cheapest_cut(((a - b) ** 2).sum(-1))
    keep = np.clip((path[:, None] - np.arange(lap)[None]) / 3 + 0.5, 0, 1)[..., None]
    return np.concatenate([left[:, :-lap], a * keep + b * (1 - keep), right[:, lap:]], axis=1)


def wrapped(art: np.ndarray, lap: int) -> np.ndarray:
    """The picture made to repeat across, without a mirror."""
    return join(art[:, lap:], art[:, :lap * 2], lap)[:, :art.shape[1] - lap]


def turned(art: np.ndarray) -> np.ndarray:
    return art.transpose(1, 0, 2)


def even(art: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """Brightness with the painter's pools of light taken out, 0..1, and the colour."""
    grey = art @ np.array([0.3, 0.59, 0.11], np.float32)
    haze = np.asarray(Image.fromarray((grey * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(110))).astype(np.float32) / 255
    level = grey / (haze + 0.03)
    low, high = np.percentile(level, [3, 97])
    return ((level - low) / (high - low)).clip(0, 1)[..., None], (art - grey[..., None]) / (haze[..., None] + 0.03)


def read(path: str) -> np.ndarray:
    return np.asarray(Image.open(path).convert("RGB")).astype(np.float32) / 255


def write(art: np.ndarray, size: tuple[int, int], place: str) -> None:
    small = Image.fromarray((art.clip(0, 1) * 255).round().astype(np.uint8)).resize(size, Image.Resampling.BOX)
    small.quantize(192, Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB").save(ART / f"{place}.webp", quality=94, method=6)


def grounds(flagstone: str, asphalt: str, wool: str, tent: str) -> None:
    # Warm light stone with dark joints: three whole courses, cut in a joint.
    level, hue = even(read(flagstone))
    stone = np.array([0.36, 0.29, 0.24]) * (1 - level ** 0.8) + np.array([0.97, 0.87, 0.71]) * level ** 0.8 + hue * 0.35
    write(wrapped(stone[132:656].astype(np.float32), 200), (512, 330), "kit/flagstone")
    level, hue = even(read(asphalt))
    road = np.array([0.24, 0.27, 0.32]) * (1 - level) + np.array([0.70, 0.73, 0.76]) * level + hue * 0.3
    road = turned(wrapped(turned(wrapped(road.astype(np.float32), 240)), 200))
    write(road, (512, 368), "kit/asphalt")
    # The hall: slabs as wide as the painting's own, every column in another order.
    art = np.asarray(graded("wool_bg", Image.open(wool))).astype(np.float32) / 255
    slabs = [np.asarray(Image.fromarray((art[24:, a:b] * 255).astype(np.uint8)).resize((430, 744))).astype(np.float32) / 255 for a, b in ((258, 680), (681, 1118))]
    slabs += [slabs[0][:, ::-1], slabs[1][:, ::-1]]
    columns = []
    for order, shift in (((0, 3, 1), 210), ((1, 2, 0), 0), ((2, 1, 3), 330), ((3, 0, 2), 120), ((0, 1, 2), 280), ((1, 0, 3), 40), ((2, 3, 0), 190)):
        column = turned(slabs[order[0]])
        for index in order[1:]:
            column = join(column, turned(slabs[index]), 150)
        column = turned(column)[shift:shift + 1536]
        # The joint between two slabs is a groove with a lit lip.
        column[:, :5] *= 0.72
        column[:, 5:9] = column[:, 5:9] * 0.8 + 0.2
        columns.append(column)
    write(np.concatenate(columns, axis=1)[:, :2752], (1280, 720), "candy/wool_bg")
    # A tent lit from inside: the shadows stay, the lamps turn red and gold.
    art = read(tent)
    grey = (art @ np.array([0.3, 0.59, 0.11], np.float32))[..., None]
    lit = 1.12 * (grey - 0.012).clip(0, 1) ** 0.74
    warm = np.array([1.5, 0.74, 0.56]) * (1 - lit) + np.array([1.12, 1.0, 0.72]) * lit
    glow = lit * warm + (art - grey) * np.array([1.9, 1.6, 0.9])
    write(glow, (640, 360), "backdrops/sets/circus-beam")


def pieces() -> None:
    sheet = ART / "kit/kit-sheet.webp"
    boxes = json.loads(sheet.with_suffix(".json").read_text(encoding="utf-8"))["pieces"]
    paint = np.asarray(Image.open(sheet).convert("RGBA")).astype(np.float32) / 255
    for name, (gamma, hue, colour) in PIECES.items():
        x, y, wide, tall = boxes[name]
        part = paint[y:y + tall, x:x + wide]
        rgb = part[..., :3]
        grey = (rgb @ np.array([0.3, 0.59, 0.11], np.float32))[..., None]
        lit = grey.clip(0.002, 1) ** gamma
        part[..., :3] = ((lit + (rgb - grey) / grey.clip(0.05, 1) * lit * colour) * np.array(hue, np.float32)).clip(0, 1)
    Image.fromarray((paint * 255).round().astype(np.uint8)).save(sheet, lossless=True)


def main() -> None:
    if sys.argv[1] == "--pieces":
        pieces()
        return
    if sys.argv[1] == "--grounds":
        grounds(*sys.argv[2:6])
        return
    folder = Path(sys.argv[1])
    where = json.loads((folder / "where.json").read_text(encoding="utf-8"))["where"]
    jobs = {job["name"]: job for plan in sorted(folder.glob("j*.json")) for job in json.loads(plan.read_text(encoding="utf-8"))}
    made = {}
    for name, place in where.items():
        master = folder / f"{name}.png"
        if not master.is_file():
            continue
        paint = graded(name, Image.open(master))
        art = tile(paint, TILES[name]) if name in TILES else backdrop(paint)
        art.save(ART / f"{place}.webp", quality=92, method=6)
        job = jobs[name]
        made[place] = {"prompt": job["prompt"], "seed": job["seed"], "steps": job["steps"]}
    (ART / "sunny-provenance.json").write_text(json.dumps({
        "model": "Qwen Image 2.1 (local, tools/art/qwen.py)", "date": "2026-12-27", "packed_by": "tools/art/pack_sunny.py",
        "from": "the dark backdrop of the same name", "pictures": made}, ensure_ascii=False, indent=1) + "\n", encoding="utf-8", newline="\n")
    print(len(made), "packed")


if __name__ == "__main__":
    main()
