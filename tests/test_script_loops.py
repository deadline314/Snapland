"""Two scripts that preload each other are never let go when the game closes."""
from __future__ import annotations

import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PRELOADED = re.compile(r'^(?:const|var|extends)[^#\n]*?"res://([^"]+\.gd)"', re.M)


class ScriptLoopTests(unittest.TestCase):
    def test_no_script_preloads_its_way_back_to_itself(self) -> None:
        held = {}
        for path in (ROOT / "game").rglob("*.gd"):
            name = path.relative_to(ROOT).as_posix()
            held[name] = PRELOADED.findall(path.read_text(encoding="utf-8"))
        done: set[str] = set()
        loops: list[str] = []
        for start in sorted(held):
            if start in done:
                continue
            trail = [start]
            waiting = [iter(held[start])]
            while waiting:
                following = next(waiting[-1], None)
                if following is None:
                    waiting.pop()
                    done.add(trail.pop())
                elif following in trail:
                    loops.append(" -> ".join(trail[trail.index(following):] + [following]))
                elif following in held and following not in done:
                    trail.append(following)
                    waiting.append(iter(held[following]))
        self.assertEqual(loops, [])


if __name__ == "__main__":
    unittest.main()
