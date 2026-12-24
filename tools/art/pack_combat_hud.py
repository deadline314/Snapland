"""Build the readouts of a fight (ART-157).

    python tools/art/pack_combat_hud.py [folder for a look at the parts]

Writes assets/combat/hud.webp (the film, the cards, the plates) with hud.json, and
assets/combat/hud_shots.webp: ten small photographs of the hero for every place a
fight happens in, one row a place. The people and the places are the painted ones
of the game; what a photographer carries is drawn here at four times its size.
Everything is stored at twice the 720-line size it is shown at.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
COMBAT = ROOT / "assets/combat"
KEEP = 2
S = 8
FRAME = (28, 34)
PITCH = 31
FRAMES = 10
PLACES = ["road", "harbor", "candy", "nightmarket", "circus", "toy", "garden", "hotel", "sky", "cinema", "theatre"]
# A run of moves, so the strip reads like one take: cell, zoom, where the picture is centred.
MOVES = [(0, 1.0, 178, 172), (2, 1.0, 186, 176), (8, 0.96, 164, 172), (9, 1.0, 196, 176), (12, 0.98, 178, 172),
         (24, 0.95, 178, 172), (28, 0.94, 176, 138), (15, 0.98, 178, 176), (39, 1.12, 172, 160), (46, 1.0, 180, 176)]


def noise(size, grain, strength, seed=0):
    """Soft speckle around 1.0, `grain` pixels wide."""
    rng = np.random.default_rng(157 + int(seed * 10))
    small = rng.normal(0, 1, (max(2, int(size[1] / grain) + 2), max(2, int(size[0] / grain) + 2)))
    span = small.max() - small.min()
    art = Image.fromarray(((small - small.min()) / span * 255).astype(np.uint8)).resize(size, Image.BICUBIC)
    return 1 + (np.asarray(art, np.float32) / 255 - 0.5) * 2 * strength


def mask(size, box, radius):
    art = Image.new("L", size, 0)
    ImageDraw.Draw(art).rounded_rectangle(box, radius, fill=255)
    return art


def slab(shape, top, low, grain=0.05, light=0.5, dark=0.5, edge=5, seed=0):
    """A lit solid from its outline: a gradient, some grain, light above and shade below."""
    size = shape.size
    ramp = np.linspace(0, 1, size[1], dtype=np.float32)[:, None, None]
    paint = np.array(top, np.float32) * (1 - ramp) + np.array(low, np.float32) * ramp
    paint = np.repeat(paint, size[0], axis=1)
    paint *= (noise(size, 5, grain, seed) * noise(size, 40, grain * 1.4, seed + 1))[..., None]
    soft = np.asarray(shape.filter(ImageFilter.GaussianBlur(edge)), np.float32) / 255
    down = np.roll(soft, edge, axis=0) - np.roll(soft, -edge, axis=0)
    paint += np.clip(-down, 0, 1)[..., None] * 255 * light - np.clip(down, 0, 1)[..., None] * 255 * dark
    art = Image.fromarray(np.dstack([paint.clip(0, 255), np.asarray(shape, np.float32)]).astype(np.uint8), "RGBA")
    return art


def shadow(art, blur, strength, drop=(0, 6)):
    dark = Image.new("RGBA", art.size, (2, 4, 8, 0))
    dark.putalpha(ImageChops.offset(art.getchannel("A"), *drop).filter(ImageFilter.GaussianBlur(blur)).point(lambda v: int(v * strength)))
    dark.alpha_composite(art)
    return dark


def canvas(wide, tall):
    return Image.new("RGBA", (int(wide * S), int(tall * S)), (0, 0, 0, 0))


def done(art):
    """Down to the stored size without dark or light fringes."""
    size = (round(art.width * KEEP / S), round(art.height * KEEP / S))
    raw = np.asarray(art, np.float32)
    alpha = raw[..., 3:] / 255
    small = [Image.fromarray(plane).resize(size, Image.BOX) for plane in np.moveaxis(np.dstack([raw[..., :3] * alpha, alpha]), 2, 0)]
    flat = np.dstack([np.asarray(plane) for plane in small])
    flat[..., :3] /= np.maximum(flat[..., 3:], 1e-4)
    flat[..., 3] *= 255
    return Image.fromarray(flat.clip(0, 255).astype(np.uint8), "RGBA")


def lettering(extent):
    return ImageFont.truetype(str(ROOT / "assets/fonts/terminal/SnaplandText-Regular.otf"), extent)


def strip():
    """The film: ten windows, rounded holes above and below, the maker's marks."""
    wide, tall = PITCH * FRAMES + 22, 58
    art = canvas(wide, tall)
    outline = mask(art.size, (2 * S, 3 * S, (wide - 3) * S, (tall - 5) * S), 2 * S)
    holes = ImageDraw.Draw(outline)
    for index in range(FRAMES * 3 + 2):
        x = (4 + index * PITCH / 3) * S
        for y in (5.6, tall - 11.8): holes.rounded_rectangle((x, y * S, x + 5.2 * S, (y + 3.8) * S), 1.2 * S, fill=0)
    # The free end was cut by hand.
    holes.polygon([((wide - 9) * S, tall * S), ((wide - 2) * S, 0), (wide * S, 0), (wide * S, tall * S)], fill=0)
    film = slab(outline, (74, 44, 30), (38, 21, 17), 0.05, 0.5, 0.35, 4, 1)
    pen = ImageDraw.Draw(film)
    small = lettering(int(3.7 * S))
    for index in range(FRAMES):
        left = 6 + index * PITCH
        box = [left * S, 12 * S, (left + FRAME[0]) * S, (12 + FRAME[1]) * S]
        pen.rounded_rectangle([box[0] - 5, box[1] - 5, box[2] + 5, box[3] + 5], 1.8 * S, fill=(12, 7, 7, 255))
        pen.text((box[0] + 9.4 * S, (tall - 12.3) * S), str(index + 1), font=small, fill=(255, 176, 84, 235), anchor="lt")
    shine = canvas(wide, tall)
    ImageDraw.Draw(shine).polygon([(0, 0), (wide * S, 0), (wide * S, 9 * S), (0, 15 * S)], fill=(255, 226, 190, 34))
    shine.putalpha(ImageChops.multiply(shine.getchannel("A"), film.getchannel("A")))
    film.alpha_composite(shine)
    return shadow(film, 2.2 * S, 0.75, (0, int(1.6 * S)))


