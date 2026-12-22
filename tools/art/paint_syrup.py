"""Paint the liquids, splits and light of the sweets plant frame by frame.

    python tools/art/paint_syrup.py

A still picture of syrup cannot flow, so these frames are modelled: every
stream, drop and wave is a small height field, lit from the upper left like the
backdrops, cut into seven flat tones and outlined. One texel is two design
pixels. Every loop closes: time only enters through whole turns.

    leak_0..2     dribble, stream, burst      FRAMES side by side
    puddle        six sizes below each other  4 shimmer frames side by side
    crust         tileable surface            CRUST_FRAMES below each other
    deep          tileable body under the crust
    cord          twisted sugar rope, tileable
    beam          a lamp cone with dust in it, apex at the left edge
    blot, melt    syrup and chocolate flattened, from above
    cracks, floor_line, lolly, shine
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

OUT = Path(__file__).resolve().parents[2] / "assets/minigames/candy"
FRAMES = 12
CRUST_FRAMES = 8
TONES = np.array([[0x3a, 0x0a, 0x26], [0x74, 0x14, 0x45], [0xb0, 0x22, 0x68], [0xe2, 0x3a, 0x84], [0xff, 0x66, 0xa6], [0xff, 0xa8, 0xcc], [0xff, 0xf0, 0xf6]], np.uint8)
STEPS = (-0.12, 0.20, 0.48, 0.74, 0.90)
LIGHT = np.array([-0.52, -0.66, 0.54])
TURN = math.tau


def lit(height: np.ndarray, solid: np.ndarray, outline: bool = True, relief: float = 1.0) -> np.ndarray:
    """Height field to RGBA in seven tones."""
    slope_y, slope_x = np.gradient(ndimage.gaussian_filter(height, 0.55) * relief)
    normal = np.dstack([-slope_x, -slope_y, np.full_like(height, 0.62)])
    normal /= np.linalg.norm(normal, axis=2, keepdims=True)
    glare = (normal * LIGHT).sum(axis=2)
    tone = np.digitize(glare, STEPS)
    tone[glare > 0.975] = 6
    if outline:
        rim = solid & ~ndimage.binary_erosion(solid, border_value=1)
        tone[rim] = np.minimum(tone[rim], 1)
        tone[rim & (glare < 0.3)] = 0
    out = np.zeros((*height.shape, 4), np.uint8)
    out[..., :3] = TONES[tone]
    out[..., 3] = np.where(solid, 255, 0)
    return out


class Cell:
    """One frame: shapes are melted together by taking the higher surface."""

    def __init__(self, wide: int, tall: int):
        self.y, self.x = np.mgrid[0:tall, 0:wide].astype(np.float64)
        self.height = np.zeros((tall, wide))

    def melt(self, other: np.ndarray, soft: float = 1.2) -> None:
        # Smooth maximum, so a drop that meets the stream grows a neck.
        gap = np.clip(0.5 + 0.5 * (other - self.height) / soft, 0, 1)
        both = self.height * (1 - gap) + other * gap + soft * gap * (1 - gap)
        self.height = np.where((other > 0) & (self.height > 0), both, np.maximum(self.height, other))

    def drop(self, x: float, y: float, wide: float, tall: float | None = None) -> None:
        tall = tall or wide
        # A falling drop is round below and pulled out above.
        below = np.where(self.y > y, tall * 0.8, tall * 1.35)
        inside = 1 - ((self.x - x) / wide) ** 2 - ((self.y - y) / below) ** 2
        self.melt(np.sqrt(np.clip(inside, 0, 1)) * wide)

    def stream(self, centre, half, top: float, bottom: float, strands: float = 0.0, twist=0.0) -> None:
        across = (self.x - centre) / np.maximum(half, 0.01)
        body = np.sqrt(np.clip(1 - across ** 2, 0, 1)) * np.maximum(half, 0)
        body *= 1 + strands * np.sin(across * 5.2 + twist)
        self.melt(np.where((self.y >= top) & (self.y <= bottom), body, 0))

    def jet(self, x: float, y: float, reach: float, rise: float, tall: float, wide: float, beat: float, salt: int) -> None:
        """Beads on a thrown path, tight at the crack and torn apart further out."""
        for index in range(11):
            share = (index + beat) / 11
            at_x = x + reach * share
            at_y = y - rise * 4 * share * (1 - share) + (tall - y) * share ** 2
            self.drop(at_x, at_y, wide * (1.05 - 0.62 * share) * (1 + 0.25 * math.sin(index * 2.4 + salt)), wide * (1.25 - 0.4 * share))

    def painted(self, relief: float = 1.0) -> np.ndarray:
        return lit(self.height, self.height > 0.35, relief=relief)


def dribble(turn: float) -> np.ndarray:
    """A bead swells at the crack, hangs on its string and lets go."""
    cell = Cell(26, 54)
    swell = min(1.0, turn / 0.62)
    loose = max(0.0, (turn - 0.62) / 0.38)
    hang = 6 + 15 * swell ** 1.6
    reach = hang if loose == 0 else 21 * (1 - loose) ** 2 + 4
    sway = 0.6 * math.sin(turn * TURN)
    cell.stream(12.5 + sway * cell.y / 20, np.interp(cell.y, [0, 4, reach], [3.4, 1.5, 0.9]), 0, reach)
    cell.drop(12.5, 1.5, 4.0, 2.6)
    if loose == 0:
        cell.drop(12.5 + sway * hang / 20, hang, 1.4 + 2.2 * swell, 1.6 + 2.6 * swell)
    else:
        cell.drop(12.5, 21 + 33 * loose ** 1.7, 3.3, 4.4)
    # The one before it is still on its way down as a string of beads.
    for index, late in enumerate((0.10, 0.20, 0.31)):
        fall = turn + 0.38 - late
        if 0 <= fall < 0.62:
            cell.drop(12.5 + 0.7 * math.sin(index * 2.0), 10 + 44 * (fall / 0.62) ** 1.6, 1.9 - 0.35 * index, 2.6)
    return cell.painted()


def stream(turn: float) -> np.ndarray:
    """A rope of syrup that wanders, necks and piles up on itself."""
    cell = Cell(48, 54)
    y = cell.y
    flow = turn * TURN
    fall = np.sqrt(np.clip(y, 0, None) / 54)
    middle = 23.5 + (1.6 * np.sin(fall * 7.5 - flow) + 1.0 * np.sin(fall * 15 - 2 * flow + 1.1)) * fall
    half = 6.4 - 2.4 * fall + 1.0 * np.sin(fall * 17 - 2 * flow) + 0.7 * np.sin(fall * 31 - 3 * flow + 0.6)
    cell.stream(middle, half + 3.2 * np.exp(-y / 2.4), 0, 54, 0.24, fall * 9 - flow)
    # A thinner string that leaves on the left and comes back in.
    cell.stream(17.0 + 5.5 * fall ** 2 + 0.8 * np.sin(fall * 12 - flow), 1.7 + 0.6 * np.sin(fall * 26 - 2 * flow), 1, 40)
    # Coils where it lands.
    for index in range(3):
        side = math.sin(flow + index * 2.1)
        cell.drop(23.5 + side * 6.5, 50.5 - index * 2.3, 9.5 - index * 1.9, 3.1)
    for index in range(3):
        fall_now = (turn + index / 3) % 1
        cell.drop([34.5, 12.0, 37.5][index] + 1.5 * fall_now, 4 + 50 * fall_now ** 1.8, 1.8 - 0.3 * (index % 2), 2.7)
    return cell.painted()


def burst(turn: float) -> np.ndarray:
    """The pipe gives up: a ragged curtain, two side jets and a boiling foot."""
    cell = Cell(112, 66)
    y = cell.y - 12
    flow = turn * TURN
    fall = np.sqrt(np.clip(y, 0, None) / 54)
    for index, (lean, thick, salt) in enumerate(((-9.5, 5.4, 0.0), (0.5, 7.6, 1.7), (10.0, 5.0, 3.1))):
        middle = 55.5 + lean * (0.35 + 0.9 * fall) + (1.9 * np.sin(fall * 8 - flow + salt) + 0.9 * np.sin(fall * 19 - 2 * flow + salt)) * fall
        half = thick * (1.05 - 0.42 * fall) + 1.5 * np.sin(fall * 14 - 2 * flow + salt) + 1.0 * np.sin(fall * 30 - 3 * flow + 2 * salt)
        cell.stream(middle, half, 12, 66, 0.3, fall * 12 - flow + salt)
    beat = turn * 3 % 1
    cell.jet(47, 13, -40, 9.5, 62, 3.5, beat, 1)
    cell.jet(64, 13, 41, 7.5, 62, 3.3, (beat + 0.5) % 1, 3)
    cell.jet(52, 12, -21, 5.0, 60, 2.7, (beat + 0.3) % 1, 5)
    cell.jet(60, 12, 24, 5.5, 60, 2.6, (beat + 0.8) % 1, 7)
    cell.drop(55.5, 13, 13, 3.4)
    for index in range(7):
        kick = (turn * 2 + index * 0.37) % 1
        cell.drop(55.5 + (index - 3) * 9.5, 63 - 9 * math.sin(kick * math.pi) * (1 - abs(index - 3) * 0.2), 6.2 - abs(index - 3) * 0.9, 3.4)
    return cell.painted()


def puddle(half: float, turn: float) -> np.ndarray:
    """Seen almost edge on: a thick lip, rings from the drip, strings through the grating."""
    cell = Cell(136, 26)
    flow = turn * TURN
    lip = 1.3 * np.sin(cell.x * 0.33 + half) + 0.7 * np.sin(cell.x * 0.81 + 2 * half)
    across = np.clip(1 - ((cell.x - 67.5) / (half + lip * 0.4)) ** 2, 0, 1)
    tall = 1.7 + min(3.3, half * 0.085)
    away = np.hypot((cell.x - 67.5) / 3.4, cell.y - 6)
    body = np.sqrt(np.clip(1 - ((cell.y - 6) / (tall * np.sqrt(across) + 0.01)) ** 2, 0, 1)) * tall * np.sqrt(across)
    cell.melt(body * (1 + 0.20 * np.sin(away * 1.5 - flow) * np.exp(-away * 0.09)))
    for index in range(int(half / 7)):
        at = 67.5 + half * 0.86 * math.sin(index * 2.399 + 0.7)
        long = 5 + 9 * abs(math.sin(index * 1.7 + 1)) + 1.4 * math.sin(flow + index * 2)
        cell.stream(at, np.interp(cell.y, [6, 9, 8 + long], [2.4, 1.2, 0.9]), 7, 8 + long)
        cell.drop(at, 8 + long, 1.7, 2.1)
    return cell.painted()


CRUST = (320, 34)


def crust(turn: float) -> np.ndarray:
    """The skin of the flood. Whole numbers of waves, so it tiles sideways."""
    wide, tall = CRUST
    y, x = np.mgrid[0:tall, 0:wide].astype(np.float64)
    angle = x / wide * TURN
    flow = turn * TURN
    top = 9 + 1.9 * np.sin(5 * angle - flow) + 1.2 * np.sin(11 * angle + flow + 1.0) + 0.6 * np.sin(23 * angle - 2 * flow)
    depth = y - top
    solid = depth >= 0
    # Rolls of thick skin that lean over each other, flatter further down.
    height = np.zeros_like(y)
    for row, (count, thick, salt) in enumerate(((13, 5.2, 0.0), (9, 7.0, 2.0), (7, 9.0, 4.0))):
        crest = top + row * 6.0 + 1.7 * np.sin(count * angle + (1 if row % 2 else -1) * flow + salt)
        roll = np.sqrt(np.clip(1 - ((y - crest - thick * 0.55) / thick) ** 2, 0, 1)) * thick * (1 - 0.22 * row)
        height = np.maximum(height, roll + row * 0.2)
    out = lit(height, solid, outline=False, relief=0.9)
    # Fold everything into the dark of the body as it goes down.
    level = np.argmin(np.abs(out[..., None, :3].astype(int) - TONES[None, None].astype(int)).sum(axis=3), axis=2)
    level = np.clip(level - np.digitize(depth + 1.6 * np.sin(7 * angle + 2.0), (10, 15, 19, 22)), 0, 6)
    level[(depth >= 0) & (depth < 1)] = 6
    level[(depth >= 1) & (depth < 2) & (level < 5)] = 5
    out[..., :3] = TONES[level]
    # The lower half breaks up into the body instead of ending on a line.
    grid = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]])[np.mgrid[0:tall, 0:wide][0] % 4, np.mgrid[0:tall, 0:wide][1] % 4]
    out[..., 3] = np.where(solid & (depth < 13 + grid * 0.62), 255, 0)
    # Foam: rafts of bubbles that ride the crest and pop one after the other.
    spots = np.random.default_rng(156)
    for raft in range(11):
        base = spots.uniform(0, wide)
        for _ in range(int(spots.integers(4, 11))):
            size = spots.uniform(1.2, 3.6)
            at_x = (base + spots.normal(0, 9) + 2.0 * math.sin(flow + raft)) % wide
            sink = spots.uniform(-0.6, 2.4)
            life = (turn + spots.uniform()) % 1
            size *= min(1.0, 0.45 + life * 1.1)
            if life > 0.93:
                continue
            at_y = top[0, int(at_x)] + sink
            far = np.hypot((x - at_x + wide / 2) % wide - wide / 2, y - at_y)
            ball, edge = far <= size, (far <= size) & (far > size - 1.0)
            shine = np.hypot((x - at_x + wide / 2) % wide - wide / 2 + size * 0.4, y - at_y + size * 0.4) < max(0.8, size * 0.34)
            for where, tone in ((ball, 5), (edge, 3), (ball & shine, 6)):
                out[where, :3], out[where, 3] = TONES[tone], 255
    return out


def deep() -> np.ndarray:
    """Slow swirls and a few trapped bubbles under the skin; tiles both ways."""
    wide, tall = 320, 160
    y, x = np.mgrid[0:tall, 0:wide].astype(np.float64)
    across, down = x / wide * TURN, y / tall * TURN
    bend = 1.4 * np.sin(2 * across + 2 * down) + 0.9 * np.sin(5 * across - down + 1.3)
    swirl = np.sin(3 * down + bend) + 0.6 * np.sin(4 * across + 5 * down + 1.7 * bend) + 0.3 * np.sin(11 * across - 7 * down + bend)
    inks = np.array([[0x2c, 0x08, 0x1e], [0x3f, 0x0c, 0x2a], [0x58, 0x10, 0x37], [0x79, 0x18, 0x49]], np.uint8)
    out = inks[np.digitize(swirl, (-0.55, 0.55, 1.25))]
    spots = np.random.default_rng(25)
    for _ in range(46):
        at_x, at_y, size = spots.uniform(6, wide - 6), spots.uniform(6, tall - 6), spots.uniform(1.0, 3.4)
        far = np.hypot(x - at_x, y - at_y)
        out[(far <= size) & (far > size - 1.1)] = TONES[2]
        out[np.hypot(x - at_x + size * 0.45, y - at_y + size * 0.45) < 0.9] = TONES[4]
    return np.dstack([out, np.full((tall, wide), 255, np.uint8)])


def cord() -> np.ndarray:
    """Two strands of pulled sugar twisted round each other."""
    wide, tall = 48, 7
    y, x = np.mgrid[0:tall, 0:wide].astype(np.float64)
    across = (y - 3) / 3.3
    body = np.sqrt(np.clip(1 - across ** 2, 0, 1)) * 3.3
    twist = np.abs(np.sin((x / 12 + across * 0.16) * math.pi))
    return lit(body * (0.62 + 0.5 * twist), body > 0.3)


def groove(hot: bool) -> np.ndarray:
    """A furrow scratched into chocolate; the light falls on its lower lip."""
    wide, tall = 64, 7
    spots = np.random.default_rng(7)
    rows = [(0x1a, 0x0c, 0x09), (0x0c, 0x05, 0x04), (0x0c, 0x05, 0x04), (0x1f, 0x0f, 0x0b), (0x3a, 0x1f, 0x16), (0x9a, 0x66, 0x4a), (0x6d, 0x42, 0x30)]
    if hot:
        rows = [(0x5a, 0x1c, 0x0c), (0xb8, 0x45, 0x18), (0xff, 0xb0, 0x4a), (0xff, 0xe2, 0x9a), (0xf0, 0x7a, 0x2c), (0xa8, 0x3c, 0x18), (0x6d, 0x32, 0x20)]
    out = np.zeros((tall, wide, 4), np.uint8)
    out[..., :3] = np.array(rows, np.uint8)[:, None]
    out[..., 3] = 255
    # Crumbs broke off along both lips.
    for row in (0, 6):
        out[row, spots.random(wide) < 0.35, 3] = 0
    out[5, spots.random(wide) < 0.2, :3] = rows[4]
    return out


def beam(reach: float = 330.0, half: float = 0.5) -> np.ndarray:
    """Lamp light in bands, brightest at the lamp, with dust hanging in it."""
    wide = round(reach / 2)
    tall = round(reach * math.sin(half)) + 4
    y, x = np.mgrid[0:tall, 0:wide].astype(np.float64)
    far = np.hypot(x + 1, y - tall / 2 + 0.5)
    lean = np.abs(np.arctan2(y - tall / 2 + 0.5, x + 1)) / half
    light = np.clip(1 - far / wide, 0, 1) ** 0.75 * np.clip((1.06 - lean) * 3.2, 0, 1)
    level = np.round(light * 7) / 7 * 0.62
    spots = np.random.default_rng(33)
    for _ in range(70):
        away, side = spots.uniform(8, wide - 4), spots.uniform(-0.8, 0.8) * half
        row, column = int(tall / 2 + math.sin(side) * away), int(math.cos(side) * away)
        level[row, column] = min(1.0, level[row, column] + 0.32)
    out = np.full((tall, wide, 4), 255, np.uint8)
    out[..., 3] = (level * 255).astype(np.uint8)
    return out


COCOA = np.array([[0x16, 0x0a, 0x08], [0x2c, 0x16, 0x10], [0x45, 0x26, 0x1b], [0x63, 0x3a, 0x29], [0x86, 0x52, 0x3a], [0xb5, 0x7c, 0x5a], [0xf0, 0xcf, 0xb0]], np.uint8)


def recolour(pixels: np.ndarray, tones: np.ndarray) -> np.ndarray:
    out = pixels.copy()
    for old, new in zip(TONES, tones):
        out[(pixels[..., :3] == old).all(axis=2), :3] = new
    return out


def blot(wide: int, tall: int, arms: int, salt: int) -> np.ndarray:
    """Something thick, flattened, seen from above."""
    cell = Cell(wide, tall)
    spots = np.random.default_rng(salt)
    middle = np.array([wide / 2 - 0.5, tall / 2 - 0.5])
    size = np.array([wide, tall]) * 0.31
    turn = np.arctan2((cell.y - middle[1]) / size[1], (cell.x - middle[0]) / size[0])
    far = np.hypot((cell.x - middle[0]) / size[0], (cell.y - middle[1]) / size[1])
    edge = 1 + 0.12 * np.sin(3 * turn + salt) + 0.09 * np.sin(7 * turn + 2 * salt)
    lip = np.clip((edge - far) * size.min() * 0.55, 0, 3.4)
    cell.melt(np.where(far < edge, lip + 0.5 + 0.5 * np.sin(far * 9 + 2 * np.sin(2 * turn)), 0), 0.4)
    for index in range(arms):
        way = index / arms * TURN + spots.uniform(-0.2, 0.2)
        for step in range(5):
            share = 0.86 + step * 0.13 * spots.uniform(0.6, 1.0)
            at = middle + size * share * np.array([math.cos(way), math.sin(way)])
            big = (3.0 - step * 0.5) * spots.uniform(0.8, 1.3)
            cell.melt(np.sqrt(np.clip(1 - ((cell.x - at[0]) / big) ** 2 - ((cell.y - at[1]) / (big * 0.8)) ** 2, 0, 1)) * big)
    return cell.painted()


def cracks(side: int = 300, arms: int = 11) -> np.ndarray:
    """A plate that took one blow: jagged runs out from it, tied together by short cross breaks."""
    spots = np.random.default_rng(29)
    page = Image.new("L", (side, side), 0)
    pen = ImageDraw.Draw(page)
    runs = []
    for index in range(arms):
        way = index / arms * TURN + spots.uniform(-0.2, 0.2)
        reach, along, run = spots.uniform(0.36, 0.7) * side, 0.0, [(side / 2, side / 2)]
        while along < reach:
            along += spots.uniform(9, 24)
            bend = way + spots.uniform(-0.13, 0.13)
            run.append((side / 2 + math.cos(bend) * along, side / 2 + math.sin(bend) * along))
        runs.append(run)
        for step in range(len(run) - 1):
            pen.line([run[step], run[step + 1]], fill=255, width=3 if step < 2 else 2 if step < 4 else 1)
    for index, run in enumerate(runs):
        after = runs[(index + 1) % arms]
        for step in range(1, min(len(run), len(after))):
            if spots.random() < 0.42:
                pen.line([run[step], after[step]], fill=255, width=1)
    dark = np.asarray(page) > 0
    out = np.zeros((side, side, 4), np.uint8)
    lip = (np.roll(dark, (1, 1), (0, 1)) | np.roll(dark, 1, 0)) & ~dark
    out[lip] = (0xc9, 0x9a, 0x84, 130)
    out[dark] = (0x0a, 0x06, 0x08, 255)
    return out


def floor_line() -> np.ndarray:
    """Yellow paint on concrete after years of wheels."""
    wide, tall = 160, 5
    spots = np.random.default_rng(36)
    wear = ndimage.gaussian_filter(spots.random((tall, wide)), (0.8, 2.2), mode="wrap")
    wear = (wear - wear.min()) / np.ptp(wear)
    out = np.zeros((tall, wide, 4), np.uint8)
    out[..., :3] = np.where((wear > 0.55)[..., None], (0xc9, 0x98, 0x35), (0x8c, 0x68, 0x28))
    out[0, :, :3] = np.where(wear[0, :, None] > 0.4, (0xe2, 0xb8, 0x55), (0x8c, 0x68, 0x28))
    out[..., 3] = np.where(wear > 0.3, 255, 0)
    return out


def lolly() -> np.ndarray:
    """A thick sweet with a swirl in it, on a paper stick."""
    cell = Cell(96, 140)
    middle_x, middle_y, size = 47.5, 47.5, 44.0
    cell.stream(47.5, np.full_like(cell.x, 3.1), 84, 139)
    stick = cell.painted()
    grey = stick[..., :3].astype(float).mean(axis=2, keepdims=True)
    stick[..., :3] = np.clip(grey * np.array([1.05, 0.98, 0.82]) + 34, 0, 255)
    far = np.hypot(cell.x - middle_x, cell.y - middle_y)
    turn = np.arctan2(cell.y - middle_y, cell.x - middle_x)
    disc = far < size
    dome = np.sqrt(np.clip(1 - (far / size) ** 2, 0, 1)) * 16 + 1.5 * np.sin(far * 0.55 - turn * 2)
    out = lit(dome, disc)
    stick[disc] = out[disc]
    return stick


def shine() -> np.ndarray:
    """The gleam that lies over whoever is inside the sweet."""
    y, x = np.mgrid[0:96, 0:96].astype(np.float64)
    far, turn = np.hypot(x - 47.5, y - 47.5), np.arctan2(y - 47.5, x - 47.5)
    out = np.full((96, 96, 4), 255, np.uint8)
    band = (np.abs(far - 36) < 2.6) & (np.abs(turn + 2.35) < 0.5)
    dot = (np.abs(far - 36) < 2.2) & (np.abs(turn + 1.55) < 0.09)
    out[..., 3] = np.where(band | dot, 220, 0)
    return out


def save(name: str, pixels: np.ndarray) -> None:
    Image.fromarray(pixels, "RGBA").save(OUT / f"{name}.webp", lossless=True, exact=False, method=6)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for index, paint in enumerate((dribble, stream, burst)):
        save(f"leak_{index}", np.hstack([paint(frame / FRAMES) for frame in range(FRAMES)]))
    save("puddle", np.vstack([np.hstack([puddle(half, frame / 4) for frame in range(4)]) for half in (7, 14, 23, 34, 47, 62)]))
    save("crust", np.vstack([crust(frame / CRUST_FRAMES) for frame in range(CRUST_FRAMES)]))
    save("deep", deep())
    save("cord", cord())
    save("beam", beam())
    save("groove", groove(False))
    save("groove_hot", groove(True))
    save("blot", blot(92, 62, 9, 3))
    save("melt", recolour(blot(340, 280, 13, 8), COCOA))
    save("cracks", cracks())
    save("floor_line", floor_line())
    save("floor_line_up", np.rot90(floor_line(), -1).copy())
    save("lolly", lolly())
    save("shine", shine())
    print("liquids painted")


if __name__ == "__main__":
    main()
