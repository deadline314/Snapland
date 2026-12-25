"""The long vest on a sticker: collar and front panels in yellow, sleeves in blue.

The hem of the vest is a layer of its own for every pose (rainvest-v1). A sticker
ends at the waist, so there the vest was hardly seen. Here the pieces of the jacket
that belong to a vest are recoloured for the eight poses of the sticker machine, and
the three old portraits without any vest (wave, photograph, interact seen from an
angle) borrow the hem of the fourth. Nothing is painted; the drawing stays as it is.

    SNAPLAND_VEST_DIR=<folder> <godot> --headless --path . --script res://game/review/photo_vest_sources.gd
    python tools/art/author_photo_vest.py <folder>
"""
from __future__ import annotations

import hashlib
import io
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
VEST = ROOT / "assets/characters/rainvest-v1"
# A point inside every piece of the jacket that is part of the vest.
PIECES = {
    "cheer": [(115, 161), (156, 160), (76, 224), (187, 224)],
    "wave": [(135, 157), (193, 157), (172, 177), (100, 227), (191, 240)],
    "camera": [(189, 195), (106, 213), (129, 213), (156, 220), (114, 260), (174, 262)],
    "duck": [(177, 231), (122, 237), (169, 244), (158, 242), (170, 284)],
    "shy": [(190, 192), (125, 203), (187, 202), (99, 265), (173, 275)],
    "plain": [(109, 192), (164, 192), (118, 257), (172, 258)],
    "caught": [(186, 176), (166, 184), (123, 187), (158, 254), (107, 252)],
    "sit": [(162, 182), (121, 181), (117, 243), (161, 242), (80, 265), (197, 265)],
}
# Portrait -> how far the hem of the celebration is moved, and what stays in front of it.
HEMS = {"wave": (12, 0), "photograph": (2, 0), "interact": (-3, 4)}
RAMP = [(0.0, (74, 40, 12)), (0.28, (150, 88, 14)), (0.45, (214, 138, 18)), (0.6, (250, 174, 24)), (0.8, (255, 200, 58)), (1.0, (255, 224, 122))]


def _load(path: Path) -> np.ndarray:
    return np.array(Image.open(path).convert("RGBA")).astype(int)


def _yellow(light: np.ndarray) -> np.ndarray:
    steps = [step for step, _ in RAMP]
    return np.stack([np.interp(light, steps, [tone[part] for _, tone in RAMP]) for part in range(3)], axis=-1)


def panels(image: np.ndarray, points: list[tuple[int, int]]) -> np.ndarray:
    red, green, blue, alpha = (image[..., part] for part in range(4))
    cloth = (alpha > 150) & (blue > red + 35) & (green > red + 25) & (green > 75)
    names, _ = ndimage.label(cloth)
    chosen = np.zeros(cloth.shape, bool)
    for x, y in points:
        near = names[max(0, y - 5):y + 6, max(0, x - 5):x + 6]
        found = near[near > 0]
        if found.size == 0: raise SystemExit(f"no cloth at {x},{y}")
        chosen |= names == np.bincount(found).argmax()
    # The soft rim of a piece goes with it; the dark outline stays.
    rim = ndimage.binary_dilation(chosen, iterations=2) & ~cloth & (alpha > 150) & (blue > red + 18) & (green > red + 8)
    chosen |= rim
    light = (0.25 * red + 0.45 * green + 0.3 * blue) / 200.0
    layer = np.zeros(image.shape, np.uint8)
    layer[chosen, :3] = _yellow(np.clip(light, 0, 1))[chosen]
    layer[chosen, 3] = 255
    return layer


def hem(portrait: np.ndarray, move: tuple[int, int]) -> np.ndarray:
    source = np.array(Image.open(io.BytesIO((VEST / "celebrate-front-00.pngdata").read_bytes())).convert("RGBA"))
    layer = np.roll(source, (move[1], move[0]), axis=(0, 1))
    red, green, blue, alpha = (portrait[..., part] for part in range(4))
    # Camera, hands and boots are in front of the cloth.
    hands = (alpha > 150) & (red > 130) & (red > green + 42) & (np.arange(360)[:, None] < 256)
    layer[ndimage.binary_dilation(ndimage.binary_opening(hands, iterations=1), iterations=2)] = 0
    return layer


def _save(name: str, layer: np.ndarray) -> dict:
    data = io.BytesIO()
    Image.fromarray(layer.astype(np.uint8)).save(data, "PNG", optimize=True)
    path = VEST / f"{name}.pngdata"
    path.write_bytes(data.getvalue())
    return {"path": f"res://assets/characters/rainvest-v1/{path.name}", "png_sha256": hashlib.sha256(data.getvalue()).hexdigest()}


def main() -> None:
    folder = Path(sys.argv[1])
    table = VEST / "manifest.json"
    text = table.read_bytes().decode("utf-8")
    manifest = json.loads(text)
    manifest["portraits"] = {action: _save(f"portrait-{action}", hem(_load(folder / f"portrait-{action}.png"), move)) for action, move in HEMS.items()}
    manifest["photos"] = {pose: _save(f"photo-{pose}", panels(_load(folder / f"{pose}.png"), points)) for pose, points in PIECES.items()}
    (table).write_text(json.dumps(manifest, ensure_ascii=False, indent="\t" if "\n\t" in text else 1 if "\n \"" in text else 2 if "\n  \"" in text else None) + "\n", encoding="utf-8", newline="\n")
    print("wrote", len(manifest["portraits"]), "portraits and", len(manifest["photos"]), "photo poses")


if __name__ == "__main__":
    main()
