"""Paint the two ribbons 小角 ties over the lens on the avenue arch, as pixel art.

    python tools/art/paint_ribbon.py

One sheet, coral above mustard; each repeats along its length. Every colour has four
tones: woven threads, soft folds across the cloth, a cream or teal stripe, stitching
along both edges and a row of stars or dots with its own shaded side.
"""
import math
import random
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
WIDE, TALL = 96, 48
STAR = ["...x...", "...x...", "xxxxxxx", ".xxxxx.", "..xxx..", ".xx.xx.", ".x...x."]
DOT = [".xxx.", "xxxxx", "xxxxx", "xxxxx", ".xxx."]
# Darkest to lightest.
CORAL = ["#7d2f35", "#a8433f", "#c95a4a", "#de7a5f"]
CREAM = ["#a88f6c", "#cdb68c", "#e8d6ae", "#f7ebca"]
GOLD = ["#7f5a26", "#ad7f33", "#d6a545", "#f0cd74"]
MUSTARD = ["#8a5c25", "#b67f31", "#d6a145", "#e9c069"]
TEAL = ["#1f444c", "#2c6068", "#3f7f83", "#62a19c"]


def rgb(code: str) -> tuple[int, int, int]:
    return tuple(int(code[at:at + 2], 16) for at in (1, 3, 5))


def strip(cloth: list[str], stripe: list[str], thread: list[str], mark: list[str], ink: list[str], seed: int) -> Image.Image:
    dice = random.Random(seed)
    folds = [(dice.randrange(WIDE), dice.uniform(-0.5, 0.5), dice.uniform(3.5, 7.0), dice.choice([-1.0, 1.0, 1.2])) for _ in range(7)]
    marks = {}
    for index in range(4):
        left, top = index * WIDE // 4 + 9, TALL // 2 - len(mark) // 2 + (index % 2)
        for y, row in enumerate(mark):
            for x, dot in enumerate(row):
                if dot == "x":
                    marks[(left + x, top + y)] = 1 if y < len(mark) // 2 else 0
                    marks.setdefault((left + x + 1, top + y + 1), -1)
    made = Image.new("RGB", (WIDE, TALL))
    for y in range(TALL):
        edge = min(y, TALL - 1 - y)
        for x in range(WIDE):
            light = 1.84 + 0.13 * math.cos((y / TALL - 0.35) * math.pi * 2)
            for at, lean, width, deep in folds:
                away = (x - at - lean * (y - TALL / 2) + WIDE / 2) % WIDE - WIDE / 2
                # A lit side, a shaded side, and nothing beyond the fold.
                light += deep * 0.95 * math.sin(max(-1.0, min(1.0, away / width)) * math.pi) * (0.55 + 0.45 * math.cos(y / 9.0 + at))
            weave = 0.32 if (x + y // 2) % 4 < 2 else -0.14
            weave += -0.25 if (x * 7 + y * 13 + seed) % 29 == 0 else 0.0
            tones = cloth
            if 4 <= edge <= 8:
                tones = stripe
            if edge == 0:
                light -= 1.1
            elif edge == 2 and x % 6 < 4:
                tones, light = thread, light + (0.6 if x % 6 == 1 else 0.1)
            elif edge in (3, 9):
                light -= 0.75
            spot = marks.get((x, y))
            if spot is not None and spot >= 0:
                tones, light = ink, light + 0.45 * spot
            elif spot == -1:
                light -= 0.9
            made.putpixel((x, y), rgb(tones[max(0, min(3, int(light + weave)))]))
    return made


def main() -> None:
    sheet = Image.new("RGB", (WIDE, TALL * 2))
    sheet.paste(strip(CORAL, CREAM, GOLD, STAR, CREAM, 11), (0, 0))
    sheet.paste(strip(MUSTARD, TEAL, CREAM, DOT, TEAL, 23), (0, TALL))
    sheet.save(ROOT / "assets/world/arch-ribbon.webp", lossless=True)


if __name__ == "__main__":
    main()
