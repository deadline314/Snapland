from pathlib import Path
import hashlib
import tempfile
import unittest

from tools.build_desktop_release import TARGETS, digest, prepare_runtime_stage, select_template


class DesktopReleaseStageTests(unittest.TestCase):
    def test_template_override_is_scoped_to_the_selected_preset(self):
        source = (Path(__file__).resolve().parents[1] / "export_presets.cfg").read_text(encoding="utf-8")
        for key, target in TARGETS.items():
            with self.subTest(platform=key):
                template = Path("templates with spaces") / target.file
                result = select_template(source, target, template)
                self.assertEqual(result.count(template.as_posix()), 1)
                self.assertIn(template.as_posix(), result.split(f'name="{target.name}"')[1].split("[preset.1]")[0])
                self.assertEqual(result.replace(template.as_posix(), ""), source)
                with self.assertRaises(ValueError):
                    select_template("missing preset", target, template)
                with self.assertRaises(ValueError):
                    select_template(source, target, Path('invalid"path'))

    def test_digest_matches_for_a_multi_block_executable(self):
        with tempfile.TemporaryDirectory() as tmp:
            sample = Path(tmp) / "sample"
            data = b"Snapland" * 150000
            sample.write_bytes(data)
            self.assertEqual(digest(sample), hashlib.sha256(data).hexdigest())

    def test_both_player_presets_exclude_review_and_test_scenes(self):
        presets = (Path(__file__).resolve().parents[1] / "export_presets.cfg").read_text(encoding="utf-8")
        filters = [line.split('"')[1].split(",") for line in presets.splitlines()
                   if line.startswith("exclude_filter=")]
        self.assertGreaterEqual(len(filters), 2)
        for values in filters:
            self.assertTrue({"game/review/*", "game/tests/*", "tools/*"}.issubset(values))

    def test_authoring_dependent_tests_are_absent_before_import(self):
        with tempfile.TemporaryDirectory(prefix="snapland-release-stage-") as temporary:
            root = Path(temporary) / "source"
            stage = Path(temporary) / "player"
            runtime = {
                "project.godot": '[application]\nrun/main_scene="res://game/main.tscn"\n',
                "export_presets.cfg": "release presets\n",
                "game/main.tscn": "main scene\n",
                "game/avatar_renderer.gd": "extends RefCounted\n",
                "game/data/locales/zh_TW.json": "{}\n",
                "assets/characters/head-owners.json": "{}\n",
                "assets/fonts/OFL.txt": "font license\n",
                "assets/audio/cc0/licenses/source.txt": "CC0\n",
                "design/01-park/park.json": "{}\n",
            }
            development = {
                "game/tests/test_authoring.gd": 'extends "res://tools/authoring.gd"\n',
                "game/review/voices.gd": 'const Test = preload("res://game/tests/test_authoring.gd")\n',
                "game/review/voices.tscn": "review scene\n",
                "game/tests/fixture.tscn": "test scene\n",
                "game/tests/nested/private.json": "test fixture\n",
                "tools/authoring.gd": "extends SceneTree\n",
                "tests/test_game.py": "# development only\n",
                "pm/ticket.md": "ticket\n",
                "design/runtime/private.md": "design\n",
                "work/rejected.png": "private evidence\n",
            }
            for name, body in (runtime | development).items():
                path = root / name
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text(body)
            # Untracked runtime candidates must not leak into the build either.
            (root / "game/untracked.gd").write_text("extends Node\n")
            copied = prepare_runtime_stage(root, stage, [*runtime, *development, ""])
            self.assertEqual(set(copied), set(runtime))
            self.assertFalse((stage / "game/tests").exists())
            self.assertFalse((stage / "tools").exists())
            self.assertFalse((stage / "game/untracked.gd").exists())
            self.assertEqual(
                {path.relative_to(stage).as_posix() for path in stage.rglob("*") if path.is_file()},
                set(runtime),
            )
            for name, body in runtime.items():
                self.assertEqual((stage / name).read_text(), body)
                self.assertEqual(copied[name], hashlib.sha256((root / name).read_bytes()).hexdigest())
            self.assertEqual((root / "game/tests/test_authoring.gd").read_text(), development["game/tests/test_authoring.gd"])


if __name__ == "__main__":
    unittest.main()
