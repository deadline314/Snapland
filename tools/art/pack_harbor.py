"""Pack the painted pieces of the twelve harbor games (SG-154).

    python tools/art/pack_harbor.py D:/Cache/snapland/art/hbgames jobs.json [more.json]

All cut-outs go into one lossless sheet with a JSON of boxes, backdrops become
640 x 360 and textures 512 x 512. Prompts and seeds land in provenance.json.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageEnhance
from scipy import ndimage

from pack_jobs import cut, shrink, sweep

OUT = Path(__file__).resolve().parents[2] / "assets/minigames/harbor"
BACKDROPS = ["swell_bg", "sea_top", "crab_table", "mudflat_bg", "deck_bg", "seabed_bg", "hatch_bg", "reef_bg", "ledge_bg", "sluice_bg"]
TEXTURES = {"quay_top": (512, 512)}
# Eyes behind the hatch slot: size in texels, and the part of the picture kept, as fractions.
STRIPS = {"eyes_friend": (448, 152), "eyes_cop": (448, 152)}
CROPS = {"eyes_friend": (0.16, 0.21, 0.87, 0.64), "eyes_cop": (0.16, 0.24, 0.84, 0.70), "quay_top": (0.2, 0.3, 0.78, 0.86)}
# name: height in texels of the trimmed figure
SPRITES = {
    "boat_row": 74, "boat_fish": 74, "crate_side": 52, "duck": 120,
    "tug_top": 52, "raft_top": 44, "raft_sofa": 44, "swimmer": 46, "buoy_top": 44,
    "crab_a": 60, "crab_boss_open": 118,
    "wave_wall": 240, "octopus": 54, "safe_side": 56,
    "barge_side": 90, "drum_side": 50, "sealion_side": 60,
    "mailbox": 50, "sea_mine": 46, "boot": 40, "shark": 58,
    "fist": 190, "tentacle": 180, "capstan": 100,
    "gull_sleep": 84, "gull_look": 92, "gull_mad": 76, "gull_king": 108, "hero_beak": 84,
    "gate_leaf": 150, "smuggler_side": 70, "patrol_side": 78,
    "patrol_top": 44, "boat_top": 36, "rock_a": 84, "speedboat_top": 40, "lampboat_top": 66, "bollard_top": 36,
}
# How dark a shade still counts as paper around pictures drawn with a cast shadow.
HALO: dict[str, float] = {"tug_top": 0.6, "duck": 0.55, "buoy_top": 0.7, "crab_a": 0.65, "crab_boss_open": 0.65, "safe_side": 0.62, "wave_wall": 0.95, "barge_side": 0.65, "drum_side": 0.7, "sealion_side": 0.65, "mailbox": 0.7, "sea_mine": 0.7, "tentacle": 0.75, "smuggler_side": 0.8, "patrol_side": 0.85, "patrol_top": 0.93}
SWEPT: list[str] = []
# Painted too dark to read behind the game air: lift the middle tones (1.0 = as painted).
LIFT: dict[str, float] = {"swell_bg": 0.62, "sea_top": 0.55, "crab_table": 0.7, "mudflat_bg": 0.72, "deck_bg": 0.85, "seabed_bg": 0.7, "hatch_bg": 0.75, "reef_bg": 0.6, "ledge_bg": 0.65, "sluice_bg": 0.7, "quay_top": 0.6}
# How much of the painted colour is kept; the harbor is cold and only its lamps are warm.
COLOUR: dict[str, float] = {"raft_top": 0.45, "raft_sofa": 0.75, "duck": 0.9, "octopus": 0.6, "drum_side": 0.6}
# Hulls painted with a bright strip of water under the keel.
WET = ["barge_side"]
# White on the inside like the paper: nothing in them is a gap.
SOLID = ["gull_sleep", "gull_look", "gull_mad", "gull_king", "lampboat_top", "swimmer", "patrol_side", "patrol_top"]
LEAKY = ["gull_sleep", "gull_look"]
# Painted bow up; every hull seen from above must point right.
BOW_UP = ["tug_top", "speedboat_top"]
WIDE = 1024


def seal(picture: Image.Image) -> Image.Image:
    """White birds on pale paper leak through gaps in their outline: walk round the
    outline with a thick brush, and paint only what the brush could reach."""
    pixels = np.array(picture).astype(np.int16)
    paper = np.median(pixels[:6].reshape(-1, 3), axis=0)
    line = np.abs(pixels - paper).max(axis=2) >= 60
    shut = ndimage.binary_dilation(line, iterations=5)
    marks, _ = ndimage.label(~shut)
    outside = marks == marks[0, 0]
    outside = ndimage.binary_dilation(outside, iterations=7, mask=~line)
    pixels[outside] = (90, 250, 90)
    return Image.fromarray(pixels.astype(np.uint8))


def lanterns(piece: Image.Image) -> Image.Image:
    """The paper lanterns came out as cold bulbs; the harbor's one warm colour is theirs."""
    pixels = np.array(piece).astype(np.float32)
    lit = pixels[..., :3].mean(axis=2) > 150
    pixels[lit, :3] = np.clip(pixels[lit, :3] * (1.12, 0.78, 0.36), 0, 255)
    return Image.fromarray(pixels.astype(np.uint8), "RGBA")