def cassette():
    """The can the film comes out of: rolled metal under a printed label."""
    art = canvas(40, 74)
    body = mask(art.size, (5 * S, 9 * S, 33 * S, 67 * S), 3 * S)
    can = slab(body, (214, 210, 200), (120, 116, 114), 0.03, 0.5, 0.5, 5, 3)
    across = np.linspace(0, 1, art.width, dtype=np.float32)
    roll = 0.38 + 0.9 * np.exp(-((across - 0.36) / 0.17) ** 2) + 0.24 * np.exp(-((across - 0.72) / 0.07) ** 2)
    label = Image.new("RGBA", art.size, (0, 0, 0, 0))
    pen = ImageDraw.Draw(label)
    pen.rectangle((5 * S, 15 * S, 33 * S, 61 * S), fill=(196, 44, 54, 255))
    pen.rectangle((5 * S, 15 * S, 33 * S, 24 * S), fill=(246, 226, 184, 255))
    pen.rectangle((5 * S, 26 * S, 33 * S, 28 * S), fill=(255, 190, 72, 255))
    turned = Image.new("RGBA", (34 * S, 12 * S), (0, 0, 0, 0))
    ImageDraw.Draw(turned).text((17 * S, 6 * S), "拍貼 400", font=lettering(int(7.6 * S)), fill=(255, 240, 214, 255), anchor="mm")
    turned = turned.rotate(90, expand=True)
    label.alpha_composite(turned, (13 * S, 27 * S))
    label.putalpha(ImageChops.multiply(label.getchannel("A"), body))
    can.alpha_composite(label)
    raw = np.asarray(can, np.float32).copy()
    raw[..., :3] *= roll[None, :, None]
    can = Image.fromarray(raw.clip(0, 255).astype(np.uint8), "RGBA")
    for top, tall in ((6, 5), (65, 5)):
        cap = slab(mask(art.size, (3 * S, top * S, 35 * S, (top + tall) * S), 2 * S), (120, 122, 128), (44, 46, 52), 0.03, 0.8, 0.5, 4, 5)
        raw = np.asarray(cap, np.float32).copy()
        raw[..., :3] *= (roll * 1.05)[None, :, None]
        can.alpha_composite(Image.fromarray(raw.clip(0, 255).astype(np.uint8), "RGBA"))
    knob = slab(mask(art.size, (14 * S, 2 * S, 24 * S, 7 * S), 1 * S), (92, 94, 100), (38, 40, 46), 0.03, 0.8, 0.4, 3, 6)
    knob.alpha_composite(can)
    lip = slab(mask(art.size, (31 * S, 12 * S, 37 * S, 64 * S), 1 * S), (40, 34, 34), (18, 14, 15), 0.04, 0.5, 0.4, 3, 7)
    knob.alpha_composite(lip)
    return shadow(knob, 2.4 * S, 0.8, (0, int(1.8 * S)))


