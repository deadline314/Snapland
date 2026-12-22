"""Pack the painted parts any minigame scene may borrow (ART-126).

    python tools/art/pack_kit.py D:/Cache/snapland/art/kit jobs.json [more.json]

Pictures come from tools/art/qwen.py; one picture holds several parts. They land
on assets/minigames/kit/kit-sheet.webp with a JSON of boxes. game/minigames/stage_kit.gd
draws them at two design pixels per texel.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageEnhance
from scipy import ndimage

from pack_jobs import cut, shrink

OUT = Path(__file__).resolve().parents[2] / "assets/minigames/kit"
WIDE = 1024
COLOUR = 0.85
# picture: (columns, rows, [(part, height in texels), ...] in reading order; None skips a cell)
SHEETS: dict[str, tuple[int, int, list]] = {
    "kit_cols": (4, 1, [("pile", 150), ("lamp_post", 110), ("flag", 56), ("bar_upright", 110)]),
    "kit_items": (4, 2, [("hatch", 60), ("dock_top", 90), ("trolley", 46), ("truck_cab", 88), ("back_door", 92), None, ("bottle", 24), ("grapple", 22)]),
    "kit_items2": (4, 2, [("glove_arm", 110), ("cap", 18), ("steps", 90), ("horn", 26), ("lantern", 18), ("drain", 40), ("fish", 18), ("feather", 16)]),
    "mk_a": (4, 2, [("bag", 38), ("bag_wet", 38), ("coin", 30), ("fist_flick", 78), ("brush", 40), ("ladle", 22), ("bowl_soup", 24), ("tray_side", 10)]),
    "mk_b": (4, 2, [("stall_shut", 72), ("stall_open", 72), ("alcove", 150), ("shutter", 130), ("pancake", 70), ("flame", 70), ("flame_low", 54), ("shoe", 18)]),
    "mk_c": (2, 2, [("sweeper", 150), ("block", 150), ("truck_bed", 38), ("awning", 44)]),
    "mk_d": (2, 2, [("towel", 128), ("umbrella_shut", 36), ("puddle", 76), ("steel_top", 150)]),
    "kt_a": (4, 2, [("kite", 48), ("hoop", 52), ("skiff", 24), ("pearl", 17), ("hole", 40), ("cage_lamp", 12), ("rope_ladder", 130), ("big_pole", 130)]),
    "kt_b": (4, 2, [("pillow", 40), ("drums", 60), ("pennant", 40), ("call_box", 30), ("bust_0", 40), ("bust_1", 40), ("bust_2", 40), ("bust_3", 40)]),
    "kt_c": (4, 2, [(f"walker_{index}", 27) for index in range(8)]),
    "kt_d": (4, 2, [("planter", 40), ("street_lamp", 92), ("stall_small", 40), ("signal", 62), ("stretcher", 12), ("bollard", 14), ("road_paint", 8), ("studs", 12)]),
    "kt_e": (4, 2, [("dial", 60), ("landing_pad", 26), ("bunting", 18), ("spring", 18), ("net", 84), ("camera", 38), ("tripod", 60), ("pickets", 48)]),
    "kt_f": (4, 1, [("cloud_ball", 60), ("propeller", 60), ("pump_handle", 40), ("hose_coil", 30)]),
    "kt_g": (2, 2, [("islet", 90), ("cloud_bank", 60), ("cloud_small", 44), ("flipper", 26)]),
    "ferry": (1, 1, [("ferry", 92)]),
    "ridge": (1, 1, [("ridge", 107)]),
}
# Strips run edge to edge; found from top to bottom.
ROWS: dict[str, list] = {
    "kit_rows": [("jetty", 22), ("quay", 30), ("rope", 6), ("tube", 9), ("girder", 20)],
    "kit_rows2": [("chain", 12), ("cable", 4), ("gutter", 14)],
    "mk_rows": [("pole", 6), ("noodles", 7), ("syrup", 8), ("awning_edge", 8)],
}
# Whole pictures behind a scene, each its own file: size in texels.
BACKS: dict[str, tuple[int, int]] = {"bay": (640, 360), "room": (640, 360), "cabaret": (640, 360), "linen": (256, 192), "skypark": (640, 360), "rockface": (256, 256),
    "asphalt": (512, 384), "flagstone": (512, 384)}
# Surfaces that repeat: the share of the picture that is used, and whether each
# direction is mirrored so no seam shows.
TILES: dict[str, tuple[tuple[float, float, float, float], bool]] = {"linen": ((0.05, 0.12, 0.95, 0.9), False),
    "rockface": ((0.02, 0.24, 0.98, 0.88), True), "asphalt": ((0.24, 0.2, 0.97, 0.97), True), "flagstone": ((0.03, 0.03, 0.97, 0.97), True)}
# Cut-open liquids: size in texels.
SEAS: dict[str, tuple[str, tuple[int, int]]] = {"kit_sea": ("sea_night", (640, 130)), "kit_mud": ("mud", (640, 60))}


# The share of the painted figure that is used: left, top, right, bottom.
# Passengers lean on a rail; the lorry lends only its cab.
PART_OF = {**{f"bust_{index}": (0, 0, 1, 0.52) for index in range(4)}, "truck_cab": (0.66, 0, 1, 1), "dial": (0, 0, 1, 0.8), "camera": (0, 0, 1, 0.64)}
# Pale things on pale paper: holes the cut-out leaves in them are closed again.
PALE = {"towel", "pennant", "road_paint", "feather"}
# Paler still, told from the paper only by a close look.
FAINT = {"road_paint", "feather"}
# White and round: cut by shape. Middle and radii as shares of the sheet, then how
# deep the outline billows.
ROUND = {"pearl": (0.8688, 0.2855, 0.0425, 0.0552, 0.0), "cloud_ball": (0.1440, 0.5150, 0.1035, 0.2640, 0.035)}
# White in its own right: never swept for scraps of paper.
WHITE = PALE | {"pillow", "glove_arm", "feather", "fish", "brush", "steel_top", "studs", "stretcher", "kite", "walker_6", "dial", "pickets", "landing_pad", "bunting", "pearl", "cloud_ball"}
# Dark things whose outline still carries bright flecks of paper once shrunk.
# Value: how many texels deep to look.
SPECKED = {"cloud_bank": 3, "cloud_small": 3, "kerb": 1, "quay": 1}
# The cloth trim is painted rose; faded to the canvas it hangs from.
FADED = {"awning_edge": 0.25}


def clean(piece: Image.Image) -> Image.Image:
    """Paints out the magenta fringe the picture model leaves along dark outlines."""
    paint = np.asarray(piece.convert("RGBA")).astype(np.int16).copy()
    inside = ndimage.binary_erosion(paint[..., 3] > 0, iterations=5)
    red, green, blue = paint[..., 0], paint[..., 1], paint[..., 2]
    fringe = ~inside & (paint[..., 3] > 0) & (np.minimum(red, blue) - green > 18)
    paint[fringe, :3] = (green[fringe] * 0.7).astype(np.int16)[:, None]
    return Image.fromarray(paint.astype(np.uint8), "RGBA")


def swept(piece: Image.Image, mesh: bool) -> Image.Image:
    """Drops leftover paper: patches seen through railings and between wheels, and the
    pale rim of the painted shadow a thing stands on."""
    paint = np.asarray(piece).copy()
    rgb = paint[..., :3].astype(np.int16)
    low, spread = rgb.min(axis=2), rgb.max(axis=2) - rgb.min(axis=2)
    marks, count = ndimage.label((low > 205) & (spread < 16) & (paint[..., 3] > 0))
    sizes = np.bincount(marks.ravel(), minlength=count + 1)
    paint[(marks > 0) & (sizes[marks] > (5 if mesh else 24)), 3] = 0
    scrap = (low > 95) & (spread < 45) & (paint[..., 3] > 0)
    scrap[:int(len(scrap) * 0.88)] = False
    clear = np.pad(paint[..., 3] == 0, 1, constant_values=True)
    marks, _ = ndimage.label(np.pad(scrap, 1) | clear)
    paint[scrap & (marks[1:-1, 1:-1] == marks[0, 0]), 3] = 0
    # Peel pale specks off the outline, a pixel at a time.
    solid = np.pad(paint[..., 3] > 0, 1)
    pale = np.pad((low > 150) & (spread < 30), 1)
    for _ in range(5):
        solid &= ~(pale & ndimage.binary_dilation(~solid))
    # Then the soft blue shadow on the paper, however wide it is.
    bluish = rgb[..., 2] - rgb[..., 0]
    cast = np.pad((low > 140) & (bluish > 2) & (bluish < 34), 1)
    for _ in range(70):
        solid &= ~(cast & ndimage.binary_dilation(~solid))
    paint[~solid[1:-1, 1:-1]] = 0
    return Image.fromarray(paint, "RGBA")


def peeled(piece: Image.Image, depth: int) -> Image.Image:
    paint = np.asarray(piece).copy()
    for _ in range(depth):
        open_air = ndimage.binary_dilation(np.pad(paint[..., 3] == 0, 1, constant_values=True), np.ones((3, 3)))[1:-1, 1:-1]
        paint[open_air & (paint[..., :3].min(axis=2) > 165), 3] = 0
    return Image.fromarray(paint, "RGBA")


def disc(picture: Image.Image, x: float, y: float, wide: float, tall: float, billow: float) -> Image.Image:
    down, across = np.mgrid[:picture.height, :picture.width]
    dx, dy = (across / picture.width - x) / wide, (down / picture.height - y) / tall
    turn = np.arctan2(dy, dx)
    inside = np.hypot(dx, dy) < 1 - billow * (1 + np.sin(turn * 9) * 0.6 + np.sin(turn * 14 + 1) * 0.4)
    found = Image.fromarray(np.dstack([np.asarray(picture), (inside * 255).astype(np.uint8)]), "RGBA")
    return found.crop(Image.fromarray(inside).getbbox())


def cells(picture: Image.Image, columns: int, rows: int, pale: list[bool | str]) -> list[Image.Image]:
    """Every part goes to the cell its middle lies in, however far it leans out."""
    whole = np.array(cut(picture, 0.8, trim=False))
    marks, count = ndimage.label(ndimage.binary_dilation(whole[..., 3] > 0, iterations=4))
    owner = np.zeros(count + 1, int)
    for index, (y, x) in enumerate(ndimage.center_of_mass(np.ones_like(marks), marks, range(1, count + 1)), 1):
        owner[index] = 1 + min(rows - 1, int(y * rows / marks.shape[0])) * columns + min(columns - 1, int(x * columns / marks.shape[1]))
    found = []
    for cell in range(1, columns * rows + 1):
        part = whole.copy()
        part[owner[marks] != cell] = 0
        if pale[cell - 1]:
            solid = part[..., 3] > 0
            if pale[cell - 1] == "faint":
                rgb = np.asarray(picture.convert("RGB")).astype(np.int16)
                line, column = divmod(cell - 1, columns)
                box = np.zeros_like(solid)
                box[line * len(solid) // rows:(line + 1) * len(solid) // rows, column * solid.shape[1] // columns:(column + 1) * solid.shape[1] // columns] = True
                near = ndimage.binary_opening(box & (np.abs(rgb - np.median(rgb[:8].reshape(-1, 3), axis=0)).max(axis=2) > 7), iterations=3)
                near, _ = ndimage.label(near)
                solid = near == np.bincount(near.ravel())[1:].argmax() + 1
            shape = ndimage.binary_fill_holes(ndimage.binary_closing(np.pad(solid, 40), np.ones((3, 3)), iterations=32))[40:-40, 40:-40]
            part = np.dstack([np.asarray(picture.convert("RGB")), (shape * 255).astype(np.uint8)])
            part[~shape] = 0
        image = Image.fromarray(part, "RGBA")
        found.append(image.crop(image.getbbox()) if image.getbbox() else image)
    return found


def bands(picture: Image.Image, count: int) -> list[Image.Image]:
    """Horizontal strips, from the top: the `count` thickest, each cut to the rows
    that are mostly paint. A strip that sags has no such rows and is pulled straight."""
    left, right = int(picture.width * 0.03), int(picture.width * 0.97)
    rgb = np.asarray(picture.convert("RGB")).astype(np.int16)
    paper = np.median(rgb[:8].reshape(-1, 3), axis=0)
    rgb = rgb[:, left:right]
    solid = np.abs(rgb - paper).max(axis=2) >= 30
    cover = solid.mean(axis=1)
    marks, runs = ndimage.label(cover > 0.02)
    spans = [np.where(marks == run)[0] for run in range(1, runs + 1)]
    spans = sorted(sorted(spans, key=len, reverse=True)[:count], key=lambda span: span[0])
    strips = []
    for span in spans:
        full = span[cover[span] > 0.45]
        rows = slice(span[0], span[-1] + 1)
        paint, mask = rgb[rows].astype(np.uint8), solid[rows]
        thick = np.median(mask.sum(axis=0))
        if len(full) >= thick * 0.6:
            keep = slice(max(0, full[0] - 6 - span[0]), full[-1] + 7 - span[0])
            paint, mask = paint[keep], mask[keep]
        else:
            tall = int(thick) + 8
            middle = (mask * np.arange(len(mask))[:, None]).sum(axis=0) / np.maximum(1, mask.sum(axis=0))
            middle = ndimage.median_filter(middle, 41)
            at = np.clip((middle - tall / 2).round().astype(int) + np.arange(tall)[:, None], 0, len(mask) - 1)
            across = np.arange(mask.shape[1])
            paint, mask = paint[at, across], mask[at, across]
        strips.append(Image.fromarray(np.dstack([paint, (mask * 255).astype(np.uint8)]), "RGBA"))
    return strips


def sea(picture: Image.Image, size: tuple[int, int]) -> Image.Image:
    """From the first row that is water all the way across, downwards."""
    rgb = np.asarray(picture.convert("RGB")).astype(np.int16)
    paper = np.median(rgb[:8].reshape(-1, 3), axis=0)
    wet = (np.abs(rgb - paper).max(axis=2) >= 26).mean(axis=1) > 0.6
    top = int(np.argmax(wet)) + 2
    tall = min(picture.height - top, picture.width * size[1] // size[0])
    return picture.convert("RGB").crop((0, top, picture.width, top + tall)).resize(size, Image.LANCZOS).convert("RGBA")


def main() -> None:
    art = Path(sys.argv[1])
    OUT.mkdir(parents=True, exist_ok=True)
    rows = {row["name"]: row for path in sys.argv[2:] for row in json.loads(Path(path).read_text(encoding="utf8"))}
    pieces: dict[str, Image.Image] = {}
    used = []
    for name in [*SEAS, *ROWS, *SHEETS]:
        source = art / f"{name}.png"
        if not source.exists():
            continue
        used.append(name)
        picture = Image.open(source).convert("RGB")
        if name in SEAS:
            pieces[SEAS[name][0]] = sea(picture, SEAS[name][1])
        elif name in ROWS:
            strips = bands(picture, len(ROWS[name]))
            for (part, height), strip in zip(ROWS[name], strips):
                pieces[part] = shrink(strip if part in FADED else clean(strip), height)
                if part == "quay":
                    # Its capstones alone, for a kerb seen from straight above.
                    pieces["kerb"] = shrink(clean(strip.crop((0, 0, strip.width, int(strip.height * 0.42)))), 11)
        else:
            columns, lines, parts = SHEETS[name]
            for part, figure in zip(parts, cells(picture, columns, lines, [part and ("faint" if part[0] in FAINT else part[0] in PALE) for part in parts])):
                if part and figure.getbbox():
                    if part[0] in ROUND:
                        figure = disc(picture, *ROUND[part[0]])
                    figure = figure if part[0] in PALE or part[0] in ROUND else clean(figure)
                    figure = figure if part[0] in WHITE else swept(figure, part[0] in {"net", "truck_bed", "rope_ladder"})
                    left, top, right, bottom = PART_OF.get(part[0], (0, 0, 1, 1))
                    figure = figure.crop((int(figure.width * left), int(figure.height * top), int(figure.width * right), int(figure.height * bottom)))
                    pieces[part[0]] = shrink(figure, part[1])
    if "islet" in pieces:
        # The same rock without its tree, for landing on.
        pieces["islet_bare"] = pieces["islet"].crop((0, int(pieces["islet"].height * 0.385), *pieces["islet"].size))
    for name in SPECKED.keys() & pieces.keys():
        pieces[name] = peeled(pieces[name], SPECKED[name])
    pieces = {name: ImageEnhance.Color(piece).enhance(FADED.get(name, COLOUR)) for name, piece in pieces.items()}
    for name, size in BACKS.items():
        source = art / f"{name}.png"
        if source.exists():
            used.append(name)
            back = Image.open(source).convert("RGB")
            if name in TILES:
                (left, top, right, bottom), sideways = TILES[name]
                back = back.crop((int(back.width * left), int(back.height * top), int(back.width * right), int(back.height * bottom)))
                half = np.asarray(back.resize((size[0] // 2 if sideways else size[0], size[1] // 2), Image.LANCZOS))
                half = np.hstack([half, half[:, ::-1]]) if sideways else half
                back = Image.fromarray(np.vstack([half, half[::-1]]))
            else:
                back = back.resize(size, Image.LANCZOS)
            ImageEnhance.Color(back).enhance(COLOUR).save(OUT / f"{name}.webp", quality=88, method=6)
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
    sheet.save(OUT / "kit-sheet.webp", lossless=True, method=6)
    (OUT / "kit-sheet.json").write_text(json.dumps({"pieces": boxes}) + "\n", encoding="utf8", newline="\n")
    made = {name: {"prompt": rows[name]["prompt"], "seed": rows[name]["seed"]} for name in used}
    (OUT / "provenance.json").write_text(json.dumps({"model": "Qwen-Image", "tool": "tools/art/qwen.py, tools/art/pack_kit.py", "pictures": made}, ensure_ascii=False, indent=1) + "\n", encoding="utf8", newline="\n")
    print(len(pieces), "parts", (OUT / "kit-sheet.webp").stat().st_size // 1024, "KB, sheet", sheet.size)


if __name__ == "__main__":
    main()
