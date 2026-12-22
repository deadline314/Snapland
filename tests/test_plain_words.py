"""The player-facing text keeps to words people really say (tools/check_plain_words.py)."""
import contextlib
import io
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import check_plain_words as plain  # noqa: E402


class PlainWordsTest(unittest.TestCase):
    def words(self, text: str, suffix: str = ".gd") -> list[str]:
        return [word for _, word, _ in plain.problems(text, suffix)]

    def test_the_game_uses_none_of_them(self):
        files = plain.game_files()
        self.assertGreater(len(files), 100)
        found = plain.check(files)
        self.assertEqual([], found, "\n" + "\n".join(found))

    def test_a_bad_line_is_reported_with_its_place(self):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "bad.gd"
            path.write_text('var a := "早安。"\nvar b := "有個差事，吃飽再上來。"\n', encoding="utf-8")
            shown = io.StringIO()
            with contextlib.redirect_stdout(shown):
                code = plain.main([str(path)])
        self.assertEqual(1, code)
        lines = shown.getvalue().splitlines()
        self.assertEqual(2, len(lines), lines)
        self.assertTrue(lines[0].endswith("bad.gd:2 差事 有個差事，吃飽再上來。"), lines[0])
        self.assertIn(" 吃飽再 ", lines[1])

    def test_every_word_can_be_caught(self):
        for word in plain.WORDS:
            with self.subTest(word=word):
                self.assertIn(word, self.words(f'say("他說{word}。")'))
                self.assertIn(word, self.words(f'{{"text": "他說{word}。"}}', ".json"))

    def test_comments_and_keys_are_not_text(self):
        self.assertEqual([], self.words('# 差事\nvar a := "好 # 的"  # "差事"\n'))
        self.assertEqual(["差事"], self.words('var a := "# 差事"\n'))
        self.assertEqual([], self.words('{"差事": "工作", "evidence": "差事"}', ".json"))

    def test_words_inside_other_words_are_left_alone(self):
        for sentence in ("獨立馬戲團", "別的活動", "完整活動", "看著點燈的人", "左眼下方", "物質量", "他沉默認錯", "品質量測", "生活", "活著"):
            with self.subTest(sentence=sentence):
                self.assertEqual([], self.words(f'"{sentence}"'))

    def test_tests_and_review_scenes_are_skipped(self):
        names = {path.relative_to(ROOT / "game").parts[0] for path in plain.game_files()}
        self.assertTrue({"core", "ui", "story", "data"} <= names)
        self.assertFalse({"tests", "review"} & names)


if __name__ == "__main__":
    unittest.main()
