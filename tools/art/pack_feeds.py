"""Pack game captures of the plaza into the tape strip the cinema broadcasts.

    python tools/art/pack_feeds.py <noon.png> <night.png> <set.png>

The park's livestream is footage of the plaza, so its source is the plaza as the
game draws it: noon, the same angle at night with everyone removed, and the set
the shots are really made on. Captures come from game/review/look_tour.tscn.
Output: assets/world/broadcast-feeds.png, three frames stacked.
"""
from __future__ import annotations

from pathlib import Path
import sys

import cv2
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
SIZE = (480, 212)
# People and floating names in the night capture, as shares of the frame.
GONE = [(0.485, 0.45, 0.535, 0.60), (0.275, 0.60, 0.345, 0.79), (0.615, 0.32, 0.69, 0.475), (0.375, 0.26, 0.445, 0.36)]


def frame(path: str) -> np.ndarray:
    picture = cv2.imread(path)
    height = round(picture.shape[1] * SIZE[1] / SIZE[0])
    top = (picture.shape[0] - height) // 2
    return picture[top:top + height]


def night(path: str) -> np.ndarray:
    picture = cv2.imread(path)
    tall, wide = picture.shape[:2]
    mask = np.zeros((tall, wide), np.uint8)
    for left, top, right, bottom in GONE:
        mask[round(top * tall):round(bottom * tall), round(left * wide):round(right * wide)] = 255
    picture = cv2.inpaint(picture, mask, 7, cv2.INPAINT_TELEA)
    height = round(wide * SIZE[1] / SIZE[0])
    top = (tall - height) // 2
    picture = picture[top:top + height].astype(np.float32) / 255
    # An infrared camera on emergency power: one colour, lamps dead.
    grey = np.clip(picture @ np.array([0.2, 0.6, 0.2], np.float32), 0, 0.42)[..., None]
    return np.clip(grey * np.array([1.05, 1.5, 0.95], np.float32) * 255, 0, 255).astype(np.uint8)


def main() -> int:
    day, dark, stage = sys.argv[1:4]
    strip = [cv2.resize(picture, SIZE, interpolation=cv2.INTER_AREA) for picture in (frame(day), night(dark), frame(stage))]
    out = ROOT / "assets/world/broadcast-feeds.png"
    cv2.imwrite(str(out), np.vstack(strip), [cv2.IMWRITE_PNG_COMPRESSION, 9])
    print(out, out.stat().st_size // 1024, "KB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