def burnt(seed):
    """A window whose picture is gone: scorched rim, hole through the film."""
    wide, tall = FRAME
    art = canvas(wide, tall)
    x, y = np.meshgrid(np.linspace(-1, 1, art.width), np.linspace(-1, 1, art.height))
    turn = np.arctan2(y, x)
    ragged = 0.74 + 0.05 * np.sin(turn * 5 + seed) + 0.05 * np.sin(turn * 9 + seed * 2.1) + 0.025 * np.sin(turn * 23 + seed * 3.3)
    reach = (np.abs(x) ** 3.2 + np.abs(y) ** 3.2) ** (1 / 3.2) / ragged
    rim = np.clip((reach - 1) * 5, 0, 1)
    brown = np.array([96, 52, 26], np.float32) * rim[..., None] + np.array([14, 7, 6], np.float32) * (1 - rim[..., None])
    glow = np.exp(-((reach - 1.05) / 0.045) ** 2)
    brown += glow[..., None] * np.array([92, 40, 10], np.float32)
    brown *= noise(art.size, 6, 0.22, seed + 20)[..., None]
    alpha = np.where(reach < 1, 150 + 40 * np.clip(reach, 0, 1), 245)
    return Image.fromarray(np.dstack([brown.clip(0, 255), alpha]).astype(np.uint8), "RGBA")


def ember():
    """The burning edge between what is left of a picture and what is not."""
    art = canvas(16, FRAME[1])
    x, y = np.meshgrid(np.linspace(0, 16, art.width), np.linspace(0, FRAME[1], art.height))
    line = 7 + 1.5 * np.sin(y * 0.75) + 0.8 * np.sin(y * 1.9 + 1) + 0.45 * np.sin(y * 4.1)
    off = x - line
    heat = np.exp(-(off / 0.9) ** 2)
    halo = np.exp(-(off / 3.4) ** 2)
    paint = heat[..., None] * np.array([255, 236, 170]) + (1 - heat[..., None]) * np.array([255, 104, 30])
    return Image.fromarray(np.dstack([paint, np.clip(heat + halo * 0.62, 0, 1) * 255]).astype(np.uint8), "RGBA")


def sheet_cell(index):
    data = json.loads((COMBAT / "hero_night.json").read_text(encoding="utf-8"))
    sheet = Image.open(COMBAT / "hero_night.webp").convert("RGBA")
    wide, tall = data["cell"]
    left, top = index % data["columns"] * wide, index // data["columns"] * tall
    return sheet.crop((left, top, left + wide, top + tall))


