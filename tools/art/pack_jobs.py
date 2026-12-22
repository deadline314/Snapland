"""Cut out and shrink the painted pieces of the eight side jobs.

    python tools/art/pack_jobs.py D:/Cache/snapland/art/games jobs1.json jobs2.json

Sprites lose their flat grey paper (flood fill from the border, so grey inside a
figure stays) and shrink to the height in SPRITES; one texel is drawn as two
design pixels. Backdrops become 640 x 360. Prompts and seeds land in
provenance.json next to the pictures.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

OUT = Path(__file__).resolve().parents[2] / "assets/minigames/jobs"
BACKDROPS = ["lock_bg", "hack_bg", "chase_sky", "bomb_bg", "yard_ground", "duel_bg", "tower_city", "cards_bg"]
# name: height in texels of the trimmed figure
SPRITES = {
    "bike_back": 104, "rope_down": 74, "rope_dangle": 92,
    "hero_guard": 150, "hero_parry": 150, "hero_hit": 140,
    "usher_idle": 152, "usher_wind": 176, "usher_strike": 132, "usher_break": 104,
    "clown_idle": 158, "clown_wind": 176, "clown_strike": 128, "clown_break": 100,
    "ring_idle": 176, "ring_wind": 190, "ring_strike": 146, "ring_break": 116,
    "dealer_idle": 158, "dealer_sweat": 158, "dealer_smirk": 158,
    "truck_back": 128, "car_back": 72, "car_front": 84, "barrier": 52, "drone": 40,
    "hand_pick": 100, "cutters": 90, "resident": 132,
    "container_a": 60, "container_b": 60, "loot_case": 26, "lamp_tower": 88,
}


# Pictures that fill their frame: size in texels.
FRAMES = {"id_faces": (448, 256), "id_inspector": (108, 144), "window_man": (82, 82)}
# The part of a framed picture that is kept, as fractions.
CROPS = {"window_man": (0.11, 0.065, 0.895, 0.925)}


# Drawn with a pale cast shadow or halo on the paper: eat every shade of paper up to the dark outline.
# Value: how dark a shade still counts as paper.
HALO = {"container_a": 0.5, "container_b": 0.5, "truck_back": 0.5, "car_back": 0.4, "car_front": 0.82, "barrier": 0.8, "lamp_tower": 0.7, "loot_case": 0.6, "drone": 0.6, "cutters": 0.6,
        "dealer_idle": 0.6, "dealer_sweat": 0.6, "dealer_smirk": 0.6}


def cut(source: Image.Image, halo: float = 0.0, holes: bool = True, gap: int = 0, trim: bool = True) -> Image.Image:
    """`gap` closes holes of that many pixels in a pale outline before the shadow is removed."""
    rgb = np.asarray(source.convert("RGB")).astype(np.int16)
    edge = np.concatenate([rgb[:6].reshape(-1, 3), rgb[-6:].reshape(-1, 3), rgb[:, :6].reshape(-1, 3), rgb[:, -6:].reshape(-1, 3)])
    paper = np.median(edge, axis=0)
    far = np.abs(rgb - paper).max(axis=2)
    labels, _ = ndimage.label(far < 26)
    rim = set(np.unique(np.concatenate([labels[0], labels[-1], labels[:, 0], labels[:, -1]]))) - {0}
    outside = np.isin(labels, list(rim))
    # Paper seen through a gap (under an arm, between wheels) is as flat as the border.
    for index in range(1, labels.max() + 1):
        if not holes or index in rim:
            continue
        spot = labels == index
        if spot.sum() > 260 and far[spot].mean() < 9:
            outside |= spot
    if halo > 0.0:
        level = rgb.mean(axis=2) / paper.mean()
        tinted = np.abs(rgb - paper * level[..., None]).max(axis=2)
        pale = (level > halo) & (tinted < 16)
        if gap > 0:
            room = ndimage.binary_erosion(outside | pale, iterations=gap, border_value=1)
            reached = ndimage.binary_propagation(room & outside, mask=room)
            outside |= ndimage.binary_dilation(reached, iterations=gap) & (outside | pale)
        else:
            outside = ndimage.binary_propagation(outside, mask=outside | pale)
    solid = ndimage.binary_erosion(~outside, iterations=1)
    marks, count = ndimage.label(solid)
    if count > 1:
        sizes = ndimage.sum(solid, marks, range(1, count + 1))
        solid = np.isin(marks, [i + 1 for i, s in enumerate(sizes) if s > sizes.max() * 0.01])
    out = np.dstack([rgb.astype(np.uint8), (solid * 255).astype(np.uint8)])
    figure = Image.fromarray(out, "RGBA")
    return figure.crop(figure.getbbox()) if trim else figure


def shrink(figure: Image.Image, height: int) -> Image.Image:
    width = max(1, round(figure.width * height / figure.height))
    pixels = np.asarray(figure).astype(np.float32)
    alpha = pixels[..., 3:] / 255.0
    flat = Image.fromarray(np.dstack([pixels[..., :3] * alpha, pixels[..., 3:]]).astype(np.uint8), "RGBA").resize((width, height), Image.BOX)
    small = np.asarray(flat).astype(np.float32)
    cover = np.maximum(small[..., 3:], 1.0) / 255.0
    colour = np.clip(small[..., :3] / cover, 0, 255).astype(np.uint8)
    crisp = Image.fromarray(colour, "RGB").filter(ImageFilter.UnsharpMask(1, 70, 2))
    return Image.fromarray(np.dstack([np.asarray(crisp), np.where(small[..., 3] >= 118, 255, 0).astype(np.uint8)]), "RGBA")


def sweep(figure: Image.Image) -> Image.Image:
    """Drop the last pale crumbs of a cast shadow under the feet or wheels."""
    pixels = np.array(figure)
    foot = pixels[-5:]
    pale = (foot[..., :3].min(axis=2) > 96) & (np.ptp(foot[..., :3].astype(np.int16), axis=2) < 34)
    foot[..., 3][pale] = 0
    swept = Image.fromarray(pixels, "RGBA")
    return swept.crop(swept.getbbox())


def main() -> None:
    art = Path(sys.argv[1])
    OUT.mkdir(parents=True, exist_ok=True)
    rows = {}
    for path in sys.argv[2:]:
        for row in json.loads(Path(path).read_text(encoding="utf8")):
            rows[row["name"]] = row
    for name in BACKDROPS:
        if (art / f"{name}.png").exists():
            picture = Image.open(art / f"{name}.png").convert("RGB")
            tall = picture.width * 9 // 16
            top = (picture.height - tall) // 2
            picture.crop((0, top, picture.width, top + tall)).resize((640, 360), Image.LANCZOS).save(OUT / f"{name}.png", optimize=True)
    if (art / "tower_wall.png").exists():
        Image.open(art / "tower_wall.png").convert("RGB").resize((336, 336), Image.LANCZOS).save(OUT / "tower_wall.png", optimize=True)
    for name, height in SPRITES.items():
        if (art / f"{name}.png").exists():
            piece = shrink(cut(Image.open(art / f"{name}.png"), HALO.get(name, 0.0)), height)
            (sweep(piece) if name in ["resident", "car_front", "barrier"] else piece).save(OUT / f"{name}.png", optimize=True)
    for name, extent in FRAMES.items():
        if (art / f"{name}.png").exists():
            picture = Image.open(art / f"{name}.png").convert("RGB")
            if name in CROPS:
                left, top, right, bottom = CROPS[name]
                picture = picture.crop((int(left * picture.width), int(top * picture.height), int(right * picture.width), int(bottom * picture.height)))
            picture.resize(extent, Image.LANCZOS).filter(ImageFilter.UnsharpMask(1, 60, 2)).save(OUT / f"{name}.png", optimize=True)
    kept = {n: {"prompt": r["prompt"], "seed": r["seed"], "reference": [Path(p).name for p in r.get("refs", [])]} for n, r in rows.items() if (OUT / f"{n}.png").exists()}
    (OUT / "provenance.json").write_text(json.dumps({"model": "Qwen-Image", "tool": "tools/art/qwen.py, tools/art/pack_jobs.py", "pictures": kept}, ensure_ascii=False, indent=1), encoding="utf8")
    print(len(kept), "pictures")


if __name__ == "__main__":
    main()
