"""Turn chosen lesson shots into the pictures of the how-to pages.

    python tools/art/pack_lessons.py <folder with shots> <choices.json>

choices.json names one shot a step: {"game-052": ["a1", "b1"]}. The shots come from
game/review/lesson_shots.gd; null keeps the picture a step already has.
"""
import json
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]


def main() -> None:
    folder, choices = Path(sys.argv[1]), json.loads(Path(sys.argv[2]).read_text(encoding="utf-8"))
    lessons = {row["id"]: row for row in json.loads((ROOT / "game/data/tutorials.json").read_text(encoding="utf-8"))["lessons"]}
    total = 0
    for game, tags in choices.items():
        steps = lessons[game]["steps"]
        if len(tags) != len(steps):
            raise SystemExit(f"{game} has {len(steps)} steps, not {len(tags)}")
        for step, tag in zip(steps, tags):
            if tag is None:
                continue
            target = ROOT / step["image"].removeprefix("res://")
            art = Image.open(folder / f"{game}-{tag}.png").convert("RGB")
            if art.size != (1280, 720):
                art = art.resize((1280, 720), Image.Resampling.LANCZOS)
            art.quantize(128, Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).save(target, optimize=True)
            total += target.stat().st_size
    print(f"{sum(tag is not None for tags in choices.values() for tag in tags)} pictures, {total / 1e6:.1f} MB")


if __name__ == "__main__":
    main()
