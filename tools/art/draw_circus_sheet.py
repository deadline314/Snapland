"""Draw the picture sheet of the mirror circus: a pictogram for every game's
console screen and the people behind the one-way glass.

    python tools/art/draw_circus_sheet.py

Everything is white on black; monitor_bank.gdshader supplies colour, scan lines
and faults. Output: assets/world/circus-sheet.png and .json (crops in pixels).
"""
from __future__ import annotations

import json
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
WIDE, TALL = 64, 48
FULL, HALF, DIM = 255, 150, 70


def man(pen: ImageDraw.ImageDraw, x: int, y: int, arms: str = "down", tone: int = FULL) -> None:
    """A figure 17 pixels tall standing at (x, y)."""
    pen.ellipse((x - 3, y - 17, x + 3, y - 11), fill=tone)
    pen.rectangle((x - 2, y - 10, x + 2, y - 4), fill=tone)
    pen.line((x - 1, y - 4, x - 3, y), fill=tone, width=2)
    pen.line((x + 1, y - 4, x + 3, y), fill=tone, width=2)
    reach = {"down": ((-6, -4), (6, -4)), "up": ((-6, -16), (6, -16)), "out": ((-9, -10), (9, -10)), "wave": ((-6, -4), (7, -17))}[arms]
    for side, end in zip((-2, 2), reach):
        pen.line((x + side, y - 9, x + end[0], y + end[1]), fill=tone, width=2)


def scenes(pen):  # game-051: which backdrop belongs in the frame
    pen.rectangle((6, 8, 57, 40), outline=FULL, width=2)
    pen.polygon([(10, 37), (22, 20), (32, 37)], fill=HALF)
    pen.ellipse((40, 13, 49, 22), fill=FULL)
    pen.line((33, 9, 33, 39), fill=DIM, width=2)
    pen.rectangle((38, 28, 52, 37), fill=HALF)


def saucers(pen):  # game-052: catch the disc inside the ring
    pen.ellipse((18, 18, 45, 44), outline=HALF, width=2)
    pen.ellipse((20, 9, 44, 17), fill=FULL)
    pen.ellipse((27, 5, 37, 12), fill=FULL)
    for x in (12, 52):
        pen.line((x, 6, x, 14), fill=DIM, width=2)


def hats(pen):  # game-053: a loop drops over things in a hat
    pen.rectangle((20, 20, 44, 38), fill=FULL)
    pen.rectangle((12, 37, 52, 41), fill=FULL)
    pen.rectangle((20, 32, 44, 34), fill=DIM)
    pen.ellipse((24, 5, 40, 13), outline=FULL, width=2)
    pen.line((32, 0, 32, 5), fill=HALF, width=1)


def spotlight(pen):  # game-054: step where the light goes
    pen.polygon([(10, 2), (18, 2), (50, 38), (22, 38)], fill=DIM)
    pen.ellipse((20, 33, 52, 44), fill=HALF)
    man(pen, 36, 40, "wave")


def cannon(pen):  # game-055: hold, then fire
    pen.polygon([(8, 30), (16, 40), (36, 24), (29, 14)], fill=FULL)
    pen.ellipse((8, 30, 24, 45), fill=FULL)
    pen.ellipse((13, 35, 19, 40), fill=0)
    for step, x in enumerate((42, 48, 54)):
        pen.ellipse((x - 1, 13 - step, x + 1, 15 - step), fill=HALF)
    pen.ellipse((37, 11, 43, 17), fill=FULL)


def mirrors(pen):  # game-056: fold the beam onto the balloon
    pen.line((4, 38, 24, 38, 24, 12, 44, 12), fill=HALF, width=2)
    pen.line((18, 44, 30, 32), fill=FULL, width=3)
    pen.line((18, 18, 30, 6), fill=FULL, width=3)
    pen.ellipse((44, 5, 57, 20), fill=FULL)
    pen.line((50, 20, 48, 30), fill=HALF, width=1)


def rope(pen):  # game-057: keep the balance
    pen.line((2, 37, 61, 37), fill=FULL, width=2)
    man(pen, 32, 36, "out")
    pen.line((14, 30, 50, 24), fill=HALF, width=2)
    for x in (4, 59):
        pen.line((x, 37, x, 47), fill=DIM, width=2)


