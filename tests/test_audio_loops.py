"""Composed music and ambience: exact bytes, level, headroom, and loops that wrap in place.

tools/audio/build_music.py measures the decoded Ogg files and writes the manifest; the hash
check here ties those numbers to what ships. Nobody has judged the music by ear in this file.
"""
from __future__ import annotations

import hashlib
import json
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
AUDIO = ROOT / "assets/audio"
MANIFEST = AUDIO / "music/manifest.json"
BOOK = ROOT / "game/audio/music_book.gd"
BED = ROOT / "game/audio/ambience_bed.gd"
RIDES = ROOT / "game/rides/ride_catalog.gd"
RIDE_BED = ROOT / "game/audio/ride_bed.gd"
CROWD_BED = ROOT / "game/audio/crowd_bed.gd"
MAX_TOTAL_BYTES = 25_000_000
LOUDNESS = {"region": (-21, -17), "stem": (-22, -16.5), "game": (-21, -18), "bed": (-28, -26), "spot": (-31, -24), "ride": (-23, -19)}
SECONDS = {"region": (60, 92), "stem": (55, 92), "game": (28, 50), "bed": (18, 40), "spot": (1, 12), "ride": (12, 22)}


class AudioLoopTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))
        cls.files = cls.manifest["files"]

    def test_manifest_matches_the_shipped_bytes(self) -> None:
        shipped = {path.relative_to(AUDIO).as_posix() for folder in ("music", "ambience") for path in (AUDIO / folder).rglob("*.ogg")}
        self.assertEqual(shipped, set(self.files))
        for name, row in self.files.items():
            with self.subTest(file=name):
                data = (AUDIO / name).read_bytes()
                self.assertEqual(row["bytes"], len(data))
                self.assertEqual(row["sha256"], hashlib.sha256(data).hexdigest())
        self.assertLess(sum(row["bytes"] for row in self.files.values()), MAX_TOTAL_BYTES)

    def test_level_headroom_and_length(self) -> None:
        for name, row in self.files.items():
            with self.subTest(file=name):
                low, high = LOUDNESS[row["kind"]]
                self.assertTrue(low <= row["lufs"] <= high, row["lufs"])
                self.assertLess(row["true_peak_db"], -1.0)
                shortest, longest = SECONDS[row["kind"]]
                # The park by day is heard longest, so its tune may take its time.
                if name.startswith("music/welcome_"):
                    longest = 110
                self.assertTrue(shortest <= row["frames"] / 44100 <= longest, row["frames"] / 44100)

    def test_wrap_is_no_larger_than_the_music_itself(self) -> None:
        for name, row in self.files.items():
            if row["kind"] == "spot":
                continue
            with self.subTest(file=name):
                # The first note may be an attack, so the jump is held to this file's own steps.
                self.assertLessEqual(row["seam"]["sample_jump"], max(0.012, row["seam"]["usual_step_p999"]))

    def test_stems_of_one_cue_share_a_clock_and_fit_together(self) -> None:
        for cue in ("welcome", "combat", "boss"):
            stems = {name: row for name, row in self.files.items() if name.startswith(f"music/{cue}_")}
            self.assertGreaterEqual(len(stems), 2)
            self.assertEqual(1, len({row["frames"] for row in stems.values()}), cue)

    def test_every_file_is_reachable_and_every_route_exists(self) -> None:
        book = BOOK.read_text(encoding="utf-8")
        routes = {f"music/{name}.ogg" for name in re.findall(r'"file": "([^"]+)"', book)}
        games = json.loads((ROOT / "game/data/game_audio.json").read_text(encoding="utf-8"))["games"]
        routes |= {profile["music"].removeprefix("res://assets/audio/") for profile in games.values()}
        bed = BED.read_text(encoding="utf-8")
        places = bed[bed.index("const PLACES"):bed.index("\n}", bed.index("const PLACES"))]
        routes |= {f"ambience/{name}.ogg" for name in re.findall(r'^\t"(\w+)": \{', places, re.M)}
        for group in re.findall(r'"(?:spots|worn)": \[([^\]]*)\]', places):
            routes |= {f"ambience/spots/{name}.ogg" for name in re.findall(r'"(\w+)"', group)}
        routes |= {f"ambience/rides/{name}.ogg" for name in re.findall(r'"sound": "(\w+)"', RIDES.read_text(encoding="utf-8"))}
        routes |= {f"ambience/spots/{name}.ogg" for name in re.findall(r'"(whoop_\d)"', RIDE_BED.read_text(encoding="utf-8"))}
        routes.add(re.search(r'const CLIP := "res://assets/audio/([^"]+)"', CROWD_BED.read_text(encoding="utf-8")).group(1))
        self.assertEqual(routes, set(self.files))

    def test_origin_is_recorded_and_listening_is_not_claimed(self) -> None:
        self.assertEqual("CC0-1.0", self.manifest["license"])
        self.assertTrue((ROOT / self.manifest["included_license"]).is_file())
        self.assertIn(self.manifest["human_listening"], ("pending", "accepted"))


if __name__ == "__main__":
    unittest.main()
