"""Cut-out puppets: one painted master picture posed as many frames.

A puppet is a master picture (plus optional clean plates: the same creature
with an arm or a shield removed) and a list of bones. A bone owns polygons of a
picture and turns about its pivot; children follow. Every frame therefore keeps
the exact costume, colours and size of the approved picture.

Two ways to pose:
  * rest poses: {"neck": {"r": -30, "x": 4, "bend": 40}} changes bones relative
    to the picture (degrees, counter-clockwise; master pixels; y up);
  * "body" puppets (upright figures) are also posed by hands and feet: hip,
    lean, head, R/L hand and F1/F2 foot targets in units of 1/100 body height,
    solved with two-bone limbs. R and F1 are nearest to the camera.

Used by build_sheet.py, which packs the frames.
"""
from __future__ import annotations

import math
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw

INK = (16, 16, 24)


def turn(degrees: float) -> np.ndarray:
    """Counter-clockwise on screen, where y grows downwards."""
    a = math.radians(degrees)
    return np.array([[math.cos(a), math.sin(a), 0], [-math.sin(a), math.cos(a), 0], [0, 0, 1.0]])


def move(x: float, y: float) -> np.ndarray:
    return np.array([[1, 0, x], [0, 1, y], [0, 0, 1.0]])


def about(pivot, matrix: np.ndarray) -> np.ndarray:
    return move(*pivot) @ matrix @ move(-pivot[0], -pivot[1])


def bone_to_bone(a, b, start, end, across: float, keep: bool) -> np.ndarray:
    """Lay the drawn bone a-b onto start-end; it may stretch along itself only."""
    a, b, start, end = (np.asarray(p, float) for p in (a, b, start, end))
    drawn, wanted = b - a, end - start
    length, target = np.hypot(*drawn), np.hypot(*wanted) or 1e-6
    along = across if keep else min(max(target / length, across * 0.75), across * 1.35)
    u, v = drawn / length, wanted / target
    into = np.array([[u[0], u[1]], [-u[1], u[0]]])
    out = np.array([[v[0], -v[1]], [v[1], v[0]]])
    matrix = np.eye(3)
    matrix[:2, :2] = out @ np.diag([along, across]) @ into
    matrix[:2, 2] = start - matrix[:2, :2] @ a
    return matrix


def two_bones(start, end, first: float, second: float, bend: float):
    """Knee (or elbow) and the reachable end. Units, y up."""
    dx, dy = end[0] - start[0], end[1] - start[1]
    distance, reach = math.hypot(dx, dy) or 1e-6, (first + second) * 0.995
    if distance > reach:
        end = (start[0] + dx * reach / distance, start[1] + dy * reach / distance)
        distance = reach
    cosine = (first ** 2 + distance ** 2 - second ** 2) / (2 * first * distance)
    angle = math.atan2(end[1] - start[1], end[0] - start[0]) + bend * math.acos(max(-1.0, min(1.0, cosine)))
    return (start[0] + first * math.cos(angle), start[1] + first * math.sin(angle)), end