def keel(picture: Image.Image) -> Image.Image:
    """Turn everything pale in the lower half back into paper."""
    pixels = np.array(picture)
    below = pixels[int(pixels.shape[0] * 0.62):]
    below[below.mean(axis=2) > 88] = pixels[0, 0]
    return Image.fromarray(pixels)


def fit(source: Path, size: tuple[int, int]) -> Image.Image:
    """Crop the middle to the shape of `size`, then shrink."""
    picture = Image.open(source).convert("RGB")
    left, top, right, bottom = CROPS.get(source.stem, (0.0, 0.0, 1.0, 1.0))
    picture = picture.crop((int(left * picture.width), int(top * picture.height), int(right * picture.width), int(bottom * picture.height)))
    wide = min(picture.width, picture.height * size[0] // size[1])
    tall = min(picture.height, picture.width * size[1] // size[0])
    left, top = (picture.width - wide) // 2, (picture.height - tall) // 2
    return picture.crop((left, top, left + wide, top + tall)).resize(size, Image.LANCZOS)


def main() -> None:
    art = Path(sys.argv[1])
    OUT.mkdir(parents=True, exist_ok=True)
    rows = {row["name"]: row for path in sys.argv[2:] for row in json.loads((art / path).read_text(encoding="utf8"))}
    kept = []
    for names, size in ((BACKDROPS, (640, 360)), *(([name], extent) for name, extent in {**TEXTURES, **STRIPS}.items())):
        for name in names:
            if (art / f"{name}.png").exists():
                picture = fit(art / f"{name}.png", size)
                gamma = LIFT.get(name, 1.0)
                picture.point([round(255 * (level / 255) ** gamma) for level in range(256)] * 3).save(OUT / f"{name}.webp", quality=90, method=6)
                kept.append(name)
    pieces = {}
    for name, height in SPRITES.items():
        if (art / f"{name}.png").exists():
            picture = Image.open(art / f"{name}.png").convert("RGB")
            if name in BOW_UP:
                picture = picture.transpose(Image.ROTATE_270)
            if name in LEAKY:
                picture = seal(picture)
            if name in WET:
                picture = keel(picture)
            piece = shrink(cut(picture, HALO.get(name, 0.0), name not in SOLID), height)
            if name == "lampboat_top":
                piece = lanterns(piece)
            piece = sweep(piece) if name in SWEPT else piece
            pieces[name] = ImageEnhance.Color(piece).enhance(COLOUR.get(name, 0.85))
            kept.append(name)
    # Shelves, tallest first; two clear texels keep neighbours apart.
    boxes, x, y, shelf = {}, 0, 0, 0
    order = sorted(pieces, key=lambda name: (-pieces[name].height, name))
    for name in order:
        piece = pieces[name]
        if x + piece.width > WIDE:
            x, y, shelf = 0, y + shelf + 2, 0
        boxes[name] = [x, y, piece.width, piece.height]
        x += piece.width + 2
        shelf = max(shelf, piece.height)
    sheet = Image.new("RGBA", (WIDE, y + shelf))
    for name in order:
        sheet.paste(pieces[name], boxes[name][:2])
    sheet.save(OUT / "harbor-sheet.webp", lossless=True, method=6)
    (OUT / "harbor-sheet.json").write_text(json.dumps({"pieces": boxes}) + "\n", encoding="utf8", newline="\n")
    made = {name: {"prompt": rows[name]["prompt"], "seed": rows[name]["seed"], "reference": [Path(p).name for p in rows[name].get("refs", [])]} for name in sorted(kept)}
    (OUT / "provenance.json").write_text(json.dumps({"model": "Qwen-Image", "tool": "tools/art/qwen.py, tools/art/pack_harbor.py", "pictures": made}, ensure_ascii=False, indent=1) + "\n", encoding="utf8", newline="\n")
    print(len(kept), "pictures,", sum(p.stat().st_size for p in OUT.glob("*.webp")) // 1024, "KB, sheet", sheet.size)


if __name__ == "__main__":
    main()
