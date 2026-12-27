"""Pack the sunny versions of the minigame backdrops (ART-179, ART-180).

    python tools/art/pack_sunny.py <folder with <name>.png, where.json and j*.json>
    python tools/art/pack_sunny.py --pieces

Every master was painted from the dark backdrop it replaces, in edit mode, so
each ledge, door and floor line stays where its game expects it. `--pieces`
brightens the cut-outs of the shared sheet that were painted for a night: run it
once on a sheet that pack_kit.py has just made. The gloomy districts and the side
jobs keep their own pictures.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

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
