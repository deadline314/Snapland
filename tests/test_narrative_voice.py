"""Keeps player-facing prose inside the story bible (design/07-cold-park/story-bible.md).

Only literals the player can read are checked: JSON string values, and the
Chinese string literals of the listed scripts. Comments and ids are ignored.
"""
import json
import re
import unittest
from pathlib import Path

# The company's own slogan, quoted by people who are docked for skipping it.
SLOGAN = re.compile(r"美好的一天|『美好的』|(今天也是|——)美好的——(美好的——)?")
# Titles of minigames belong to the game catalogue, wherever they are printed.
GAME_TITLES = re.compile(r"回憶接景")
ROOT = Path(__file__).resolve().parents[1]
MAX_SENTENCE = 24

SCRIPTS = [
    "game/story/story_director.gd",
    "game/story/regional_visit.gd",
    "game/story/resident_errands.gd",
    "game/story/closing_party.gd",
    "game/story/theatre_finale.gd",
    "game/story/script_pages.gd",
    "game/story/wayfinding.gd",
    "game/world/theatre_world.gd",
    "game/story/postcard_stops.gd",
    "game/story/postcard_take.gd",
    "game/core/rift_catalog.gd",
    "game/core/region_routes.gd",
    "game/core/island_event_catalog.gd",
    "game/core/theatre_programme.gd",
    "game/core/wardrobe_catalog.gd",
    "game/core/localization.gd",
    "game/main.gd",
    *sorted(path.relative_to(ROOT).as_posix() for folder in ("game/ui", "game/photo", "game/rides") for path in (ROOT / folder).glob("*.gd")),
    *sorted(path.relative_to(ROOT).as_posix() for path in (ROOT / "game/world").rglob("*.gd")
            if path.name != "theatre_world.gd"),
]
DATA = [
    "game/data/first_park_story.json",
    "game/data/wayfinding.json",
    "game/data/district_talk.json",
    "game/data/tutorials.json",
    "game/data/ride_guests.json", "game/data/photo_wishes.json",
    "game/data/locales/zh_TW.json",
]
# Files whose strings are spoken or printed as whole sentences: length counts.
SPOKEN = set(SCRIPTS[:6]) | {
    "game/data/first_park_story.json", "game/data/district_talk.json",
    "game/data/ride_guests.json", "game/data/photo_wishes.json",
    "game/story/postcard_stops.gd", "game/core/rift_catalog.gd",
}
# Words of the old holiday park. They must not come back on any screen.
RETIRED = re.compile(r"遊園|海島幣|島幣|旅券|委託|首演|旅人|樂園|歡樂|開心|玩得愉快")
# Whose district it is, and who lives there (design/07-cold-park/script.md).
RESIDENTS = {
    "harbor": {"老鍾", "余伯", "阿蚵嫂"},
    "candy": {"糖姨", "阿豆", "小角"},
    "nightmarket": {"阿龍", "金伯", "小安"},
    "circus": {"燕子", "阿土", "老霍"},
    "toy": {"阿鎚", "順子", "兵兵"},
    "garden": {"阿苔", "蜜姊", "小竹"},
    "hotel": {"春姨", "阿福", "907"},
    "sky": {"高仔", "阿飄", "小米"},
    "cinema": {"露露", "板仔", "阿摔"},
}
# People who are talked about but cannot talk back.
ABSENT = {"阿湧", "小滿", "團長", "票票", "阿浪"}

FORBIDDEN = [
    (r"不是[^。！？\n]{1,24}而是", "不是 A，而是 B"),
    (r"不只是?[^。！？\n]{1,24}(更是|也是|還是)", "不只是…更是"),
    (r"每[^。！？，\n]{1,8}都是", "每一…都是"),
    (r"溫柔|療癒|陪伴|屬於自己|值得|照自己的步調|小確幸|慢慢來就好", "brochure word"),
    (r"回憶|冒險|旅程|美好|奇妙|夢幻", "brochure word"),
    (r"視頻|質量|信息|默認|屏幕|激活|文件夾|軟件|程序員", "PRC usage"),
    (r"——[^——\n」]{2,14}[。！]?$", "dash aphorism"),
]
LITERAL = re.compile(r'"((?:[^"\\\n]|\\.)*)"')
HAN = re.compile(r"[\u4e00-\u9fff]")


