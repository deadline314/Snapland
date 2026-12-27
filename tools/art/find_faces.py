"""Where everybody's face is in their own picture, for stamps that are worn.

    python tools/art/find_faces.py [preview.png]

Writes game/data/faces.json: person or look -> [x, y, width of the head, how far
it goes up from there], all in shares of that picture's height; x and y are
measured from its top left corner. Run it
again after the people have been packed anew.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "game/data/faces.json"
# Pictures the measuring cannot read: a balloon above the head, a pink bear at the cheek.
BY_HAND = {"apiao": [0.165, 0.535, 0.16, 0.09], "h20": [0.38, 0.3, 0.42, 0.29]}
GROUPS = [("residents", "people", "look", 0.05, 0.32), ("homecomers", "looks", "pose", 0.05, 0.42)]


def measure(picture: Image.Image, low: float, high: float) -> list[float] | None:
    pixels = np.asarray(picture.convert("RGBA")).astype(int)
    tall = pixels.shape[0]
    top = pixels[int(tall * low):int(tall * high)]
    red, green, blue, alpha = (top[..., index] for index in range(4))
    skin = (alpha > 200) & (red > 150) & (green > 95) & (blue > 60) & (red - blue > 20) & (red >= green) & (red - green < 95)
    rows, columns = np.nonzero(skin)
    if len(rows) < 30:
        return None
    middle = float(np.median(columns))
    level = float(np.median(rows)) + int(tall * low)
    # The head is as wide as what is drawn round the face, hair and all, but
    # never as wide as raised arms or a hat's brim.
    line = pixels[int(level), :, 3] > 100
    left = right = int(middle)
    while left > 0 and line[left - 1]:
        left -= 1
    while right < len(line) - 1 and line[right + 1]:
        right += 1
    half = min(middle - left, right - middle)
    above = np.nonzero(pixels[:int(level), int(middle), 3] > 100)[0]
    return [middle / tall, level / tall, half * 2 / tall, (level - above[0]) / tall]


def main() -> None:
    found: dict[str, list[float]] = {}
    preview = []
    for name, group, cell, low, high in GROUPS:
        rows = json.loads((ROOT / f"game/data/{name}.json").read_text(encoding="utf-8"))[group]
        for person, row in rows.items():
            files = sorted((ROOT / f"assets/characters/{name}").glob(f"{person}*.webp"))
            files = [file for file in files if file.stem == person or file.stem.startswith(person + "_")]
            if not files:
                continue
            x, y, wide, tall = row["cells"][cell][:4]
            picture = Image.open(files[0]).convert("RGBA").crop((x, y, x + wide, y + tall))
            face = BY_HAND.get(person) or measure(picture, low, high)
            if face is None:
                print("no face:", person)
                continue
            limits = (0.17, 0.26) if name == "residents" else (0.36, 0.5)
            face[2] = min(max(face[2], limits[0]), limits[1])
            found[person] = [round(value, 3) for value in face]
            preview.append((picture, found[person]))
    # The same people in the seats of the rides.
    for file in sorted((ROOT / "assets/characters/riders").glob("*.webp")):
        picture = Image.open(file).convert("RGBA")
        face = measure(picture, 0.05, 0.42)
        if face is None:
            print("no face:", file.name)
            continue
        face[2] = min(max(face[2], 0.22), 0.4)
        found["sit:" + file.stem] = [round(value, 3) for value in face]
        preview.append((picture, found["sit:" + file.stem]))
    OUT.write_text(json.dumps(found, ensure_ascii=False, separators=(",", ":")).replace("],", "],\n") + "\n", encoding="utf-8", newline="\n")
    print(len(found), "faces")
    if len(sys.argv) > 1:
        sheet = Image.new("RGB", (1800, 250 * (1 + (len(preview) - 1) // 14)), (90, 110, 130))
        pen = ImageDraw.Draw(sheet)
        for number, (picture, (x, y, wide, _up)) in enumerate(preview):
            left, top = number % 14 * 128, number // 14 * 250
            sheet.paste(picture, (left, top), picture)
            tall = picture.height
            pen.ellipse((left + (x - wide / 2) * tall, top + (y - wide / 2) * tall, left + (x + wide / 2) * tall, top + (y + wide / 2) * tall), outline=(255, 40, 60), width=2)
        sheet.save(sys.argv[1])


if __name__ == "__main__":
    main()
