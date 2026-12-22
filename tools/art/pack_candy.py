"""Cut the painted pictures of the twelve sweets-plant games into their pieces.

    python tools/art/pack_candy.py D:/Cache/snapland/art/gcandy a1.json a2.json

A sheet is split by its grid, each cell loses its flat grey paper and shrinks to
the longer side given in SHEETS; one texel is drawn as two design pixels.
Backdrops become 640 x 360. Prompts and seeds land in provenance.json.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageEnhance, ImageFilter
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).resolve().parent))
from pack_jobs import cut, shrink  # noqa: E402

OUT = Path(__file__).resolve().parents[2] / "assets/minigames/candy"
# name: (file name, gamma); above 1 lifts the shadows of a picture that came out too dark.
BACKDROPS = {
    "hall_bg": ("hall_bg", 1.0), "mould_bg": ("mould_bg", 1.75), "pipe2_bg": ("pipe_bg", 1.9), "peg_bg": ("peg_bg", 1.35),
    "slab_bg": ("slab_bg", 1.45), "wool_bg": ("wool_bg", 1.7), "freezer_bg": ("freezer_bg", 1.35), "press_bg": ("press_bg", 1.75),
    "bench_bg": ("bench_bg", 1.8), "shaft_bg": ("shaft_bg", 1.5), "scale_bg": ("scale_bg", 1.6), "depot_bg": ("depot_bg", 1.6),
}
# Pale things with a thin outline: do not let the paper leak into them.
GAPS = {"benches": 5, "mice": 5, "barrels": 3, "plane": 6}
# A neighbour in the row below reaches into these cells: leave out this share at the bottom.
TRIM = {"barrel_1": 0.12}
# Pieces that do not keep to their cell: their own frame in source pixels.
BOXES = {"pan": (735, 495, 1000, 655), "ice_tall": (470, 90, 700, 522), "torn_floor": (712, 140, 1330, 500)}
# Bare steel: a pale rim is always left-over paper or shadow, never the thing itself.
STEEL_SHEETS = ["leak_a", "tower_a", "press_a", "ice_a", "plank_b", "rows_a", "cols_a"]
# sheet: (columns, rows, halo, longer side in texels, names; an empty name is thrown away)
SHEETS = {
    "sweets_a": (4, 2, 0.62, 64, ["biscuit", "cream", "sandwich", "", "mould", "", "jelly_ball", "weight"]),
    "junk_a": (5, 2, 0.62, 72, ["junk_bolt", "junk_mug", "junk_helmet", "junk_wrench", "junk_boot", "junk_extinguisher", "junk_crate", "junk_drum", "junk_vending", "junk_forklift"]),
    "fluff": (1, 1, 0.8, 160, ["fluff"]),
    "benches": (3, 2, 0.62, 96, ["worker_calm", "worker_plane", "worker_panic", "worker_eat", "worker_sleep", "worker_snitch"]),
    "barrels": (3, 2, 0.62, 60, ["barrel_1", "barrel_2", "barrel_3", "barrel_4", "", ""]),
    "mice": (3, 2, 0.62, 48, ["mouse_a", "mouse_b", "mouse_flip", "guard", "guard_flat", "padlock"]),
}
SHEETS |= {
    "leak_a": (4, 2, 0.62, 56, ["pipe_burst", "patch", "hook", "hook_rust", "fulcrum", "tray", "funnel", "hood"]),
    "tower_a": (4, 2, 0.62, 56, ["cannon", "peg_bolt", "tin", "canister", "catcher", "", "pan", "swivel"]),
    "ice_a": (3, 2, 0.8, 56, ["", "", "", "saw", "spool", "paw_print"]),
    "plank_b": (1, 1, 0.62, 242, ["plank"]),
    "ice_b": (3, 1, 0.0, 56, ["ice_block", "ice_tall", "torn_floor"]),
    "press_a": (3, 2, 0.62, 80, ["press_head", "lift_cage", "window", "plane", "frame", "weight_wrapped"]),
    "sweets_b": (4, 2, 0.5, 28, ["candy_red", "candy_mint", "candy_blue", "candy_gold", "shard", "jaw", "hand_syrup", "helmet_syrup"]),
}
# Parts that run on for ever: sheet: (lie down, [(name, texels across, the stretch without end pieces)]).
STRIPS = {
    "rows_a": (True, [("pipe_run", 21, (0.0, 1.0)), ("grating", 18, (0.0, 0.97)), ("crane_rail", 21, (0.0, 1.0))]),
    "cols_a": (False, [("ladder", 30, (0.05, 0.87)), ("guide_rail", 17, (0.03, 0.95)), ("piston", 16, (0.16, 0.46)), ("chain", 10, (0.2, 0.91))]),
}
SPAN = {"pipe_burst": 52, "patch": 32, "hook": 30, "hook_rust": 30, "tray": 112, "funnel": 86, "hood": 80, "cannon": 46, "catcher": 86, "pan": 78, "tin": 22, "peg_bolt": 18, "canister": 30, "swivel": 26,
    "ice_block": 36, "torn_floor": 118, "spool": 18, "saw": 46, "paw_print": 150, "press_head": 116, "lift_cage": 114, "plane": 40, "frame": 70, "weight_wrapped": 54, "window": 64, "shard": 60, "jaw": 88, "hand_syrup": 64, "helmet_syrup": 42, "mould": 84, "jelly_ball": 24, "biscuit": 40, "cream": 40, "sandwich": 44, "weight": 56, "worker_eat": 165, "worker_snitch": 165, "worker_panic": 120, "junk_vending": 96, "junk_forklift": 108}


def lift(picture: Image.Image, gamma: float) -> Image.Image:
    if gamma == 1.0:
        return picture
    level = (np.asarray(picture).astype(np.float32) / 255.0) ** (1.0 / gamma) * 255.0
    return ImageEnhance.Color(Image.fromarray(level.astype(np.uint8))).enhance(1.12)


def widen_shaft(picture: Image.Image) -> Image.Image:
    """The tower game is wider than the painted shaft: stretch only the dark middle."""
    out = Image.new("RGB", (1280, 720))
    source = picture.resize((1280, 720), Image.LANCZOS)
    left, right = 467, 810
    out.paste(source.crop((left - 236, 0, left, 720)), (0, 0))
    out.paste(source.crop((left, 0, right, 720)).resize((808, 720), Image.LANCZOS), (236, 0))
    out.paste(source.crop((right, 0, right + 236, 720)), (1044, 0))
    return out


def three_shafts(picture: Image.Image) -> Image.Image:
    """The painter gave four lift shafts; the game has three, at other places."""
    source = picture.resize((1280, 720), Image.LANCZOS)
    out = Image.new("RGB", (1280, 720))
    for left, right, goal, wide in ((570, 690, 0, 175), (57, 307, 175, 310), (326, 576, 485, 310), (683, 933, 795, 310), (570, 690, 1105, 175)):
        out.paste(source.crop((left, 0, right, 720)).resize((wide, 720), Image.LANCZOS), (goal, 0))
    return out


def closer(picture: Image.Image) -> Image.Image:
    """Walk up to the press floor until it fills the picture."""
    wide, tall = picture.size
    return picture.crop((round(wide * 0.13), round(tall * 0.03), round(wide * 0.87), round(tall * 0.97)))


def bare_floor(picture: Image.Image) -> Image.Image:
    """The hall is four mirrored copies of one floor, so no wall may be in it."""
    wide, tall = picture.size
    return picture.crop((round(wide * 0.13), round(tall * 0.13), round(wide * 0.87), round(tall * 0.86)))


def turntable(picture: Image.Image) -> Image.Image:
    """The slab turns in the game and is a picture of its own, so the painted one
    leaves a bare steel plate behind, centred under the needle."""
    source = picture.resize((1280, 720), Image.LANCZOS)
    pixels = np.asarray(source).astype(np.float32)
    brown = np.zeros((720, 1280, 1), np.float32)
    brown[52:614, 292:984, 0] = pixels[52:614, 292:984, 0] > pixels[52:614, 292:984, 2] - 6
    steel = pixels.mean(axis=2, keepdims=True) * np.array([1.05, 1.3, 1.6], np.float32)
    source = Image.fromarray(np.clip(pixels * (1 - brown) + steel * brown, 0, 255).astype(np.uint8))
    out = Image.new("RGB", (1280, 720))
    lower = source.resize((1280, 690), Image.LANCZOS)
    out.paste(lower.crop((0, 0, 1280, 5)).resize((1280, 78), Image.LANCZOS), (0, 0))
    out.paste(lower, (0, 78))
    return out


def rimmed(figure: Image.Image, rounds: int = 9) -> Image.Image:
    """Peel pale pixels off the outside until the dark outline is reached."""
    pixels = np.array(figure)
    solid = pixels[..., 3] > 0
    level = pixels[..., :3].astype(np.int16)
    pale = (level.min(axis=2) > 118) & (np.ptp(level, axis=2) < 34)
    for _ in range(rounds):
        rim = solid & ~ndimage.binary_erosion(solid)
        solid &= ~(rim & pale)
    pixels[..., 3] = np.where(solid, 255, 0)
    peeled = Image.fromarray(pixels, "RGBA")
    return peeled.crop(peeled.getbbox())


def endless(strip: np.ndarray) -> np.ndarray:
    """Cut a strip where its two ends look alike, so that it can be repeated."""
    long, reach = strip.shape[1], 7
    strip = strip.astype(np.int32)
    best = (1e9, 0, long)
    for start in range(2, long // 3):
        for step in range(max(24, long * 2 // 5), long - start - reach - 2):
            apart = np.abs(strip[:, start:start + reach] - strip[:, start + step:start + step + reach]).mean()
            # A longer piece repeats less often: worth a small flaw.
            best = min(best, (apart - 4.0 * step / long, start, step))
    return strip[:, best[1]:best[1] + best[2]].astype(np.uint8)


def pack_strips(name: str, sheet: Image.Image) -> list[str]:
    lying, parts = STRIPS[name]
    wide, tall = sheet.size
    for index, (part, across, (start, stop)) in enumerate(parts):
        low, high = index / len(parts), (index + 1) / len(parts)
        area = (round(start * wide), round(low * tall), round(stop * wide), round(high * tall)) if lying else (round(low * wide), round(start * tall), round(high * wide), round(stop * tall))
        # Paper on both sides of the part tells `cut` what to remove; its ends touch the frame.
        if part == "piston":
            # Polished steel is as pale as the paper, but its sides are straight.
            figure = sheet.crop((round(0.5845 * wide), area[1], round(0.6409 * wide), area[3]))
            figure = ImageEnhance.Color(figure).enhance(0.35).convert("RGBA")
        elif part == "grating":
            # The deck only; the painted railing is thinner than a texel.
            figure = sheet.crop((area[0], round(0.442 * tall), area[2], round(0.543 * tall))).convert("RGBA")
        else:
            figure = rimmed(cut(sheet.crop(area), 0.62, gap=3))
        if not lying:
            figure = figure.rotate(90, expand=True)
        pixels = endless(np.asarray(shrink(figure, across)))
        if part == "chain":
            Image.fromarray(pixels, "RGBA").save(OUT / "chain.webp", lossless=True, method=6)
            continue
        if part == "piston":
            thin = shrink(figure, 7)
            Image.fromarray(endless(np.asarray(thin)), "RGBA").save(OUT / "rod.webp", lossless=True, method=6)
        final = Image.fromarray(pixels, "RGBA")
        (final if lying else final.rotate(-90, expand=True)).save(OUT / f"{part}.webp", lossless=True, method=6)
    return [row[0] for row in parts]


RECUT = {"slab_bg": turntable, "peg_bg": widen_shaft, "shaft_bg": three_shafts, "press_bg": closer, "wool_bg": bare_floor}


def main() -> None:
    art = Path(sys.argv[1])
    OUT.mkdir(parents=True, exist_ok=True)
    rows = {row["name"]: row for path in sys.argv[2:] for row in json.loads(Path(path).read_text(encoding="utf8"))}
    kept = {}
    for name, (target, gamma) in BACKDROPS.items():
        if not (art / f"{name}.png").exists():
            continue
        picture = Image.open(art / f"{name}.png").convert("RGB")
        picture = RECUT.get(name, lambda same: same)(picture)
        lift(picture, gamma).resize((640, 360), Image.LANCZOS).save(OUT / f"{target}.webp", quality=88, method=6)
        kept[target] = {"prompt": rows[name]["prompt"], "seed": rows[name]["seed"]}
    for name, (columns, lines, halo, span, pieces) in SHEETS.items():
        if not (art / f"{name}.png").exists():
            continue
        sheet = Image.open(art / f"{name}.png").convert("RGB")
        wide, tall = sheet.width / columns, sheet.height / lines
        for index, piece in enumerate(pieces):
            if not piece:
                continue
            x, y = index % columns, index // columns
            area = BOXES.get(piece, (round(x * wide), round(y * tall), round((x + 1) * wide), round((y + 1 - TRIM.get(piece, 0.0)) * tall)))
            figure = cut(sheet.crop(area), halo, gap=GAPS.get(piece, GAPS.get(name, 0)))
            if name in STEEL_SHEETS and piece != "plane":
                figure = rimmed(figure)
            if piece == "saw":
                # Painted at a slight tilt, but it has to spin in place.
                figure = figure.resize((figure.width, figure.width), Image.LANCZOS)
            if piece.startswith("ice_"):
                # Frost is so pale that its scratches need lifting out before the shrinking.
                edge = figure.getchannel("A")
                frost = figure.convert("RGB").filter(ImageFilter.UnsharpMask(14, 190, 0))
                figure = ImageEnhance.Color(frost).enhance(0.62).convert("RGBA")
                figure.putalpha(edge)
            goal = SPAN.get(piece, span)
            height = goal if figure.height >= figure.width else max(1, round(goal * figure.height / figure.width))
            shrink(figure, height).save(OUT / f"{piece}.webp", lossless=True, method=6)
            if piece == "biscuit":
                # The pair that flattens a worker is shown far larger, at the same texel size.
                shrink(figure, round(74 * figure.height / figure.width)).save(OUT / "biscuit_big.webp", lossless=True, method=6)
        kept[name] = {"prompt": rows[name]["prompt"], "seed": rows[name]["seed"], "pieces": [piece for piece in pieces if piece]}
    if (art / "slab_b.png").exists():
        slab = rimmed(cut(Image.open(art / "slab_b.png").convert("RGB"), 0.62))
        # Painted too wide: both ends stay and meet in the middle under a soft seam.
        width, seam = round(slab.height * 297 / 240), 90
        half = (width + seam) // 2
        fade = np.clip((np.arange(width) - (width - seam) / 2) / seam, 0.0, 1.0)[None, :, None]
        left, right = (np.zeros((slab.height, width, 4)) for _ in range(2))
        left[:, :half] = np.asarray(slab)[:, :half]
        right[:, width - half:] = np.asarray(slab)[:, slab.width - half:]
        slab = Image.fromarray((left * (1.0 - fade) + right * fade).astype(np.uint8), "RGBA")
        slab.resize((297, 240), Image.LANCZOS).save(OUT / "slab.webp", quality=92, method=6)
        kept["slab_b"] = {"prompt": rows["slab_b"]["prompt"], "seed": rows["slab_b"]["seed"], "pieces": ["slab"]}
    for name in STRIPS:
        if (art / f"{name}.png").exists():
            kept[name] = {"prompt": rows[name]["prompt"], "seed": rows[name]["seed"], "pieces": pack_strips(name, Image.open(art / f"{name}.png").convert("RGB"))}
    (OUT / "provenance.json").write_text(json.dumps({"model": "Qwen-Image", "tool": "tools/art/qwen.py, tools/art/pack_candy.py", "liquids": "Painted frame by frame by tools/art/paint_syrup.py, without a model.", "pictures": kept}, ensure_ascii=False, indent=1) + "\n", encoding="utf8")
    print(len(kept), "sources,", sum(path.stat().st_size for path in OUT.glob("*.webp")) // 1024, "KB")


if __name__ == "__main__":
    main()