def script_lines(path: Path):
    for number, raw in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        line = raw.strip()
        if line.startswith("#"):
            continue
        for found in LITERAL.finditer(line):
            text = found.group(1).replace("\\n", "\n")
            if HAN.search(text):
                yield f"{number}", text


def data_lines(node, where=""):
    if isinstance(node, dict):
        for key, value in node.items():
            yield from data_lines(value, f"{where}.{key}")
    elif isinstance(node, list):
        for index, value in enumerate(node):
            yield from data_lines(value, f"{where}[{index}]")
    elif isinstance(node, str) and HAN.search(node):
        yield where, node


def narrative(files=None):
    for name in files or SCRIPTS + DATA:
        path = ROOT / name
        if name.endswith(".json"):
            rows = data_lines(json.loads(path.read_text(encoding="utf-8")))
        else:
            rows = script_lines(path)
        for where, text in rows:
            yield name, where, text


def sentences(text: str):
    return [part for part in re.split(r"[。！？\n]|……", text) if part.strip()]


class NarrativeVoiceTest(unittest.TestCase):
    def test_no_brochure_phrasing(self):
        problems = []
        for name, where, text in narrative():
            for pattern, label in FORBIDDEN:
                if re.search(pattern, GAME_TITLES.sub("", SLOGAN.sub("", text))):
                    problems.append(f"{name}:{where} [{label}] {text}")
        self.assertEqual([], problems, "\n" + "\n".join(problems))

    def test_one_exclamation_mark_per_passage(self):
        loud = [f"{name}:{where} {text}" for name, where, text in narrative() if text.count("！") > 1]
        self.assertEqual([], loud, "\n" + "\n".join(loud))

    def test_sentences_can_be_said_in_one_breath(self):
        long = []
        for name, where, text in narrative(sorted(SPOKEN)):
            for sentence in sentences(text):
                if len(HAN.findall(sentence)) > MAX_SENTENCE:
                    long.append(f"{name}:{where} {sentence}")
        self.assertEqual([], long, "\n" + "\n".join(long))

    def test_the_old_park_vocabulary_is_gone(self):
        found = [f"{name}:{where} {text}" for name, where, text in narrative() if RETIRED.search(text)]
        self.assertEqual([], found, "\n" + "\n".join(found))

    def test_residents_know_each_other(self):
        talk = json.loads((ROOT / "game/data/district_talk.json").read_text(encoding="utf-8"))
        everyone = set().union(*RESIDENTS.values()) | ABSENT
        spoken: dict[str, dict[str, str]] = {}
        for point, exchanges in talk["scenes"].items():
            district = point.split(":")[0]
            if district == "coast":
                continue  # The shore belongs to nobody; people walk there from every district.
            for exchange in exchanges:
                self.assertLessEqual(len(exchange), 6, point)
                for line in exchange:
                    if line["speaker"] != "主角":
                        book = spoken.setdefault(district, {})
                        book[line["speaker"]] = book.get(line["speaker"], "") + line["text"]
        for point, remarks in talk["remarks"].items():
            for remark in remarks:
                speaker, text = remark.split("：", 1)
                book = spoken.setdefault(point.split(":")[0], {})
                book[speaker] = book.get(speaker, "") + text
        for district, residents in RESIDENTS.items():
            voices = spoken.get(district, {})
            self.assertEqual(set(), set(voices) - residents, f"{district}: somebody else's district")
            self.assertEqual(residents, set(voices), district)
            self.assertGreaterEqual(len(voices), 3, district)
            for resident, text in voices.items():
                self.assertTrue(any(name in text for name in everyone - {resident}),
                                f"{district}: {resident} never mentions anybody")

    def test_lessons_are_short_steps(self):
        lessons = json.loads((ROOT / "game/data/tutorials.json").read_text(encoding="utf-8"))
        long = []
        for where, text in data_lines(lessons):
            for sentence in sentences(text):
                if len(HAN.findall(sentence)) > MAX_SENTENCE:
                    long.append(f"{where} {sentence}")
        self.assertEqual([], long, "\n" + "\n".join(long))

    def test_conversations_stay_short(self):
        story = json.loads((ROOT / "game/data/first_park_story.json").read_text(encoding="utf-8"))
        for actor, variants in story["conversations"].items():
            for variant in variants:
                self.assertLessEqual(len(variant["lines"]), 6, f"{actor}/{variant['id']}")
        self.assertLessEqual(len(story["main_lines"]), 14)
        self.assertLessEqual(len(story["intro_lines"]), 14)


if __name__ == "__main__":
    unittest.main()
