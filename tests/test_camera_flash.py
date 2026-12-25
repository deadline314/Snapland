"""A flash that turns the picture white has to go through game/ui/camera_flash.gd.

Otherwise the setting for a gentle flash misses it, and nobody notices until
somebody who cannot stand flashes plays that very game.
"""
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SHARED = "game/ui/camera_flash.gd"
SHOW = ("/tests/", "/review/")

# A rectangle over the whole picture, or most of it.
WHOLE = re.compile(
    r"Rect2\((?:Vector2\.ZERO|0(?:\.0)?, *0(?:\.0)?), *(?:DESIGN|size|Vector2\(1280|1280|SCREEN|PAGE|[a-z_.]*viewport)"
    r"|Rect2\(0, *[A-Z_]+, *(?:1280|DESIGN\.x)|Rect2\(-half, *half"
    r"|draw_rect\((?:MAIN|GLASS|frame|window|page|area|photo)\b"
)
LIGHT = re.compile(
    r"Color\((?:Color\.)?(?:WHITE|CREAM|PAPER|IVORY)\b *, *([^)]*)"
    r"|Color\((?:1(?:\.0)?|0?\.9\d*), *(?:1(?:\.0)?|0?\.[89]\d*), *(?:1(?:\.0)?|0?\.[789]\d*), *(.*)"
    r"|Color\(\"#[ef][0-9a-f][ef][0-9a-f][c-f][0-9a-f]\" *, *([^)]*)"
)
# Shaders that cover the screen take their white from wash().
SHADER = re.compile(r'set_shader_parameter\("(?:white|flash|flash_edge)", *(.*)')
# A light cover that is faded out by a tween.
COVER = re.compile(r"(\w+)\.color *= *Color\((?:1(?:\.0)?|0?\.9\d*), *(?:1(?:\.0)?|0?\.9\d*), *(?:1(?:\.0)?|0?\.9\d*)\)")


def flashes(text):
    """Line numbers that turn the picture white on their own."""
    found = []
    for number, line in enumerate(text.splitlines(), 1):
        code = line.split("#", 1)[0] if '"#' not in line else line
        if "draw_rect(" in code and WHOLE.search(code):
            light = LIGHT.search(code)
            strength = next((part for part in light.groups() if part), "") if light else ""
            # A fixed strength is a coat of paint, not a flash.
            if light and re.search(r"[a-z_]{2,}", strength) and ", false" not in strength:
                found.append(number)
        shader = SHADER.search(code)
        if shader and not re.match(r"(?:CameraFlash\.|0\.0\)|Color\()", shader.group(1)):
            found.append(number)
        cover = COVER.search(code)
        if cover and re.search(rf'tween_property\({cover.group(1)}, "(?:color|modulate):a"', text):
            found.append(number)
    return found


class CameraFlashTest(unittest.TestCase):
    def test_every_flash_listens_to_the_setting(self):
        stray = []
        for path in sorted((ROOT / "game").rglob("*.gd")):
            name = path.relative_to(ROOT).as_posix()
            if name == SHARED or any(part in "/" + name for part in SHOW):
                continue
            stray += [f"{name}:{number}" for number in flashes(path.read_text(encoding="utf-8"))]
        self.assertEqual([], stray, "use CameraFlash.draw (game/ui/camera_flash.gd) so that the gentle flash works here too")

    def test_the_search_finds_the_old_flashes(self):
        for line in (
            "draw_rect(Rect2(Vector2.ZERO, DESIGN), Color(1, 1, 1, 0.55 * (1.0 - age / 0.25)))",
            "draw_rect(Rect2(0, 0, 1280, 720), Color(1, 1, 1, 0.8 * (1.0 - flash_age / 0.25)))",
            "if white > 0.0: draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.98, 0.94, white))",
            "draw_rect(Rect2(0, SEA_TOP, 1280, 720 - SEA_TOP), Color(1, 1, 1, 0.6 * (1.0 - age)))",
            "canvas.draw_rect(MAIN, Color(1, 1, 1, _flash * _flash))",
            'skin.set_shader_parameter("white", 1.0 - age)',
            'flash.color = Color(1.0, 0.98, 0.94)\nfade.tween_property(flash, "color:a", 0.0, 0.3)',
        ):
            self.assertTrue(flashes(line), line)

    def test_the_search_leaves_paint_alone(self):
        for line in (
            "draw_rect(Rect2(Vector2.ZERO, DESIGN), Color(0, 0, 0, 1.0 - age))",
            "draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.1))",
            "CameraFlash.draw(self, Rect2(Vector2.ZERO, DESIGN), 0.55 * (1.0 - age / 0.25), reduced_motion)",
        ):
            self.assertEqual([], flashes(line), line)


if __name__ == "__main__":
    unittest.main()
