"""The sixteen small photographs of where the missing people work, 4 x 4 in one sheet.

Every one is cut out of a picture that is already in the game, so nothing new is
painted here. The order is POST in game/combat/data/missing_names.gd.

    python tools/art/pack_workplaces.py
"""
from __future__ import annotations

import json
from pathlib import Path

from PIL import Image, ImageEnhance

ROOT = Path(__file__).resolve().parents[2]
SETS = "assets/minigames/backdrops/sets/"
CARDS = "assets/minigames/backdrops/"
FIGHTS = "assets/combat/sets/"
CELL = 132
# (what they do, source, box in it, how much brighter); a third value of
# (column, row, paper) is one drawing of a 5 x 3 sheet on coloured paper.
PLACES = [
    ("洗衣房", SETS + "hotel-laundry.webp", (0, 90, 180, 270), 1.15),
    ("剪票口", FIGHTS + "bg_road.webp", (165, 110, 415, 360), 1.35),
    ("鍋爐間", "assets/minigames/harbor/hatch_bg.webp", (190, 0, 450, 260), 1.6),
    ("摩天輪維修", FIGHTS + "bg_sky.webp", (420, 0, 780, 360), 1.3),
    ("糖漿線", "assets/minigames/candy/hall_bg.webp", (0, 110, 250, 360), 1.35),
    ("布景組", CARDS + "starlight-sets.webp", (0, 0, 470, 470), 1.0),
    ("夜班清潔", SETS + "hotel-corridor.webp", (140, 0, 500, 360), 1.1),
    ("船工", "assets/minigames/harbor/ledge_bg.webp", (30, 50, 340, 360), 1.6),
    ("氣球攤", SETS + "sky-dock.webp", (20, 20, 210, 210), 1.0),
    ("燈光組", SETS + "circus-ring.webp", (160, 0, 480, 320), 1.15),
    ("客房部", SETS + "hotel-dorm.webp", (390, 120, 630, 360), 1.15),
    ("配電室", FIGHTS + "bg_hotel.webp", (300, 20, 560, 280), 1.15),
    ("吉祥物組", CARDS + "postcard-errands.webp", (2, 1, (96, 142, 150)), 1.0),
    ("廣播室", CARDS + "postcard-coast.webp", (1, 0, (74, 98, 138)), 1.0),
    ("溫室", SETS + "garden-glass.webp", (0, 120, 240, 360), 1.15),
    ("票務", CARDS + "postcard-hills.webp", (2, 2, (150, 96, 88)), 1.0),
]


def _drawing(sheet: Image.Image, column: int, row: int, paper: tuple[int, int, int]) -> Image.Image:
    wide, tall = sheet.width / 5, sheet.height / 3
    cut = sheet.crop((round(column * wide), round(row * tall), round((column + 1) * wide), round((row + 1) * tall)))
    cut = cut.crop(cut.getchannel("A").getbbox())
    room = Image.new("RGBA", (round(max(cut.size) * 1.3),) * 2, (*paper, 255))
    room.alpha_composite(cut, ((room.width - cut.width) // 2, (room.height - cut.height) // 2))
    return room


def main() -> None:
    page = Image.new("RGB", (CELL * 4, CELL * 4))
    rows = {}
    for index, (post, source, box, light) in enumerate(PLACES):
        sheet = Image.open(ROOT / source).convert("RGBA")
        cut = _drawing(sheet, *box) if len(box) == 3 else sheet.crop(box)
        cut = ImageEnhance.Brightness(cut.convert("RGB").resize((CELL, CELL), Image.LANCZOS)).enhance(light)
        page.paste(cut, (index % 4 * CELL, index // 4 * CELL))
        rows[post] = {"cut_from": source, "box": box, "brighter": light}
    out = ROOT / "assets/ui/photo/workplaces.webp"
    page.save(out, quality=90, method=6)
    note = {"packed_by": "tools/art/pack_workplaces.py", "cell": CELL, "pictures": rows}
    out.with_name("workplaces-provenance.json").write_text(json.dumps(note, ensure_ascii=False, indent="\t") + "\n", encoding="utf-8", newline="\n")
    print(out, page.size, out.stat().st_size)


if __name__ == "__main__":
    main()
