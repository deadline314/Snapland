"""Generated effects: bank, files and provenance agree, and the weight ladder holds."""
from __future__ import annotations

import hashlib
import json
import re
import sys
import unittest
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools/audio"))
import dsp  # noqa: E402

SFX = ROOT / "assets/audio/sfx"
BANK = (ROOT / "game/audio/sound_bank.gd").read_text(encoding="utf-8")
MANIFEST = json.loads((SFX / "manifest.json").read_text(encoding="utf-8"))
TAKES = {name: int(count) for name, count in re.findall(r'&"(\w+)": \{"takes": (\d+)', BANK)}


def loudness(name: str) -> float:
    return max(MANIFEST["files"][f"{name}_{i + 1}.wav"]["loudest_100ms_lufs"] for i in range(TAKES[name]))


class SfxBankTests(unittest.TestCase):
    def test_bank_files_and_manifest_are_the_same_set(self) -> None:
        wanted = {f"{name}_{i + 1}.wav" for name, count in TAKES.items() for i in range(count)}
        self.assertEqual(wanted, {path.name for path in SFX.glob("*.wav")})
        self.assertEqual(wanted, set(MANIFEST["files"]))
        self.assertEqual("CC0-1.0", MANIFEST["license"])
        self.assertTrue((ROOT / MANIFEST["included_license"]).is_file())
        for name, row in MANIFEST["files"].items():
            data = (SFX / name).read_bytes()
            self.assertEqual((row["bytes"], row["sha256"]), (len(data), hashlib.sha256(data).hexdigest()), name)

    def test_frequent_sounds_have_really_different_takes(self) -> None:
        for name in ("swing_light", "swing_heavy", "hit_light", "hit_heavy", "hit_metal", "ui_move"):
            self.assertGreaterEqual(TAKES[name], 3, name)
        for name, count in TAKES.items():
            takes = [dsp.read_wav(SFX / f"{name}_{i + 1}.wav") for i in range(count)]
            for a in range(count):
                for b in range(a):
                    n = min(len(takes[a]), len(takes[b]))
                    x, y = (t[:n] if t.ndim == 1 else t[:n].mean(1) for t in (takes[a], takes[b]))
                    match = abs(np.dot(x, y)) / (np.linalg.norm(x) * np.linalg.norm(y))
                    self.assertLess(match, 0.98, f"{name} takes {a + 1} and {b + 1} are the same recording")

    def test_every_sound_starts_and_ends_on_silence_with_headroom(self) -> None:
        for name, row in MANIFEST["files"].items():
            x = dsp.read_wav(SFX / name)
            self.assertLess(row["true_peak_db"], -1.0, name)
            if name.startswith("charge_loop"):
                continue
            self.assertLess(np.max(np.abs(x[:2])), 0.02, f"{name} starts on a click")
            self.assertLess(np.max(np.abs(x[-4:])), 0.004, f"{name} is cut off")

    def test_charge_loop_wraps_without_a_step(self) -> None:
        x = dsp.read_wav(SFX / "charge_loop_1.wav")
        self.assertLessEqual(abs(x[0] - x[-1]), np.max(np.abs(np.diff(x))))

    def test_weight_ladder(self) -> None:
        """Loudness follows consequence, and hits hit on their first frame."""
        ladder = ["ui_move", "swing_light", "hit_light", "hit_heavy", "hit_finisher"]
        levels = [loudness(name) for name in ladder]
        for quiet, loud in zip(levels, levels[1:]):
            self.assertGreaterEqual(loud - quiet, 2.5, ladder)
        self.assertGreater(loudness("enemy_telegraph"), loudness("swing_heavy"))
        for name in ("hit_light", "hit_heavy", "hit_finisher", "hit_metal", "slam", "guard_break"):
            for i in range(TAKES[name]):
                x = dsp.read_wav(SFX / f"{name}_{i + 1}.wav")
                self.assertGreater(np.max(np.abs(x[:dsp.frames(0.008)])), 0.3 * np.max(np.abs(x)), f"{name} arrives late")

    def test_heavier_hits_sit_lower(self) -> None:
        def centre(name: str) -> float:
            x = dsp.read_wav(SFX / f"{name}_1.wav")
            power = np.abs(np.fft.rfft(x)) ** 2
            return float((np.fft.rfftfreq(len(x), 1 / dsp.SR) * power).sum() / power.sum())
        self.assertGreater(centre("hit_metal"), centre("hit_light"))
        self.assertGreater(centre("hit_light"), centre("hit_heavy"))
        self.assertGreater(centre("hit_heavy"), centre("hit_finisher"))


if __name__ == "__main__":
    unittest.main()
