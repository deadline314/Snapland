"""Pack the painted people of the circus games and the parts of the photo booth faces.

    python tools/art/pack_cast.py <folder with the masters and jobs.json> [cast|faces]

cast:  clown_a, clown_b, host_b and king_b (the first drafts with a prop put right), each a row of poses on a transparent sheet
       -> assets/minigames/cast/stage-cast.webp/.json, cells of x, y, width, height,
       middle of the soles and height of that person standing, soles on the lower edge.
faces: head, hair, eyes and mouth -> assets/minigames/cast/funhouse-faces.webp in the
       layout of game/minigames/arcade/funhouse_faces.gd (three pixels a face unit).
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageEnhance
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).resolve().parent))
from pack_residents import ROOT, figures, shrink, sole, tidy  # noqa: E402

TARGET = ROOT / "assets/minigames/cast"
TALL = 168
GAP = 4
PEOPLE = {
    "clown_a": ["clown_ready", "clown_catch", "clown_pie", "clown_dizzy"],
    "clown_b": ["clown_calm", "clown_worried", "clown_shock", "clown_ball"],
    "host_b": ["host_quiet", "host_talk", "host_sweat"],
    "king_b": ["king_proud", "king_tada", "king_sorry"],
}
DETAIL = 3
WIDE, HEAD = 32, 36
BANDS = {"hair": 24, "eyes": 8, "mouth": 9}
# Width and height of each part in face units, what colour it is made of, and its wrong colour.
PARTS = {
    "hair": [(30, 22, "hue", "#7ab8e6"), (31, 23.5, "hue", "#9a78d0"), (31, 23.5, "hue", "#f29ac0"), (30, 24, "hue", "#a5cf5c"), (31, 23, "hue", "#f0a45c"), (29, 24, "hue", "#4fb3a4")],
    "eyes": [(16, 6, "line", "#4a8df0"), (15.5, 3, "line", "#e0559a"), (17, 6, "line", "#e0483e"), (16.5, 6.5, "hue", "#55c4e0"), (17.5, 7, "hue", "#f2934a"), (16.5, 6, "hue", "#63bd66")],
    "mouth": [(7.5, 6, "hue", "#3a6ff2"), (9.5, 3.6, "line", "#4faa45"), (13, 4.2, "hue", "#5a86f0"), (7.5, 4.2, "hue", "#9a5be0"), (9.5, 3.4, "line", "#e8742c"), (7.5, 7.5, "hue", "#ff7fb0")],
}


def solid(path: Path) -> np.ndarray:
    art = np.asarray(Image.open(path).convert("RGBA")).copy()
    art[..., 3] = np.where(art[..., 3] > 118, 255, 0)
    art[art[..., 3] == 0] = 0
    return art


def grounded(art: np.ndarray) -> np.ndarray:
    """Without the grey-blue shadow a master may have painted under the shoes; games draw their own."""
    rows = np.where((art[..., 3] > 0).any(axis=1))[0]
    red, green, blue = (art[..., part].astype(int) for part in range(3))
    shade = (abs(red - green) < 14) & (blue - red > 8) & (blue - red < 60) & (red > 84) & (red < 180)
    shade[: rows[-1] - round((rows[-1] - rows[0]) * 0.09)] = False
    out = art.copy()
    out[ndimage.binary_dilation(shade, iterations=1) & (red + green + blue > 230) & (blue >= red)] = 0
    return out


def cast(folder: Path) -> None:
    cells, sheet_cells = {}, []
    for name, poses in PEOPLE.items():
        found = figures(grounded(solid(folder / f"{name}.png")), len(poses))
        first = np.where(found[0][..., 3].any(axis=1))[0]
        factor = TALL / (first[-1] + 1 - first[0])
        for pose, layer in zip(poses, found):
            sheet_cells.append((pose, Image.fromarray(tidy(np.asarray(shrink(layer, factor)), True))))
    # The king pressed flat: his outline in paper white.
    flat = np.asarray(dict(sheet_cells)["king_proud"]).copy()
    flat[flat[..., 3] > 0, :3] = (243, 232, 207)
    sheet_cells.append(("king_print", Image.fromarray(flat)))
    x, y, row, wide = GAP, GAP, 0, 1024
    places = {}
    for pose, cell in sheet_cells:
        if x + cell.width + GAP > wide:
            x, y, row = GAP, y + row + GAP, 0
        places[pose] = (x, y)
        cells[pose] = [x, y, cell.width, cell.height, sole(cell), TALL]
        x, row = x + cell.width + GAP, max(row, cell.height)
    sheet = Image.new("RGBA", (wide, y + row + GAP))
    for pose, cell in sheet_cells:
        sheet.paste(cell, places[pose])
    sheet.save(TARGET / "stage-cast.webp", lossless=True, method=6)
    (TARGET / "stage-cast.json").write_text(json.dumps({"cells": cells}, indent=1) + "\n", encoding="utf-8", newline="\n")
    print("cast", sheet.size)


def pieces(art: np.ndarray, wanted: int) -> list[np.ndarray]:
    """The separate things on a sheet, row by row; what lies close together is one thing."""
    mask = art[..., 3] > 0
    # Columns by rows as asked for in the prompt: three rows of two, or two rows of three.
    down = 2 if art.shape[1] / art.shape[0] > 1.4 else 3
    across = wanted // down
    parts, count = ndimage.label(mask)
    centres = ndimage.center_of_mass(mask, parts, np.arange(1, count + 1))
    sizes = ndimage.sum_labels(mask, parts, np.arange(1, count + 1))
    out = [np.zeros_like(art) for _ in range(wanted)]
    for index, ((cy, cx), size) in enumerate(zip(centres, sizes), 1):
        if size < 60:
            continue
        slot = min(down - 1, int(cy * down / art.shape[0])) * across + min(across - 1, int(cx * across / art.shape[1]))
        out[slot][parts == index] = art[parts == index]
    return out


def fit(layer: np.ndarray, width: float, height: float) -> Image.Image:
    rows, columns = np.where(layer[..., 3] > 0)
    whole = Image.fromarray(layer).crop((columns.min(), rows.min(), columns.max() + 1, rows.max() + 1))
    small = np.asarray(whole.convert("RGBa").resize((round(width * DETAIL), round(height * DETAIL)), Image.Resampling.BOX).convert("RGBA")).copy()
    small[..., 3] = np.where(small[..., 3] > 118, 255, 0)
    small[small[..., 3] == 0] = 0
    return Image.fromarray(small)


def wrong(part: Image.Image, made_of: str, colour: str) -> Image.Image:
    art = np.asarray(part).copy()
    rgb = art[..., :3].astype(np.float32) / 255
    high, low = rgb.max(axis=2), rgb.min(axis=2)
    strong = (high - low) / np.where(high > 0, high, 1)
    there = art[..., 3] > 0
    goal = np.array([int(colour[at:at + 2], 16) for at in (1, 3, 5)], np.float32) / 255
    if made_of == "line":
        # Thin or black parts change altogether, only the shine stays.
        spot, light = there & (high < 0.75), 0.68 + high * 0.6
    else:
        # Every tone of the part's own hue, however pale; ribbons and flowers keep theirs.
        turn = np.asarray(part.convert("RGB").convert("HSV"))[..., 0].astype(int)
        sure = there & (strong > 0.2) & (high > 0.25)
        main = int(np.bincount(turn[sure], minlength=256).argmax())
        away = np.abs((turn - main + 128) % 256 - 128)
        spot = there & (strong > 0.07) & (away < 22)
        light = high / max(0.4, float(np.percentile(high[spot], 80)))
    art[spot, :3] = (goal * light[spot][:, None].clip(0, 1.15) * 255).clip(0, 255)
    return Image.fromarray(art)


def faces(folder: Path) -> None:
    unit = WIDE * DETAIL
    sheet = Image.new("RGBA", (unit * 12, (sum(BANDS.values()) + 1 + HEAD) * DETAIL))
    top = 0
    for band, tall in BANDS.items():
        for number, (layer, (width, height, made_of, colour)) in enumerate(zip(pieces(solid(folder / f"{band}.png"), 6), PARTS[band])):
            part = fit(layer, width, height)
            # Hair and eyes rest on the lower edge of their band, mouths hang from the upper one.
            drop = tall * DETAIL - part.height if band != "mouth" else (6 * DETAIL - part.height) // 2 + DETAIL
            for shift, art in ((0, part), (6, wrong(part, made_of, colour))):
                sheet.paste(art, ((number + shift) * unit + (unit - part.width) // 2, top * DETAIL + drop))
        top += tall
    layer = solid(folder / "head.png")
    rows, columns = np.where(layer[..., 3] > 0)
    share = (columns.max() - columns.min()) / (rows.max() - rows.min())
    head = fit(layer, 28.0, 28.0 / share)
    sheet.paste(head, ((unit - head.width) // 2, (top + 1 + HEAD) * DETAIL - head.height))
    # As faded as the rest of the park.
    alpha = sheet.getchannel("A")
    sheet = ImageEnhance.Color(sheet.convert("RGB")).enhance(0.84).convert("RGBA")
    sheet.putalpha(alpha)
    sheet.save(TARGET / "funhouse-faces.webp", lossless=True, method=6)
    print("faces", sheet.size)


def main() -> None:
    folder = Path(sys.argv[1])
    TARGET.mkdir(parents=True, exist_ok=True)
    for step in sys.argv[2:] or ["cast", "faces"]:
        {"cast": cast, "faces": faces}[step](folder)
    jobs = json.loads((folder / "jobs.json").read_text(encoding="utf-8"))
    (TARGET / "provenance.json").write_text(json.dumps({
        "model": "Qwen Image 2.1 (local, tools/art/qwen.py)", "date": "2026-12-24", "packed_by": "tools/art/pack_cast.py",
        "pictures": {job["name"]: {key: job[key] for key in ("prompt", "seed", "w", "h")} for job in jobs},
    }, indent=1) + "\n", encoding="utf-8", newline="\n")


if __name__ == "__main__":
    main()