def sticker(art, box, size, turn, glow=None):
    """A picture cut out of a print: white border, gloss, a shadow on what is behind."""
    piece = art.crop(box).convert("RGBA")
    factor = size * S / piece.width
    piece = piece.resize((round(piece.width * factor), round(piece.height * factor)), Image.NEAREST if factor > 3 else Image.LANCZOS)
    room = Image.new("RGBA", (int((size + 22) * S), int((piece.height / S + 22) * S)), (0, 0, 0, 0))
    room.alpha_composite(piece, (11 * S, 11 * S))
    solid = room.getchannel("A").point(lambda v: 255 if v > 90 else 0)
    wide = solid.filter(ImageFilter.GaussianBlur(2.1 * S)).point(lambda v: 255 if v > 14 else 0).filter(ImageFilter.GaussianBlur(3))
    border = slab(wide, (255, 252, 244), (226, 216, 206), 0.02, 0.1, 0.22, 5, 9)
    lift = Image.new("RGBA", room.size, glow or (74, 92, 116, 0))
    lift.putalpha(ImageChops.multiply(solid, Image.new("L", room.size, (glow or (0, 0, 0, 0))[3])))
    border.alpha_composite(room)
    border.alpha_composite(lift)
    ramp = Image.linear_gradient("L").resize(room.size).rotate(28, expand=False).point(lambda v: max(0, 70 - v) if v < 70 else 0)
    gloss = Image.new("RGBA", room.size, (255, 255, 255, 0))
    gloss.putalpha(ImageChops.multiply(ramp, wide).point(lambda v: int(v * 0.8)))
    border.alpha_composite(gloss)
    return shadow(border.rotate(turn, Image.BICUBIC), 1.9 * S, 0.8, (int(0.8 * S), int(1.8 * S)))


def bust(cell, brighten=1.34, glow=None):
    """Head and shoulders of the masked hero, light enough to read at this size."""
    art = sheet_cell(cell)
    raw = np.asarray(art, np.float32).copy()
    raw[..., :3] = 255 * (raw[..., :3] / 255) ** (1 / brighten)
    art = Image.fromarray(raw.clip(0, 255).astype(np.uint8), "RGBA")
    # Follow the lens: it is the one bright round thing on him.
    rgb = np.asarray(sheet_cell(cell), np.int32)
    lens = (rgb[..., 3] > 200) & (rgb[..., 2] > 150) & (rgb[..., 1] > 150) & (rgb[..., 0] < 215)
    rows, columns = np.nonzero(lens[:, 120:260])
    # The blade is the same blue but long: keep only what lies near the middle of the head.
    near = np.abs(rows - np.percentile(rows, 25)) < 14
    x, y = int(np.median(columns[near])) + 120, int(np.median(rows[near]))
    whole = Image.new("RGBA", art.size, (0, 0, 0, 0))
    box = (x - 66, y - 56, x + 36, y + 46)
    keep = Image.new("L", art.size, 0)
    ImageDraw.Draw(keep).ellipse((x - 72, y - 62, x + 40, y + 50), fill=255)
    whole.paste(art, (0, 0), ImageChops.multiply(art.getchannel("A"), keep))
    return sticker(whole, box, 66, 5, glow)


def card(full):
    """One exposure: an instant print still wet and blue, or the empty slot it left."""
    art = canvas(26, 31)
    if full:
        paper = slab(mask(art.size, (3 * S, 3 * S, 22 * S, 26 * S), 1.1 * S), (255, 252, 243), (221, 214, 203), 0.025, 0.1, 0.3, 4, 11)
        window = mask(art.size, (5 * S, 5 * S, 20 * S, 19 * S), 0.6 * S)
        x, y = np.meshgrid(np.linspace(0, 1, art.width), np.linspace(0, 1, art.height))
        sky = np.array([24, 84, 122]) + (np.array([150, 238, 255]) - np.array([24, 84, 122])) * np.exp(-(((x - 0.56) / 0.27) ** 2 + ((y - 0.36) / 0.2) ** 2))[..., None]
        picture = Image.fromarray(np.dstack([sky * noise(art.size, 5, 0.05, 12)[..., None], np.asarray(window)]).clip(0, 255).astype(np.uint8), "RGBA")
        pen = ImageDraw.Draw(picture)
        # A blade iris, half open.
        middle = np.array([12.5 * S, 12 * S])
        for blade in range(6):
            a = blade * np.pi / 3 + 0.3
            pen.line([tuple(middle + 5.4 * S * np.array([np.cos(a), np.sin(a)])), tuple(middle + 2.9 * S * np.array([np.cos(a + 1.35), np.sin(a + 1.35)]))], fill=(236, 252, 255, 230), width=int(0.8 * S))
        pen.ellipse([*(middle - 5.4 * S), *(middle + 5.4 * S)], outline=(236, 252, 255, 215), width=int(0.8 * S))
        pen.polygon([(5 * S, 5 * S), (12 * S, 5 * S), (5 * S, 14 * S)], fill=(255, 255, 255, 60))
        picture.putalpha(ImageChops.multiply(picture.getchannel("A"), window))
        paper.alpha_composite(picture)
        return shadow(paper, 1.5 * S, 0.8, (0, int(1.2 * S)))
    slot = slab(mask(art.size, (3 * S, 3 * S, 22 * S, 26 * S), 1.1 * S), (30, 36, 42), (17, 21, 26), 0.05, 0.12, 0.2, 4, 13)
    slot.putalpha(slot.getchannel("A").point(lambda v: int(v * 0.74)))
    pen = ImageDraw.Draw(slot)
    for a, b in (((3.4, 3.4), (1, 1)), ((21.6, 3.4), (-1, 1)), ((3.4, 25.6), (1, -1)), ((21.6, 25.6), (-1, -1))):
        pen.polygon([(a[0] * S, a[1] * S), ((a[0] + b[0] * 5) * S, a[1] * S), (a[0] * S, (a[1] + b[1] * 5) * S)], fill=(116, 128, 134, 255))
    return slot


