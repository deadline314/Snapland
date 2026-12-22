"""Build one combat sprite sheet (webp + json) from a creature file.

    python tools/art/build_sheet.py tools/art/creatures/usher.json [--check D:/Cache/snapland/creatures/check]

A creature file holds the puppet (see puppet.py), its frames and the poses that
use them. Same files, same bytes. A frame is one of:

    {"hip": [0, 47], "lean": 14, ...}     a pose of the puppet
    {"from": "idle0", "sink": 2}          the same drawing, sunk, leaned (lean), turned (turn),
                                          stretched (wide, tall) or shifted (dx, dy) about the feet
    {"paint": "picture", "box": [x0, y0, x1, y1], "origin": [x, y], "scale": 0.5}
                                          a painted frame cut out of another picture

Pictures live in tools/art/creatures/masters/; the prompt and seed of each are
in the creature file and are copied into the sheet json.
"""
from __future__ import annotations

import argparse
import json
import math
from pathlib import Path
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

from puppet import Puppet, about, move, turn

ROOT = Path(__file__).resolve().parents[2]
MASTERS = Path(__file__).resolve().parent / "creatures/masters"
PIXELS_PER_METRE = 96
WORK = 4  # frames are posed at this multiple of the sheet size, then averaged down


def background(rgb: np.ndarray) -> np.ndarray:
    """Median of the border: the plain paper colour the picture was drawn on."""
    edge = np.concatenate([rgb[:6].reshape(-1, 3), rgb[-6:].reshape(-1, 3), rgb[:, :6].reshape(-1, 3), rgb[:, -6:].reshape(-1, 3)])
    return np.median(edge, axis=0)


def cut_out(rgb: np.ndarray, tolerance: float = 26.0, shadow: np.ndarray | None = None, tinted: float = 9.0) -> np.ndarray:
    """Solid mask of everything that is not paper, ground shadow or halo."""
    data = rgb.astype(np.float32)
    paper = background(data)
    away = np.sqrt(((data - paper) ** 2).sum(axis=2))
    near = away < tolerance
    labels, _ = ndimage.label(near)
    border = np.unique(np.concatenate([labels[0], labels[-1], labels[:, 0], labels[:, -1]]))
    open_paper = np.isin(labels, border[border > 0])
    # Gaps between arms and body: only truly paper-coloured areas count, so
    # bone-white masks and steel highlights stay solid.
    tight = away < tolerance * 0.45
    holes, count = ndimage.label(tight & ~open_paper)
    if count:
        size = ndimage.sum_labels(np.ones_like(holes), holes, np.arange(count + 1))
        open_paper |= size[holes] * (holes > 0) > rgb.shape[0] * rgb.shape[1] * 0.00004
    if shadow is not None and shadow.any():
        # A painted ground shadow is smooth and as grey as the paper, only darker,
        # and lies in the band around the soles. Its soft rim goes with it.
        light = data.mean(axis=2)
        tint = np.abs((data - light[..., None]) - (paper - paper.mean())).max(axis=2)
        rough = ndimage.maximum_filter(light, 5) - ndimage.minimum_filter(light, 5)
        flat = ndimage.binary_opening((tint < tinted) & (light > 70) & (rough < 14) & shadow, iterations=2)
        pieces, count = ndimage.label(flat & ~open_paper)
        reach = ndimage.binary_dilation(open_paper, iterations=6)
        touching = np.unique(pieces[reach & (pieces > 0)])
        gone = np.isin(pieces, touching) & (pieces > 0)
        open_paper |= ndimage.binary_dilation(gone, iterations=5) & (tint < tinted + 5) & (light > 60)
    solid = ~open_paper
    solid = ndimage.binary_opening(solid, iterations=1)
    # Pale crumbs of paper left outside the ink line.
    solid &= ~(ndimage.binary_dilation(open_paper, iterations=5) & (data.min(axis=2) > 125) & (away < 100))
    solid = ndimage.binary_opening(solid, iterations=1)
    # Two source pixels of blended edge carry the paper colour: drop them.
    return ndimage.binary_erosion(solid, iterations=1)


