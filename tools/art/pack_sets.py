"""Pack the painted places behind the arcade games (ART-136).

    python tools/art/pack_sets.py <folder with <zone>-<place>.png and jobs.json>

Each 1280 x 720 master is halved to the 640 x 360 grain of the other minigame
backdrops and brought to a small palette, then saved under
assets/minigames/backdrops/sets/.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
TARGET = ROOT / "assets/minigames/backdrops/sets"

# The games put their own dusk over a place, so a picture has to arrive brighter
# than it should end up: its middle tone, and the colour its shadows lean to.
LIGHT = {
    "circus": (0.27, (1.0, 0.62, 0.84)), "toy": (0.30, (0.74, 0.86, 1.14)), "garden": (0.26, (0.62, 1.05, 0.88)),
    "hotel": (0.29, (0.86, 0.82, 1.14)), "sky": (0.42, (1.0, 0.94, 1.0)),
}


def lit(art: Image.Image, zone: str) -> Image.Image:
    middle, shade = LIGHT[zone]
    rgb = np.asarray(art).astype(np.float32) / 255
    glow = (rgb @ np.array([0.3, 0.59, 0.11], np.float32))[..., None].clip(0.004, 1)
    curve = min(1.0, float(np.log(middle) / np.log(np.median(glow))))
    bright = glow ** curve
    # Same colours at the new brightness. What was nearly black has no colour to
    # trust, so the darkest parts take only the hue the zone's shadows lean to.
    known = (glow / 0.12).clip(0, 1) ** 0.7
    tones = (rgb / glow - 1).clip(-0.8, 0.9)
    paint = bright + tones * bright * (0.12 + 0.83 * known)
    lean = np.array(shade, np.float32)
    lean = lean / float(lean @ np.array([0.3, 0.59, 0.11], np.float32))
    paint *= 1 + (lean - 1) * ((1 - bright) ** 1.5) * 0.75
    return Image.fromarray((paint.clip(0, 1) * 255).astype(np.uint8))


def main() -> None:
    folder = Path(sys.argv[1])
    jobs = json.loads((folder / "jobs.json").read_text(encoding="utf-8"))
    TARGET.mkdir(parents=True, exist_ok=True)
    for job in jobs:
        art = Image.open(folder / f"{job['name']}.png").convert("RGB").resize((640, 360), Image.BOX)
        # Its moon would peep out beside the score, like a stray dot.
        if job["name"] == "toy-shelves":
            art = art.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        art = lit(art, job["name"].split("-")[0])
        art = art.quantize(160, Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
        art.save(TARGET / f"{job['name']}.webp", quality=93, method=6)
        print(job["name"], (TARGET / f"{job['name']}.webp").stat().st_size // 1024, "KB")
    # Stray figures were painted out of some of them in a second pass.
    second = folder / "clean/jobs.json"
    edits = json.loads(second.read_text(encoding="utf-8")) if second.is_file() else []
    (TARGET / "provenance.json").write_text(json.dumps({
        "model": "Qwen Image 2.1 (local, tools/art/qwen.py)", "date": "2026-12-24", "packed_by": "tools/art/pack_sets.py",
        "pictures": {job["name"]: {key: job[key] for key in ("prompt", "seed", "steps", "w", "h")} for job in jobs},
        "edits": {job["name"]: {key: job[key] for key in ("prompt", "seed", "steps")} for job in edits},
    }, indent=1) + "\n", encoding="utf-8", newline="\n")


if __name__ == "__main__":
    main()