def meter():
    """The tube the big move charges in, and its light."""
    art = canvas(136, 22)
    case = slab(mask(art.size, (3 * S, 3 * S, 132 * S, 17 * S), 7 * S), (112, 108, 106), (46, 44, 46), 0.03, 0.8, 0.5, 4, 15)
    inner = mask(art.size, (7 * S, 6 * S, 128 * S, 14 * S), 4 * S)
    case.paste(slab(inner, (9, 11, 14), (24, 28, 32), 0.03, 0.0, 0.3, 3, 16), (0, 0), inner)
    pen = ImageDraw.Draw(case)
    for index in range(1, 4): pen.line([((7 + index * 30.25) * S, 6.4 * S), ((7 + index * 30.25) * S, 8.6 * S)], fill=(150, 146, 140, 190), width=int(0.6 * S))
    glow = canvas(121, 8)
    x, y = np.meshgrid(np.arange(glow.width) / S, np.linspace(0, 1, glow.height))
    bright = 0.62 + 0.5 * np.exp(-((y - 0.3) / 0.2) ** 2) - 0.25 * np.clip(y - 0.6, 0, 1) + 0.1 * np.sin((x + y * 6) * 0.9)
    tone = np.repeat((bright * 235)[..., None], 3, axis=2)
    light = Image.fromarray(np.dstack([tone.clip(0, 255), np.asarray(mask(glow.size, (0, 0, glow.width - 1, glow.height - 1), 4 * S))]).astype(np.uint8), "RGBA")
    return shadow(case, 1.6 * S, 0.8, (0, int(1.2 * S))), light


def boss():
    """The long bar of a head machine: a brass-edged gauge, the red inside, the pin of a phase."""
    art = canvas(724, 30)
    case = slab(mask(art.size, (3 * S, 4 * S, 720 * S, 23 * S), 3 * S), (150, 112, 62), (62, 40, 24), 0.05, 0.8, 0.6, 4, 17)
    inner = mask(art.size, (8 * S, 7.5 * S, 715 * S, 19.5 * S), 1.6 * S)
    case.paste(slab(inner, (14, 7, 9), (32, 15, 17), 0.05, 0.0, 0.3, 4, 18), (0, 0), inner)
    pen = ImageDraw.Draw(case)
    for x in (5.6, 717.4): pen.ellipse([(x - 1.3) * S, 12.2 * S, (x + 1.3) * S, 14.8 * S], fill=(242, 210, 148, 255), outline=(48, 30, 18, 255), width=3)
    fill = canvas(707, 12)
    x, y = np.meshgrid(np.arange(fill.width) / S, np.linspace(0, 1, fill.height))
    shade = (0.66 + 0.52 * np.exp(-((y - 0.24) / 0.16) ** 2) - 0.34 * np.clip(y - 0.55, 0, 1)) * noise(fill.size, 9, 0.12, 19)
    shade *= 1 - 0.13 * ((x + y * 7) % 12 < 1.1)
    light = Image.fromarray(np.dstack([np.repeat((shade * 222)[..., None], 3, axis=2).clip(0, 255), np.asarray(mask(fill.size, (0, 0, fill.width - 1, fill.height - 1), 1.4 * S))]).astype(np.uint8), "RGBA")
    pin = canvas(10, 26)
    head = slab(mask(pin.size, (3.6 * S, 3 * S, 6.4 * S, 23 * S), 1 * S), (255, 246, 224), (172, 142, 98), 0.02, 0.6, 0.5, 3, 21)
    return shadow(case, 2 * S, 0.8, (0, int(1.4 * S))), light, shadow(head, 1 * S, 0.8, (0, 4))