def repaint(rgb: np.ndarray, hues: list, saturation: float, light: float = 1.0, box: list | None = None) -> np.ndarray:
    """Fades one range of hues (degrees), such as yellow paint to bone white."""
    data = rgb.astype(np.float32)
    high, low = data.max(axis=2), data.min(axis=2)
    span = np.maximum(high - low, 1)
    r, g, b = data[..., 0], data[..., 1], data[..., 2]
    hue = 60 * np.where(high == r, ((g - b) / span) % 6, np.where(high == g, (b - r) / span + 2, (r - g) / span + 4))
    soft = 5.0
    part = np.clip((hue - hues[0]) / soft + 1, 0, 1) * np.clip((hues[1] - hue) / soft + 1, 0, 1) * (high - low > 24)
    if box:
        part[:box[1]], part[box[3]:], part[:, :box[0]], part[:, box[2]:] = 0, 0, 0, 0
    faded = (high[..., None] - (high[..., None] - data) * saturation) * light
    return np.clip(data + (faded - data) * part[..., None], 0, 255).astype(np.uint8)


def inside(polygons: list, shape: tuple[int, int]) -> np.ndarray:
    board = Image.new("L", (shape[1], shape[0]))
    for polygon in polygons:
        ImageDraw.Draw(board).polygon([tuple(p) for p in polygon], fill=255)
    return np.asarray(board) > 0


def lab(rgb: np.ndarray) -> np.ndarray:
    linear = np.where(rgb <= 0.04045, rgb / 12.92, ((rgb + 0.055) / 1.055) ** 2.4)
    xyz = linear @ np.array([[0.4124, 0.2126, 0.0193], [0.3576, 0.7152, 0.1192], [0.1805, 0.0722, 0.9505]]) / np.array([0.9505, 1.0, 1.089])
    f = np.where(xyz > 0.008856, np.cbrt(xyz), 7.787 * xyz + 16 / 116)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], axis=-1).astype(np.float32)