class Puppet:
    def __init__(self, spec: dict, pictures: dict[str, np.ndarray]) -> None:
        """pictures: name -> RGBA uint8 with the paper already removed."""
        self.spec = spec
        self.pictures = pictures
        self.bones: dict[str, dict] = spec["bones"]
        self.layers = {name: self._layer(name) for name in self.bones}
        self.lights = spec.get("lights", {})

    # --- parts -----------------------------------------------------------
    def _layer(self, name: str) -> tuple[np.ndarray, tuple[int, int]] | None:
        bone = self.bones[name]
        if "copy" in bone:
            layer, corner = self._layer(bone["copy"])
            layer = layer.copy()
            layer[..., :3] *= bone.get("shade", 1.0)
            return layer, corner
        source = self.pictures[bone.get("picture", self.spec["master"])]
        height, width = source.shape[:2]
        canvas = Image.new("RGBA", (width, height))
        pen = ImageDraw.Draw(canvas)
        for colour, polygon in bone.get("under", []):  # what the pose uncovers
            points = [tuple(p) for p in polygon]
            pen.polygon(points, fill=(*colour, 255))
            pen.line([*points, points[0]], fill=(*INK, 255), width=6, joint="curve")
        for colour, start, end, thick in bone.get("limbs", []):
            for ink, size in ((INK, thick + 11), (tuple(colour), thick)):
                pen.line([tuple(start), tuple(end)], fill=(*ink, 255), width=int(size))
                for x, y in (start, end):
                    pen.ellipse([x - size / 2, y - size / 2, x + size / 2, y + size / 2], fill=(*ink, 255))
        if bone.get("under") or bone.get("limbs"):
            canvas = self._worn(canvas)
        if "cut" in bone:
            mask = Image.new("L", (width, height))
            brush = ImageDraw.Draw(mask)
            for polygon in bone["cut"]:
                brush.polygon([tuple(p) for p in polygon], fill=255)
            for polygon in bone.get("less", []):
                brush.polygon([tuple(p) for p in polygon], fill=0)
            solid = np.minimum(np.asarray(mask), source[..., 3])
            canvas.paste(Image.fromarray(source[..., :3]), (0, 0), Image.fromarray(solid))
        box = canvas.getbbox()
        if box is None:
            return None
        box = (max(0, box[0] - 2), max(0, box[1] - 2), min(width, box[2] + 2), min(height, box[3] + 2))
        layer = np.asarray(canvas.crop(box)).astype(np.float32)
        layer[..., :3] *= layer[..., 3:] / 255
        return layer, (box[0], box[1])

    @staticmethod
    def _worn(canvas: Image.Image) -> Image.Image:
        """Flat fills get folds and grime in the same chunky pixels as the painting."""
        width, height = canvas.size
        noise = np.random.default_rng(7).random((height // 12 + 2, width // 22 + 2)).astype(np.float32)
        field = cv2.resize(cv2.GaussianBlur(noise, (0, 0), 0.9), (width // 5 + 1, height // 5 + 1), interpolation=cv2.INTER_CUBIC)
        field = np.kron(field, np.ones((5, 5), np.float32))[:height, :width]
        data = np.asarray(canvas).copy()
        ink = data[..., :3].max(axis=2) <= max(INK)
        shade = np.select([field < 0.44, field < 0.5, field > 0.58], [0.72, 0.86, 1.14], 1.0)[..., None]
        data[..., :3] = np.where(ink[..., None], data[..., :3], np.clip(data[..., :3] * shade, 0, 255))
        return Image.fromarray(data)

    # --- skeleton --------------------------------------------------------
    def solve(self, pose: dict) -> tuple[dict, dict]:
        """Transforms from master pixels to posed master pixels: (part, its children)."""
        own: dict[str, np.ndarray] = self._figure(pose) if "body" in self.spec and "hip" in pose else {}
        passed: dict[str, np.ndarray] = {}
        root = self._local(pose.get("all", {}), self.spec.get("centre", self.spec["feet"]))
        parts = {}

        def place(name: str) -> None:
            if name in passed:
                return
            bone = self.bones[name]
            if name in own:
                base = root @ own[name]
            elif "parent" in bone:
                place(bone["parent"])
                base = passed[bone["parent"]]
            else:
                base = root
            change = self._change(pose, name)
            parts[name] = base @ self._local(change, bone.get("pivot", self.spec["feet"]))
            passed[name] = parts[name]
            if change.get("bend") and "tip" in bone:
                passed[name] = self._slices(name, parts[name], change["bend"])[-1][0]

        for name in self.bones:
            place(name)
        return parts, passed

    @staticmethod
    def _change(pose: dict, name: str) -> dict:
        """The bone's own change; "head": 12 is the nod of an upright figure instead."""
        change = pose.get(name)
        return change if isinstance(change, dict) else pose.get(name + "+", {})

    @staticmethod
    def _local(change: dict, pivot) -> np.ndarray:
        size = np.diag([change.get("sx", 1.0), change.get("sy", 1.0), 1.0])
        shear = np.array([[1, -math.tan(math.radians(change.get("shear", 0.0))), 0], [0, 1, 0], [0, 0, 1.0]])
        return move(change.get("x", 0), -change.get("y", 0)) @ about(pivot, turn(change.get("r", 0)) @ shear @ size)

    def _slices(self, name: str, base: np.ndarray, bend: float) -> list[tuple[np.ndarray, float, float]]:
        """A bent strip is many short straight pieces, each turned a little more."""
        bone = self.bones[name]
        count = int(bone.get("slices", 10))
        pivot, tip = np.array(bone["pivot"], float), np.array(bone["tip"], float)
        matrix, out = base, []
        for index in range(count):
            joint = pivot + (tip - pivot) * index / count
            matrix = matrix @ about(joint, turn(bend / count))
            out.append((matrix, index / count, (index + 1) / count))
        return out

    def _figure(self, pose: dict) -> dict:
        """Upright figures: hips, hands and feet to bone transforms."""
        body, unit = self.spec["body"], self.spec["unit"]
        feet = self.spec["feet"]

        def pixel(p):
            return feet[0] + p[0] * unit, feet[1] - p[1] * unit

        def lay(name, start, end, keep=False):
            if name in self.bones:
                bone = self.bones[name]
                out[name] = bone_to_bone(bone["pivot"], bone["tip"], pixel(start), pixel(end), bone.get("size", 1.0), keep)

        out: dict[str, np.ndarray] = {}
        hip = pose["hip"]
        lean = math.radians(90 - pose.get("lean", 0))
        up, side = (math.cos(lean), math.sin(lean)), (math.sin(lean), -math.cos(lean))
        neck = (hip[0] + up[0] * body["torso"], hip[1] + up[1] * body["torso"])
        nod = math.radians(90 - pose.get("head", pose.get("lean", 0) * 0.5))
        lay("torso", hip, neck, True)
        lay("pelvis", hip, neck, True)
        lay("head", neck, (neck[0] + math.cos(nod) * 10, neck[1] + math.sin(nod) * 10), True)
        for hand, letter, spot in (("R", "N", body["near_shoulder"]), ("L", "F", body["far_shoulder"])):
            shoulder = tuple(neck[i] + side[i] * spot[0] + up[i] * spot[1] for i in range(2))
            goal = pose[hand]
            elbow, wrist = two_bones(shoulder, (shoulder[0] + goal[0], shoulder[1] + goal[1]), *body["arm"], goal[2] if len(goal) > 2 else -1)
            lay("upper" + letter, shoulder, elbow)
            lay("fore" + letter, elbow, wrist)
            if "W" + letter in pose:  # tool angle: 0 points right, 90 up
                angle = math.radians(pose["W" + letter])
                lay("tool" + letter, wrist, (wrist[0] + math.cos(angle) * 10, wrist[1] + math.sin(angle) * 10), True)
        for foot, letter, way in (("F1", "N", -1), ("F2", "F", 1)):
            joint = tuple(hip[i] + side[i] * body["hip"] * way for i in range(2))
            goal = pose[foot]
            angle = math.radians(goal[2] if len(goal) > 2 else 0)
            tiptoe = max(0.0, -math.sin(angle)) * body.get("toe", 10)  # a pushing foot stands on its toe
            knee, ankle = two_bones(joint, (goal[0], goal[1] + body["ankle"] + tiptoe), *body["leg"], 1)
            lay("thigh" + letter, joint, knee)
            lay("shin" + letter, knee, ankle)
            lay("foot" + letter, ankle, (ankle[0] + math.cos(angle) * 10, ankle[1] + math.sin(angle) * 10), True)
        return out

    # --- drawing ---------------------------------------------------------
    def draw(self, pose: dict, size: tuple[int, int], feet: tuple[float, float], scale: float) -> np.ndarray:
        """Premultiplied RGBA float picture; scale is output pixels per master pixel."""
        parts, passed = self.solve(pose)
        view = move(*feet) @ np.diag([scale, scale, 1.0]) @ move(-self.spec["feet"][0], -self.spec["feet"][1])
        out = np.zeros((size[1], size[0], 4), np.float32)
        order = list(pose.get("order") or self.spec.get("order") or self.bones)
        for name, spot in pose.get("before", {}).items():  # "shield": "body" draws the shield behind the body
            order.remove(name)
            order.insert(order.index(spot), name)
        hidden = set(self.spec.get("hidden", [])) - set(pose.get("show", [])) | set(pose.get("hide", []))
        for name in order:
            if name in hidden or self.layers[name] is None:
                continue
            for link in self.spec.get("links", []):
                if link["before"] == name and link.get("name") not in pose.get("hide", []):
                    self._link(out, link, passed, view, scale)
            layer, corner = self.layers[name]
            bend = self._change(pose, name).get("bend", 0)
            if bend and "tip" in self.bones[name]:
                for matrix, start, end in self._slices(name, parts[name], bend):
                    piece = self._slice(name, layer, corner, start, end)
                    self._paste(out, piece, view @ matrix @ move(*corner), size)
            else:
                self._paste(out, layer, view @ parts[name] @ move(*corner), size)
            for light, info in self.lights.items():
                if info["bone"] == name:
                    self._light(out, info, pose.get("lit", {}).get(light), view @ passed[name], scale)
        return out

    @staticmethod
    def _link(out: np.ndarray, link: dict, passed: dict, view: np.ndarray, scale: float) -> None:
        """A cable or piston rod between points of two bones, sagging by "slack"."""
        ends = [(view @ passed[bone] @ [x, y, 1])[:2] for bone, x, y in (link["from"], link["to"])]
        middle = (ends[0] + ends[1]) / 2 + (0, 2 * link.get("slack", 0) * scale)
        t = np.linspace(0, 1, 9)[:, None]
        curve = np.round((1 - t) ** 2 * ends[0] + 2 * t * (1 - t) * middle + t ** 2 * ends[1]).astype(np.int32)
        board = np.ascontiguousarray(out)
        for ink, thick in ((INK, link["width"] + 9), (link["colour"], link["width"])):
            cv2.polylines(board, [curve], False, (*[float(c) for c in ink], 255.0), max(1, round(thick * scale)))
        if board is not out:
            out[:] = board

    def _slice(self, name: str, layer: np.ndarray, corner, start: float, end: float) -> np.ndarray:
        bone = self.bones[name]
        pivot, tip = np.array(bone["pivot"], float), np.array(bone["tip"], float)
        axis = tip - pivot
        ys, xs = np.mgrid[0:layer.shape[0], 0:layer.shape[1]]
        along = ((xs + corner[0] - pivot[0]) * axis[0] + (ys + corner[1] - pivot[1]) * axis[1]) / (axis @ axis)
        lap = 0.35 * (end - start)  # neighbours overlap so a sharp bend does not open
        keep = (along >= (start - lap if start > 0 else -9)) & (along < (end + lap if end < 1 else 9))
        return layer * keep[..., None]

    @staticmethod
    def _paste(out: np.ndarray, layer: np.ndarray, matrix: np.ndarray, size) -> None:
        height, width = layer.shape[:2]
        corners = matrix[:2] @ np.array([[0, width, 0, width], [0, 0, height, height], [1, 1, 1, 1]])
        x0, y0 = (max(0, int(v) - 2) for v in corners.min(axis=1))
        x1, y1 = (min(limit, int(v) + 3) for limit, v in zip(size, corners.max(axis=1)))
        if x1 <= x0 or y1 <= y0:
            return
        shrink = 1 / max(1e-6, math.sqrt(abs(np.linalg.det(matrix[:2, :2]))))
        if shrink > 1.6:
            layer = cv2.blur(layer, (int(shrink), int(shrink)))
        local = matrix[:2].copy()
        local[:, 2] -= (x0, y0)
        drawn = cv2.warpAffine(layer, local, (x1 - x0, y1 - y0), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT)
        area = out[y0:y1, x0:x1]
        area *= 1 - drawn[..., 3:] / 255
        area += drawn

    @staticmethod
    def _light(out: np.ndarray, info: dict, power: float | None, matrix: np.ndarray, scale: float) -> None:
        """Lamp state: 0 is dead glass, 1 is the warning flare; None leaves the painting."""
        if power is None:
            return
        x, y = (matrix @ [*info["at"], 1])[:2]
        radius = info["radius"] * scale
        ys, xs = np.ogrid[:out.shape[0], :out.shape[1]]
        away = np.hypot(xs - x, ys - y)
        colour = np.array(info["colour"], np.float32)
        solid = out[..., 3] > 127
        if power <= 0:
            spot = (away < radius) & solid
            out[spot, :3] = out[spot, :3] * 0.12 + 4
            return
        halo = np.clip(1 - away / (radius * (2.2 + 1.6 * power)), 0, 1)[..., None] * 0.75 * power
        out[..., :3] = np.where(solid[..., None], out[..., :3] * (1 - halo) + colour * halo, out[..., :3])
        core = away < radius * (0.75 + 0.45 * power)
        ray = (np.abs(ys - y) < radius * 0.22) & (np.abs(xs - x) < radius * (1.0 + 1.9 * power))
        out[core | ray] = [*colour, 255]
        out[away < radius * 0.45 * (0.6 + power)] = [*(colour * 0.25 + 191), 255]


def load_picture(path: Path, cut_out) -> np.ndarray:
    rgb = np.asarray(Image.open(path).convert("RGB"))
    return np.dstack([rgb, (cut_out(rgb) * 255).astype(np.uint8)])