def part_icon():
    art = canvas(26, 26)
    outline = Image.new("L", art.size, 0)
    pen = ImageDraw.Draw(outline)
    middle = 12.5 * S
    for tooth in range(8):
        a = tooth * np.pi / 4 + 0.2
        away, side = np.array([np.cos(a), np.sin(a)]), np.array([-np.sin(a), np.cos(a)])
        pen.polygon([tuple(middle + away * r * S + side * w * S) for r, w in ((5, 2.5), (9.7, 1.8), (9.7, -1.8), (5, -2.5))], fill=255)
    pen.ellipse([middle - 7.2 * S, middle - 7.2 * S, middle + 7.2 * S, middle + 7.2 * S], fill=255)
    pen.ellipse([middle - 2.9 * S, middle - 2.9 * S, middle + 2.9 * S, middle + 2.9 * S], fill=0)
    gear = slab(outline, (255, 200, 116), (156, 84, 34), 0.06, 0.6, 0.6, 4, 23)
    pen = ImageDraw.Draw(gear)
    pen.ellipse([middle - 5 * S, middle - 5 * S, middle + 5 * S, middle + 5 * S], outline=(120, 62, 28, 190), width=int(0.7 * S))
    return shadow(gear, 1.3 * S, 0.9, (0, int(1 * S)))


def film_icon():
    small = cassette()
    tail = canvas(60, 74)
    body = mask(tail.size, (34 * S, 14 * S, 56 * S, 62 * S), 2 * S)
    pen = ImageDraw.Draw(body)
    for index in range(3):
        for y in (17, 54): pen.rounded_rectangle([(39 + index * 6) * S, y * S, (42.4 + index * 6) * S, (y + 5) * S], 6, fill=0)
    piece = slab(body, (122, 206, 228), (38, 92, 122), 0.05, 0.4, 0.5, 5, 25)
    tail.alpha_composite(piece)
    tail.alpha_composite(small)
    room = Image.new("RGBA", (74 * S, 74 * S), (0, 0, 0, 0))
    room.alpha_composite(tail, (7 * S, 0))
    return room.resize((26 * S, 26 * S), Image.LANCZOS)


def dial():
    """The ring round the combo: a lens barrel with its ticks."""
    art = canvas(132, 132)
    middle = 66 * S
    ring = Image.new("L", art.size, 0)
    pen = ImageDraw.Draw(ring)
    pen.ellipse([middle - 60 * S, middle - 60 * S, middle + 60 * S, middle + 60 * S], fill=255)
    pen.ellipse([middle - 47 * S, middle - 47 * S, middle + 47 * S, middle + 47 * S], fill=0)
    barrel = slab(ring, (82, 84, 90), (26, 28, 34), 0.04, 0.7, 0.5, 5, 27)
    pen = ImageDraw.Draw(barrel)
    pen.ellipse([middle - 56.5 * S, middle - 56.5 * S, middle + 56.5 * S, middle + 56.5 * S], outline=(8, 10, 14, 255), width=int(6.4 * S))
    for tick in range(60):
        a = tick * np.pi / 30
        away = np.array([np.cos(a), np.sin(a)])
        near = 47.4 if tick % 5 else 46.2
        pen.line([tuple(middle + away * near * S), tuple(middle + away * 49.4 * S)], fill=(214, 206, 190, 200 if tick % 5 else 255), width=int((0.5 if tick % 5 else 1) * S))
    glass = Image.new("RGBA", art.size, (0, 0, 0, 0))
    ImageDraw.Draw(glass).ellipse([middle - 46 * S, middle - 46 * S, middle + 46 * S, middle + 46 * S], fill=(6, 9, 14, 132))
    glass.alpha_composite(barrel)
    return shadow(glass, 2 * S, 0.7, (0, int(1.4 * S)))


