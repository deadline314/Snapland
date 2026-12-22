"""Combat sheets keep the contract the combat scenes read them by."""
import json
import unittest
from pathlib import Path

try:
    import numpy as np
    from PIL import Image
except ImportError:  # the asset tools are optional on a bare machine
    np = None

SHEETS = Path(__file__).resolve().parents[1] / "assets/combat"
PEOPLE = SHEETS.parent / "characters/portraits"
ENEMY = {"idle": 2, "move": 4, "telegraph": 2, "attack": 3, "attack2": 3, "hurt": 1, "stagger": 2, "down": 2, "launch": 1}
BOSS = {**ENEMY, "phase": 2, "special": 4, "special2": 4}
HERO = {"idle": 2, "run": 6, "light1": 3, "light2": 3, "light3": 4, "heavy": 4, "charge": 2, "launcher": 4, "air_light": 3,
        "air_slam": 3, "dodge": 2, "dash_slash": 3, "shutter": 3, "hurt": 2, "down": 2, "rise": 1, "finisher": 4, "suit_up": 4, "dismantle": 3}
CAST = {
    "hero_night": HERO,
    **{name: ENEMY for name in ("usher", "sweeper", "balloon", "choir", "porter", "swan", "clown", "nurse")},
    **{name: BOSS for name in ("ringmaster", "presser", "director", "registrar")},
}


@unittest.skipIf(np is None, "Pillow and numpy are not installed")
class CombatSheets(unittest.TestCase):
    def test_every_creature_keeps_the_contract(self) -> None:
        for name, poses in CAST.items():
            with self.subTest(name):
                info = json.loads((SHEETS / f"{name}.json").read_text(encoding="utf-8"))
                sheet = np.asarray(Image.open(SHEETS / f"{name}.webp").convert("RGBA"))
                w, h = info["cell"]
                self.assertEqual((info["id"], info["faces"], info["pixels_per_metre"]), (name, "right", 96))
                self.assertEqual(sheet.shape[1], w * info["columns"])
                self.assertEqual(sheet.shape[0] % h, 0)
                self.assertEqual(set(np.unique(sheet[..., 3])) - {0, 255}, set(), "soft alpha")
                self.assertTrue(info["source"], "no record of where the art came from")
                cells = info["columns"] * sheet.shape[0] // h
                for pose, least in poses.items():
                    frames = info["poses"].get(pose, [])
                    self.assertGreaterEqual(len(frames), least, pose)
                    for index in frames:
                        self.assertLess(index, cells, pose)
                        x, y = index % info["columns"] * w, index // info["columns"] * h
                        solid = sheet[y:y + h, x:x + w, 3] > 0
                        self.assertGreater(solid.sum(), 1500, f"{pose} {index} is nearly empty")

    def test_feet_stay_on_the_ground(self) -> None:
        for name in CAST:
            if name == "balloon":
                continue
            info = json.loads((SHEETS / f"{name}.json").read_text(encoding="utf-8"))
            sheet = np.asarray(Image.open(SHEETS / f"{name}.webp").convert("RGBA"))[..., 3] > 0
            w, h = info["cell"]
            for pose in ("idle", "telegraph", "stagger"):
                for index in info["poses"].get(pose, []):
                    x, y = index % info["columns"] * w, index // info["columns"] * h
                    lowest = np.nonzero(sheet[y:y + h, x:x + w].sum(axis=1) > 2)[0][-1]
                    with self.subTest(creature=name, pose=pose, frame=index):
                        self.assertLessEqual(abs(int(lowest) - info["feet"][1]), 6)

    def test_portraits_are_there_and_cut_out(self) -> None:
        people = json.loads((PEOPLE / "portraits.json").read_text(encoding="utf-8"))
        cast = {"ticket", "imp", "announcer", "tangyi", "lulu", "mumu"}
        self.assertLessEqual(cast, set(people["people"]))
        wanted = [(SHEETS / "portraits" / f"{name}.webp", 512) for name in CAST if name != "hero_night"]
        for person, info in people["people"].items():
            self.assertLessEqual({"neutral", "sharp", "crack"} if person in cast else {"neutral"}, set(info["moods"]))
            wanted += [(PEOPLE / picture, people["size"]) for picture in info["moods"].values()]
        for path, side in wanted:
            with self.subTest(path.name):
                alpha = np.asarray(Image.open(path).convert("RGBA"))[..., 3]
                self.assertEqual((side, side), alpha.shape)
                self.assertEqual({0, 255}, set(np.unique(alpha).tolist()))


if __name__ == "__main__":
    unittest.main()