def learn_palette(pixels: np.ndarray, count: int) -> np.ndarray:
    """k-means in Lab with a fixed start, so the same master gives the same palette."""
    pixels = pixels[np.lexsort(pixels.T)].astype(np.float32) / 255
    points = lab(pixels)
    # Start from far-apart colours: small accents (one red eye) keep an entry.
    centres = [points[len(points) // 2]]
    gap = ((points - centres[0]) ** 2).sum(axis=1)
    for _ in range(count - 1):
        centres.append(points[int(gap.argmax())])
        gap = np.minimum(gap, ((points - centres[-1]) ** 2).sum(axis=1))
    centres = np.array(centres)
    for _ in range(12):
        owner = nearest(points, centres)
        for i in range(count):
            mine = points[owner == i]
            if len(mine):
                centres[i] = mine.mean(axis=0)
    owner = nearest(points, centres)
    rows = [pixels[owner == i].mean(axis=0) for i in range(count) if (owner == i).any()]
    return np.array(rows)


def nearest(points: np.ndarray, centres: np.ndarray) -> np.ndarray:
    out = np.empty(len(points), np.int32)
    for start in range(0, len(points), 20000):
        part = points[start:start + 20000]
        out[start:start + 20000] = ((part[:, None] - centres[None]) ** 2).sum(axis=2).argmin(axis=1)
    return out


class Sheet:
    def __init__(self, creature: dict) -> None:
        self.m = creature
        self.cell = tuple(creature["cell"])
        self.feet = tuple(creature["foot"])
        self.scale = float(creature["scale"])  # sheet pixels per master pixel
        self.pictures = {name: self._picture(name, info) for name, info in creature["pictures"].items()}
        self.puppet = Puppet(creature, self.pictures)
        self.order = list(dict.fromkeys(name for names in creature["poses"].values() for name in names))
        self.raw = {name: self._average(self.posed(name)) for name in self.order}
        self.palette = learn_palette(np.concatenate([c[s][::3] for c, s in self.raw.values()]), int(creature.get("colours", 60)))
        self.cropped: list[str] = []
        self.done = {name: self._finish(name) for name in self.order}

    @staticmethod
    def _picture(name: str, info: dict) -> np.ndarray:
        rgb = np.asarray(Image.open(MASTERS / f"{name}.webp").convert("RGB"))
        if info.get("mirror"):
            rgb = rgb[:, ::-1]
        band = np.zeros(rgb.shape[:2], bool)
        for top, bottom in info.get("shadow", []):
            band[top:bottom] = True
        paint = np.array(rgb)
        for change in info.get("repaint", []):
            paint = repaint(paint, **change)
        solid = cut_out(rgb, info.get("tolerance", 26.0), band, info.get("shadow_tint", 9.0))
        if "keep" in info:  # paper-white paint inside a creature
            solid |= inside(info["keep"], solid.shape)
        if "holes" in info:  # pale tears the paper shows through
            pale = ndimage.binary_dilation(rgb.min(axis=2) > 165, iterations=2)
            solid &= ~(inside(info["holes"], solid.shape) & pale)
        for x0, y0, x1, y1 in info.get("erase", []):
            solid[y0:y1, x0:x1] = False
        return np.dstack([paint, (solid * 255).astype(np.uint8)])

    def posed(self, name: str) -> np.ndarray:
        """The frame at WORK times the sheet size, premultiplied RGBA."""
        frame = self.m["frames"][name]
        size = (self.cell[0] * WORK, self.cell[1] * WORK)
        feet = (self.feet[0] * WORK, self.feet[1] * WORK)
        if "from" in frame:
            layer, placed = self.posed(frame["from"]), np.eye(3)
        elif "paint" in frame:
            x0, y0, x1, y1 = frame["box"]
            layer = self.pictures[frame["paint"]][y0:y1, x0:x1].astype(np.float32)
            layer[..., :3] *= layer[..., 3:] / 255
            scale = frame["scale"] * WORK
            placed = move(*feet) @ np.diag([scale, scale, 1]) @ move(x0 - frame["origin"][0], y0 - frame["origin"][1])
        else:
            if frame.get("ground"):  # rests on the ground whatever the pose does
                raised = self.cell[1] * WORK // 3
                rows = np.nonzero((self.puppet.draw(frame, size, (feet[0], feet[1] - raised), self.scale * WORK)[..., 3] > 128).sum(axis=1) > 2 * WORK)[0]
                feet = (feet[0], feet[1] + (feet[1] - raised - rows[-1]))
            return self.puppet.draw(frame, size, feet, self.scale * WORK)
        lean = np.array([[1, -math.tan(math.radians(frame.get("lean", 0))), 0], [0, 1, 0], [0, 0, 1.0]])
        change = turn(frame.get("turn", 0)) @ lean @ np.diag([frame.get("wide", 1.0), frame.get("tall", 1.0), 1.0])
        centre = (feet[0], feet[1] - frame.get("pivot", 0) * WORK)
        matrix = move(frame.get("dx", 0) * WORK, frame.get("dy", 0) * WORK) @ about(centre, change) @ placed
        out = np.zeros((size[1], size[0], 4), np.float32)
        Puppet._paste(out, layer, matrix, size)
        return out

    def _average(self, big: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
        """Colour 0-255 and the solid mask at sheet size."""
        w, h = self.cell
        small = big.reshape(h, WORK, w, WORK, 4).mean(axis=(1, 3))
        alpha = small[..., 3] / 255
        solid = alpha > 0.46
        colour = small[..., :3] / np.maximum(alpha, 1e-3)[..., None]
        around = ndimage.uniform_filter(np.where(solid[..., None], colour, 0), (3, 3, 1)) / np.maximum(ndimage.uniform_filter(solid.astype(np.float32), 3), 1e-3)[..., None]
        colour = np.clip(colour + (colour - around) * float(self.m.get("crisp", 0.55)), 0, 255)
        labels, count = ndimage.label(solid, np.ones((3, 3)))
        if count > 1:
            solid &= np.bincount(labels.ravel())[labels] >= int(self.m.get("smallest_piece", 12))
        return colour, solid

    def _finish(self, name: str) -> np.ndarray:
        """Palette colours, alpha 0 or 255."""
        colour, solid = self.raw[name]
        out = np.zeros((*solid.shape, 4), np.uint8)
        out[solid, :3] = np.round(self.palette[nearest(lab(colour[solid] / 255), lab(self.palette))] * 255)
        out[solid, 3] = 255
        rows = self.m["frames"][name].get("sink", 0)
        if rows:  # breathing: rows vanish at the knees and waist, the head only travels
            used = np.nonzero(solid.any(axis=1))[0]
            for i in range(rows):
                cut = int(used.max() - (used.max() - used.min()) * (0.22 + 0.2 * i / max(rows - 1, 1)))
                out[1:cut + 1] = out[:cut].copy()
                out[0] = 0
        if out[0, :, 3].any() or out[:, 0, 3].any() or out[:, -1, 3].any() or out[-1, :, 3].any():
            self.cropped.append(name)
        return out

    def frame(self, name: str) -> np.ndarray:
        return self.done[name]

    def build(self) -> tuple[Image.Image, dict]:
        columns, (w, h) = int(self.m["columns"]), self.cell
        sheet = Image.new("RGBA", (columns * w, -(-len(self.order) // columns) * h))
        for index, name in enumerate(self.order):
            sheet.paste(Image.fromarray(self.done[name]), (index % columns * w, index // columns * h))
        poses = {pose: [self.order.index(name) for name in names] for pose, names in self.m["poses"].items()}
        source = {n: {k: p[k] for k in ("prompt", "seed", "edit_of") if k in p} for n, p in self.m["pictures"].items()}
        meta = {"id": self.m["id"], "cell": [w, h], "columns": columns, "feet": list(self.feet),
                "pixels_per_metre": PIXELS_PER_METRE, "faces": "right", "poses": poses,
                "height_m": self.m["height_m"], "source": {"model": "Qwen Image 2.1 (local)", "pictures": source}}
        return sheet, meta


def check(sheet: Sheet, folder: Path) -> None:
    """Every pose in a row on the arena's dark floor, and one looping gif."""
    folder.mkdir(parents=True, exist_ok=True)
    w, h = sheet.cell
    poses = sheet.m["poses"]
    longest = max(len(v) for v in poses.values())
    width = max(8, longest)
    lines, room = [[]], width
    for item in poses.items():
        if len(item[1]) > room:
            lines.append([])
            room = width
        lines[-1].append(item)
        room -= len(item[1])
    page = Image.new("RGB", (width * w, len(lines) * h), (46, 54, 60))
    for y, line in enumerate(lines):
        x = 0
        for _, names in line:
            for name in names:
                cell = Image.fromarray(sheet.frame(name))
                page.paste(cell, (x, y * h), cell)
                x += w
            page.paste((120, 60, 60), (x - 1, y * h, x, (y + 1) * h))
        page.paste((74, 84, 92), (0, y * h + sheet.feet[1], page.width, y * h + sheet.feet[1] + 1))
        for i in range(width):
            page.paste((74, 84, 92), (i * w + sheet.feet[0], y * h + sheet.feet[1], i * w + sheet.feet[0] + 1, y * h + sheet.feet[1] + 6))
    page.save(folder / f"{sheet.m['id']}.png")
    frames, times = [], []
    for pose, names in poses.items():
        for _ in range(3 if pose in ("run", "move", "idle") else 1):
            for name in names:
                back = Image.new("RGB", (w, h), (46, 54, 60))
                cell = Image.fromarray(sheet.frame(name))
                back.paste(cell, (0, 0), cell)
                frames.append(back)
                times.append(260 if pose == "idle" else 110)
    frames[0].save(folder / f"{sheet.m['id']}.gif", save_all=True, append_images=frames[1:], duration=times, loop=0)


def compact(data: dict) -> str:
    """One line per key, one line per pose: readable and small in a diff."""
    lines = []
    for key, value in data.items():
        if key in ("poses", "pictures", "frames", "bones") and isinstance(value, dict):
            body = ",\n".join(f"  {json.dumps(k, ensure_ascii=False)}: {json.dumps(v, ensure_ascii=False)}" for k, v in value.items())
            lines.append(f" {json.dumps(key)}: {{\n{body}\n }}")
        else:
            lines.append(f" {json.dumps(key)}: {json.dumps(value, ensure_ascii=False)}")
    return "{\n" + ",\n".join(lines) + "\n}\n"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("manifests", nargs="+", type=Path)
    parser.add_argument("--out", type=Path, default=ROOT / "assets/combat")
    parser.add_argument("--check", type=Path)
    args = parser.parse_args()
    for path in args.manifests:
        sheet = Sheet(json.loads(path.read_text(encoding="utf-8")))
        picture, meta = sheet.build()
        args.out.mkdir(parents=True, exist_ok=True)
        picture.save(args.out / f"{meta['id']}.webp", lossless=True, quality=100, method=6, exact=False)
        (args.out / f"{meta['id']}.json").write_text(compact(meta), encoding="utf-8")
        if sheet.cropped:
            print(f"warning: cut off by the cell: {' '.join(sheet.cropped)}", file=sys.stderr)
        print(f"{meta['id']}: {picture.size[0]}x{picture.size[1]}, {sum(map(len, meta['poses'].values()))} frames")
        if args.check:
            check(sheet, args.check)
    return 0


if __name__ == "__main__":
    sys.exit(main())