def plates():
    """Cards that stretch: dark board, print paper, a key."""
    board = canvas(56, 44)
    dark = slab(mask(board.size, (4 * S, 4 * S, 51 * S, 38 * S), 2.4 * S), (38, 42, 50), (22, 25, 31), 0.05, 0.42, 0.4, 4, 29)
    dark.putalpha(dark.getchannel("A").point(lambda v: int(v * 0.93)))
    pen = ImageDraw.Draw(dark)
    pen.rounded_rectangle([6.4 * S, 6.4 * S, 48.6 * S, 35.6 * S], 1.4 * S, outline=(214, 200, 172, 62), width=int(0.5 * S))
    paper = canvas(56, 44)
    sheet = slab(mask(paper.size, (4 * S, 4 * S, 51 * S, 38 * S), 1.2 * S), (252, 245, 229), (228, 214, 190), 0.03, 0.1, 0.3, 4, 31)
    key = canvas(30, 32)
    skirt = slab(mask(key.size, (3 * S, 3 * S, 26 * S, 27 * S), 3.4 * S), (178, 164, 142), (120, 104, 86), 0.03, 0.2, 0.6, 4, 33)
    cap = slab(mask(key.size, (4.4 * S, 3.8 * S, 24.6 * S, 22.6 * S), 2.8 * S), (255, 250, 238), (226, 212, 190), 0.02, 0.1, 0.25, 4, 34)
    skirt.alpha_composite(cap)
    return tuple(shadow(art, 1.6 * S, 0.8, (0, int(1.3 * S))) for art in (dark, sheet, skirt))


def corner():
    """The mount that holds a print to a page."""
    art = canvas(18, 18)
    shape = Image.new("L", art.size, 0)
    ImageDraw.Draw(shape).polygon([(2 * S, 2 * S), (15 * S, 2 * S), (2 * S, 15 * S)], fill=255)
    return shadow(slab(shape, (255, 255, 255), (176, 176, 176), 0.05, 0.2, 0.4, 3, 36), 1 * S, 0.6, (0, 4))


def stripes():
    """The sticks of a clapperboard, one repeat."""
    art = canvas(40, 12)
    pen = ImageDraw.Draw(art)
    pen.rectangle([0, 0, art.width, art.height], fill=(24, 24, 28, 255))
    pen.polygon([(6 * S, 12 * S), (16 * S, 0), (36 * S, 0), (26 * S, 12 * S)], fill=(244, 236, 216, 255))
    raw = np.asarray(art, np.float32).copy()
    raw[..., :3] *= (np.linspace(1.08, 0.74, art.height)[:, None] * noise(art.size, 6, 0.05, 37))[..., None]
    return Image.fromarray(raw.clip(0, 255).astype(np.uint8), "RGBA")