def wave(pen):  # game-058: stand up when the wave arrives
    for index, x in enumerate((10, 21, 32, 43, 54)):
        lift = (0, 5, 11, 5, 0)[index]
        man(pen, x, 42 - lift, "up" if lift > 8 else "down", FULL if lift > 8 else HALF)
    pen.rectangle((2, 42, 61, 47), fill=DIM)


def shadows(pen):  # game-059: hold the same shape with your hands
    pen.ellipse((8, 2, 56, 46), fill=DIM)
    pen.polygon([(20, 34), (24, 20), (21, 9), (28, 17), (33, 8), (35, 19), (46, 24), (46, 28), (36, 30), (40, 36)], fill=FULL)
    pen.rectangle((29, 21, 31, 23), fill=0)


def finale(pen):  # game-060: turn on the drum
    pen.arc((14, 6, 50, 42), 30, 320, fill=HALF, width=3)
    pen.polygon([(50, 30), (56, 22), (44, 21)], fill=HALF)
    man(pen, 32, 34, "up")


GAMES = {"game-051": scenes, "game-052": saucers, "game-053": hats, "game-054": spotlight, "game-055": cannon,
         "game-056": mirrors, "game-057": rope, "game-058": wave, "game-059": shadows, "game-060": finale}


def watchers() -> Image.Image:
    """Three people at a desk behind glass, lit by their screens; one stands."""
    wide, tall = 216, 56
    picture = Image.new("L", (wide, tall), 26)
    pen = ImageDraw.Draw(picture)
    for x in range(0, wide, 20):
        pen.line((x, 0, x, 30), fill=34)
    for x, y, shown in ((36, 8, 60), (68, 6, 90), (112, 9, 60), (142, 6, 80), (172, 10, 55)):
        pen.rectangle((x, y, x + 22, y + 13), fill=shown)
        for row in range(3):
            pen.line((x + 3, y + 3 + row * 4, x + 9 + (row * 5) % 9, y + 3 + row * 4), fill=150)
    for x, height, tone in ((28, 30, 8), (98, 28, 12), (194, 44, 6)):
        top = tall - 8 - height
        pen.ellipse((x - 6, top, x + 6, top + 13), fill=tone)
        pen.polygon([(x - 15, tall), (x - 12, top + 17), (x, top + 12), (x + 12, top + 17), (x + 15, tall)], fill=tone)
        # Headset and the edge the screens catch.
        pen.arc((x - 8, top - 2, x + 8, top + 12), 190, 350, fill=95)
        pen.line((x + 12, top + 18, x + 14, tall), fill=80)
    pen.rectangle((0, tall - 9, wide, tall), fill=48)
    pen.line((0, tall - 9, wide, tall - 9), fill=140)
    for x in range(6, wide, 13):
        pen.point((x, tall - 5), fill=220)
    pen.rectangle((140, tall - 14, 144, tall - 9), fill=190)
    return picture


def main() -> None:
    columns = 4
    sheet = Image.new("L", (columns * (WIDE + 2), 3 * (TALL + 2) + 58), 0)
    crops = {}
    for index, (name, draw) in enumerate(GAMES.items()):
        x, y = index % columns * (WIDE + 2), index // columns * (TALL + 2)
        icon = Image.new("L", (WIDE, TALL), 14)
        draw(ImageDraw.Draw(icon))
        sheet.paste(icon, (x, y))
        # The screens are nearly square, so the margins stay out.
        crops[name] = [x + 4, y, WIDE - 8, TALL]
    room = watchers()
    y = 3 * (TALL + 2)
    sheet.paste(room, (0, y))
    crops["watchers"] = [0, y, room.width, room.height]
    out = ROOT / "assets/world/circus-sheet.png"
    sheet.convert("RGB").save(out, optimize=True)
    out.with_suffix(".json").write_text(json.dumps(crops, indent=1) + "\n", encoding="utf-8", newline="\n")
    print(out, sheet.size, out.stat().st_size, "bytes")


if __name__ == "__main__":
    main()
