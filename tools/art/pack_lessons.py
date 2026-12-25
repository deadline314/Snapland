"""Turn chosen lesson shots into the pictures of the how-to pages.

    python tools/art/pack_lessons.py <folder with shots> <choices.json>

choices.json names one shot a step: {"game-052": ["a1", "b1"]}. The shots come from
game/review/lesson_shots.gd; null keeps the picture a step already has.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]


def flat(art: Image.Image, colours: int = 192) -> Image.Image:
    """Few colours, but not only those of the large dark areas: each one counts by the
    square root of its area, so a small red camera stays red."""
    pixels = np.asarray(art).reshape(-1, 3)
    cells = (pixels >> 2).astype(int) @ np.array([1 << 12, 1 << 6, 1])
    _, where, area = np.unique(cells, return_inverse=True, return_counts=True)
    mean = np.stack([np.bincount(where, pixels[:, band]) / area for band in range(3)], axis=1)
    share = np.repeat(mean.round().astype(np.uint8), np.maximum(1, np.sqrt(area)).astype(int), axis=0)
    share = np.resize(share, (-(-len(share) // 256), 256, 3))
    palette = Image.fromarray(share).quantize(colours, Image.Quantize.MEDIANCUT, kmeans=3)
    return art.quantize(palette=palette, dither=Image.Dither.NONE)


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
            flat(art).save(target, optimize=True)
            total += target.stat().st_size
    print(f"{sum(tag is not None for tags in choices.values() for tag in tags)} pictures, {total / 1e6:.1f} MB")


if __name__ == "__main__":
    main()
