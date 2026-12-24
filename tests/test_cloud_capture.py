"""Contracts of the capture tool for machines without a graphics card."""
from __future__ import annotations

import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest
from unittest.mock import patch

from tools import run_cloud_capture as cloud
from tools.godot_entrypoints import validate_godot_command

STAGE = 'STAGE_READY {"frame": 5, "device": "llvmpipe", "smoothing": "4x"}\n'


class CloudCaptureTests(unittest.TestCase):
    def setUp(self) -> None:
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.folder = Path(temporary.name)

    def frames(self, number: int) -> list[Path]:
        return [self.folder / f"frame{index:08d}.png" for index in range(number)]

    def test_command_draws_with_the_full_renderer_and_opens_through_the_stage(self) -> None:
        command = cloud.engine_command("godot", "1280x720", 24, ["show=rides"], self.folder / "frame.png")
        self.assertIsNone(validate_godot_command(cloud.ROOT, command))
        self.assertEqual(command[command.index("--rendering-method") + 1], "forward_plus")
        self.assertNotIn("--headless", command)
        self.assertLess(command.index(cloud.STAGE), command.index("--"))
        self.assertIn("--write-movie", command)
        self.assertNotIn("--write-movie", cloud.engine_command("godot", "1280x720", 24, [], None))

    def test_a_refused_or_broken_run_never_counts_as_a_picture(self) -> None:
        broken = {
            "no depth": ("ERROR: STAGE_REFUSED: no depth picture\n", 1, "no depth picture"),
            "stage never opened": ("Godot Engine\n", 0, "before the stage"),
            "crash": (STAGE, 139, "139"),
            "no memory left": (STAGE, -9, "out of memory"),
            "scene error": (STAGE + "ERROR: Could not board pier_swing\n", 0, "Could not board"),
        }
        for name, (log, code, reason) in broken.items():
            with self.subTest(name), self.assertRaisesRegex(cloud.CaptureError, reason):
                cloud.read_take(log, code)
        closing = STAGE + "ERROR: 8 resources still in use at exit (run with --verbose for details).\n"
        self.assertEqual(cloud.read_take(closing, 0).stage["smoothing"], "4x")

    def test_a_film_keeps_only_the_cuts_of_the_scene(self) -> None:
        cuts = 'FILM_CUT {"first": 7, "last": 8}\nFILM_CUT {"first": 10, "last": 99}\n'
        kept = cloud.read_take(STAGE + cuts, 0, self.frames(12)[::-1]).kept()
        self.assertEqual([path.name for path in kept], [f"frame{index:08d}.png" for index in (7, 8, 10, 11)])
        # A scene without cuts is filmed from the moment it opened.
        self.assertEqual(len(cloud.read_take(STAGE, 0, self.frames(12)).kept()), 7)

    def test_sharing_out_keeps_the_order_and_every_name(self) -> None:
        runs = cloud.share_out(["show=rides", "rides=a,b,c,d,e", "seconds=5"], "rides", 3)
        self.assertEqual(runs, [["show=rides", "rides=a,b,c", "seconds=5"], ["show=rides", "rides=d,e", "seconds=5"]])
        self.assertEqual(cloud.share_out(["rides=a,b"], "", 1), [["rides=a,b"]])
        for arguments in (["show=rides"], ["rides="]):
            with self.subTest(arguments), self.assertRaises(cloud.CaptureError):
                cloud.share_out(arguments, "rides", 2)

    def test_a_machine_that_is_not_ready_says_what_to_install(self) -> None:
        with self.assertRaisesRegex(cloud.CaptureError, "mesa-vulkan-drivers"):
            cloud.software_driver([self.folder])
        (self.folder / "lvp_icd.x86_64.json").touch()
        self.assertEqual(cloud.software_driver([self.folder]).name, "lvp_icd.x86_64.json")
        with patch.dict(os.environ, {"GODOT_BIN": ""}), self.assertRaisesRegex(cloud.CaptureError, "GODOT_BIN"):
            cloud.check_machine(film=False)
        engine = self.folder / "godot"
        engine.touch()
        with patch.dict(os.environ, {"GODOT_BIN": str(engine)}), patch.object(cloud.shutil, "which", return_value=None):
            with self.assertRaisesRegex(cloud.CaptureError, "Xvfb is missing"):
                cloud.check_machine(film=True)

    @unittest.skipUnless(shutil.which("ffmpeg") and shutil.which("ffprobe"), "needs ffmpeg")
    def test_film_and_sheet_come_out_in_the_right_size(self) -> None:
        subprocess.run(["ffmpeg", "-loglevel", "error", "-f", "lavfi", "-i", "testsrc=size=160x90:rate=24", "-frames:v", "24",
                        "-start_number", "0", str(self.folder / "frame%08d.png")], check=True)
        cloud.write_film(self.frames(24), 24, self.folder / "film.mp4", self.folder)
        cloud.write_sheet(self.frames(3), 2, self.folder / "sheet.jpg", self.folder)
        self.assertEqual(self.probe("film.mp4"), (160, 90, "24"))
        self.assertEqual(self.probe("sheet.jpg")[:2], (800 * 2 + 24, 450 * 2 + 24))

    def probe(self, name: str) -> tuple[int, int, str]:
        result = subprocess.run(["ffprobe", "-loglevel", "error", "-count_frames", "-show_streams", "-of", "json", str(self.folder / name)],
                                capture_output=True, text=True, check=True)
        stream = json.loads(result.stdout)["streams"][0]
        return stream["width"], stream["height"], stream["nb_read_frames"]


if __name__ == "__main__":
    unittest.main()
