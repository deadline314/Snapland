import json
from pathlib import Path
import tempfile
import unittest
import wave

from tools.run_sound_review import CASES, ROOT, command_for, verify_capture


class SilentReviewTests(unittest.TestCase):
    def test_scenes_opt_in_before_loading_main(self):
        for name, review in CASES.items():
            with self.subTest(name=name):
                command = command_for("godot", name, ROOT / "fresh output")
                self.assertIn("--position", command)
                self.assertNotIn("--headless", command)
                self.assertNotIn("Dummy", command)
                self.assertIn("--silent-device-review", command[command.index("--") + 1:])
                script = (ROOT / f"game/{review.scene}.gd").read_text(encoding="utf-8")
                self.assertLess(script.index('silent_output.gd").prepare()'), script.index('call_deferred("_run")'))

    def test_absolute_fresh_folder_and_allowlist(self):
        with self.assertRaises(ValueError):
            command_for("godot", "voices", Path("relative"))
        with tempfile.TemporaryDirectory() as folder:
            with self.assertRaises(ValueError):
                command_for("godot", "../main", Path(folder) / "out")

    def test_truncated_mismatch_unmuted_and_dummy_captures_fail(self):
        with tempfile.TemporaryDirectory() as folder:
            review = CASES["voices"]
            path = Path(folder) / review.mix
            timeline = Path(folder) / review.timeline
            with wave.open(str(path), "wb") as stream:
                stream.setparams((2, 2, 16000, 0, "NONE", "not compressed"))
                stream.writeframes(b"\1\0\2\0" * 16000)
            metadata = dict(driver="WASAPI", mix_rate=16000, output_bus_muted=True)
            for override in (dict(driver="Dummy"), dict(mix_rate=48000), dict(output_bus_muted=False)):
                timeline.write_text(json.dumps({**metadata, **override}), encoding="utf-8")
                with self.assertRaises(ValueError):
                    verify_capture(review, Path(folder))
            timeline.write_text(json.dumps(metadata), encoding="utf-8")
            verify_capture(review, Path(folder))
            path.write_bytes(path.read_bytes()[:-1])
            with self.assertRaisesRegex(ValueError, "Truncated"):
                verify_capture(review, Path(folder))
