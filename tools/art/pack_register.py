"""Pack the 311 small grey faces of the shift register (assets/ui/register-faces.webp).

The people are the ones the player's stickers bring back: 180 names, cut from their
own sheets, and the same drawings again in another pose for the rest. The picture
is grey; the stage gives it the colour of the lamp behind it.

    python tools/art/pack_register.py
"""
from __future__ import annotations

import json
import random
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
PEOPLE = ROOT / "game/data/homecomers.json"
SHEETS = ROOT / "assets/characters/homecomers"
OUT = ROOT / "assets/ui/register-faces.webp"
CELL = (42, 60)
COLUMNS, ROWS, FACES = 24, 13, 311
CARD = 206.0
INK = 26.0


def faces(table: dict) -> list[tuple[str, str, bool]]:
    """(look, cell, mirrored) for everyone, nobody next to somebody with the same drawing."""
    named = [(row["look"], "look", False) for zone in table["people"].values() for row in zone]
    spare = [(f"{look}_{shade}", "own", True) for look in table["looks"] for shade in range(3) if (SHEETS / f"{look}_{shade}.webp").exists()]
    spare += [(f"{look}_{shade}", "look", True) for look in table["looks"] for shade in range(3) if (SHEETS / f"{look}_{shade}.webp").exists()]
    rng = random.Random(312)
    rng.shuffle(spare)
    pool = named + spare[:FACES - len(named)]
    rng.shuffle(pool)
    kind = lambda look: table["looks"][look.split("_")[0]].get("like", look.split("_")[0])
    placed: list[tuple[str, str, bool]] = []
    while pool:
        at = len(placed)
        near = {kind(placed[i][0]) for i in (at - 1, at - 2, at - COLUMNS, at - COLUMNS + 1, at - COLUMNS - 1) if 0 <= i < at}
        choice = next((i for i, face in enumerate(pool) if kind(face[0]) not in near), 0)
        placed.append(pool.pop(choice))
    return placed


def portrait(table: dict, look: str, cell: str, mirrored: bool) -> Image.Image:
    left, top, width, height, foot = table["looks"][look.split("_")[0]]["cells"][cell]
    sheet = Image.open(SHEETS / f"{look}.webp").convert("RGBA")
    person = sheet.crop((left, top, left + width, top + height))
    alpha = np.asarray(person)[:, :, 3]
    # The head: middle of what is painted in the top fifth.
    columns = np.nonzero(alpha[: max(1, height // 5)].max(0) > 96)[0]
    middle = (columns[0] + columns[-1]) / 2 if len(columns) else foot
    tall = height * 0.66
    wide = tall * CELL[0] / CELL[1]
    box = (round(middle - wide / 2), round(-tall * 0.06), round(middle + wide / 2), round(tall * 0.94))
    small = person.crop(box).resize(CELL, Image.LANCZOS)
    if mirrored:
        small = small.transpose(Image.FLIP_LEFT_RIGHT)
    pixels = np.asarray(small, dtype=float)
    grey = pixels[:, :, :3] @ (0.3, 0.59, 0.11)
    share = pixels[:, :, 3:4][:, :, 0] / 255.0
    # The paper of the card is the brightest thing: the lamp stands behind it.
    ramp = np.linspace(1.0, 0.84, CELL[1])[:, None]
    face = INK + (grey - 20.0) * 0.86
    out = CARD * ramp * (1.0 - share) + np.clip(face, 18, 236) * share
    return Image.fromarray(out.clip(0, 255).astype("uint8"), "L")


def main() -> None:
    table = json.loads(PEOPLE.read_text(encoding="utf-8"))
    board = Image.new("L", (CELL[0] * COLUMNS, CELL[1] * ROWS), 0)
    for number, face in enumerate(faces(table)):
        board.paste(portrait(table, *face), (number % COLUMNS * CELL[0], number // COLUMNS * CELL[1]))
    board.convert("RGB").save(OUT, quality=88, method=6)
    print(OUT, board.size, OUT.stat().st_size // 1024, "KB")


if __name__ == "__main__":
    main()