def shots():
    """Ten small prints a place. The hero is dark, so each picture gets the light
    of a flash: he is lifted and rimmed, the place behind him falls back."""
    wide, tall = FRAME[0] * KEEP, FRAME[1] * KEEP
    sheet = Image.new("RGB", (wide * FRAMES, tall * len(PLACES)))
    for row, place in enumerate(PLACES):
        back = Image.open(COMBAT / f"sets/bg_{place}.webp").convert("RGB")
        for column, (cell, zoom, x, y) in enumerate(MOVES):
            tall_seen = 330
            span = round(tall_seen * wide / tall)
            left = round((back.width - span) * (0.08 + 0.84 * ((column * 0.37 + 0.11) % 1.0)))
            view = back.crop((left, 20, left + span, 20 + tall_seen)).resize((wide * 4, tall * 4), Image.LANCZOS).filter(ImageFilter.GaussianBlur(3))
            raw = np.asarray(view, np.float32) / 255
            glow = raw @ np.array([0.3, 0.59, 0.11], np.float32)
            raw *= (0.34 / max(0.05, float(np.percentile(glow, 70)))) ** 0.62
            ys = np.linspace(-1, 1, tall * 4)[:, None, None]
            raw = raw * 0.86 + np.array([0.23, 0.13, 0.07]) * (0.55 + 0.25 * ys)
            seen = 196 / zoom
            box = (x - seen * wide / tall / 2, y - seen / 2, x + seen * wide / tall / 2, y + seen / 2)
            man = sheet_cell(cell).transform((wide * 4, tall * 4), Image.EXTENT, box, Image.BICUBIC)
            cut = np.asarray(man, np.float32) / 255
            alpha = cut[..., 3:]
            solid = man.getchannel("A")
            rim = np.clip(np.asarray(ImageChops.offset(solid, 5, 4).filter(ImageFilter.GaussianBlur(2)), np.float32) / 255, 0, 1)
            rim = (alpha[..., 0] * (1 - rim))[..., None]
            person = cut[..., :3] ** 0.62 * 1.12 + rim * np.array([1.0, 0.82, 0.55]) * 0.75
            aura = np.asarray(solid.filter(ImageFilter.GaussianBlur(12)), np.float32)[..., None] / 255
            raw += aura * np.array([0.42, 0.27, 0.14]) * 0.9
            raw = raw * (1 - alpha) + person * alpha
            xs = np.linspace(-1, 1, wide * 4)[None, :, None]
            raw *= 1.06 - 0.3 * (xs ** 4 + ys ** 4)
            raw = raw * np.array([1.08, 0.98, 0.86]) * 1.2 + np.array([0.035, 0.018, 0.01])
            small = Image.fromarray((raw.clip(0, 1) * 255).astype(np.uint8)).resize((wide, tall), Image.LANCZOS)
            sheet.paste(small.filter(ImageFilter.UnsharpMask(1, 60, 0)), (column * wide, row * tall))
    return sheet


def pack(parts):
    """Shelves, tallest first, one clear pixel round everything."""
    width, x, y, shelf, places = 1456, 1, 1, 0, {}
    for name, art in sorted(parts.items(), key=lambda row: -row[1].height):
        if x + art.width + 1 > width: x, y, shelf = 1, y + shelf + 2, 0
        places[name] = [x, y, art.width, art.height]
        x += art.width + 2
        shelf = max(shelf, art.height)
    sheet = Image.new("RGBA", (width, y + shelf + 1), (0, 0, 0, 0))
    for name, art in parts.items(): sheet.paste(art, places[name][:2])
    return sheet, places


def main() -> None:
    tube, charge = meter()
    gauge, red, pin = boss()
    board, paper, key = plates()
    parts = {
        "strip": strip(), "cassette": cassette(), "ember": ember(),
        **{f"burnt{index}": burnt(index * 1.7 + 0.4) for index in range(4)},
        "face": bust(0), "face_hurt": bust(41, 1.4), "face_flash": bust(40, 1.5, (140, 240, 255, 20)),
        "card": card(True), "slot": card(False), "tube": tube, "charge": charge, "gauge": gauge, "red": red, "pin": pin,
        "part": part_icon(), "film": film_icon(), "dial": dial(), "board": board, "paper": paper, "key": key, "corner": corner(), "stripes": stripes(),
    }
    # The burning edge and burnt windows must not blur into a neighbour, so they stay whole.
    sheet, places = pack({name: done(art) for name, art in parts.items()})
    sheet.save(COMBAT / "hud.webp", quality=95, method=6, alpha_quality=100)
    pictures = shots()
    pictures.save(COMBAT / "hud_shots.webp", quality=93, method=6)
    (COMBAT / "hud.json").write_text(json.dumps({
        "scale": KEEP, "frame": FRAME, "pitch": PITCH, "places": PLACES, "parts": places,
        "source": "tools/art/pack_combat_hud.py, from hero_night.webp and sets/bg_*.webp",
    }, ensure_ascii=False, indent=1) + "\n", encoding="utf-8", newline="\n")
    for name in ("hud.webp", "hud_shots.webp"): print(name, Image.open(COMBAT / name).size, (COMBAT / name).stat().st_size // 1024, "KB")
    if len(sys.argv) > 1:
        look = Image.new("RGBA", sheet.size, (58, 56, 82, 255))
        look.alpha_composite(sheet)
        look.convert("RGB").save(Path(sys.argv[1]) / "hud-parts.png")
        pictures.save(Path(sys.argv[1]) / "hud-shots.png")


if __name__ == "__main__":
    main()
