"""Finds words that nobody in Taiwan would say in the text a player can read.

    python tools/check_plain_words.py            # every string under game/
    python tools/check_plain_words.py some/file  # only these files

Prints "file:line word sentence" and exits with 1 when something is found.
The rules come from design/07-cold-park/story-bible.md. Only string literals
(.gd, .tscn) and string values (.json) are read: comments, JSON keys, tests and
review scenes do not count.
"""
from __future__ import annotations

import re
import sys
from pathlib import Path
from typing import Iterator

ROOT = Path(__file__).resolve().parents[1]
SKIPPED_FOLDERS = {"tests", "review"}
# Notes to the makers that sit next to the lines of a story file.
SKIPPED_KEYS = {"evidence", "provenance", "comment", "note_for_authors"}

# word -> pattern. The guards keep a word from being found inside another one
# ("獨立馬戲團" has no "立馬", "別的活動" has no "別的活").
WORDS = {
    # Written or old-fashioned, or how people talk elsewhere.
    "差事": r"差事",
    "活兒": r"(?<![快生])活兒",
    "別的活": r"別的活(?![動力路人潑])",
    "看著點": r"看著點(?![燈火名數菜餐心頭])",
    "罷了": r"罷了(?!工)",
    "眼下": r"(?<![雙兩左右])眼下(?![方面])",
    "無妨": r"無妨",
    "上著膛": r"上著膛",
    "吃飽再": r"吃飽再",
    "乾得了": r"乾得了",
    "這樁": r"這樁",
    # Mainland usage.
    "信息": r"(?<!相)信息",
    "視頻": r"視頻",
    "質量": r"(?<![品物])質量(?![測體])",
    "屏幕": r"屏幕",
    "默認": r"(?<!沉)默認",
    "立馬": r"(?<![獨成站])立馬(?!戲)",
    "整活": r"(?<![完調])整活(?![動力潑])",
    # Brochure words the story bible forbids.
    "溫柔": r"溫柔",
    "療癒": r"療癒",
    "陪伴": r"陪伴",
    "屬於自己的": r"屬於自己的",
}
PATTERNS = {word: re.compile(pattern) for word, pattern in WORDS.items()}

# Leftmost match wins, so a "#" inside a string is text and a quote inside a
# comment is not a string.
SCRIPT_TOKEN = re.compile(
    r'#[^\n]*|"""(?P<long>(?:\\.|[^\\])*?)"""|"(?P<double>(?:\\.|[^"\\])*)"|\'(?P<single>(?:\\.|[^\'\\\n])*)\'',
    re.S,
)
PLAIN_TOKEN = re.compile(r'"(?P<double>(?:\\.|[^"\\])*)"(?P<key>\s*:)?', re.S)


def strings(text: str, suffix: str) -> Iterator[tuple[int, str]]:
    """Yields (line number, string) for every string a player could be shown."""
    key = ""
    for token in (SCRIPT_TOKEN if suffix == ".gd" else PLAIN_TOKEN).finditer(text):
        found = token.groupdict()
        if suffix == ".json" and found["key"]:
            key = found["double"]
            continue
        if suffix == ".json" and key in SKIPPED_KEYS:
            continue
        value = next((found[kind] for kind in ("long", "double", "single") if found.get(kind) is not None), None)
        if value:
            yield text.count("\n", 0, token.start()) + 1, value


def problems(text: str, suffix: str) -> Iterator[tuple[int, str, str]]:
    """Yields (line number, word, sentence)."""
    for line, value in strings(text, suffix):
        for word, pattern in PATTERNS.items():
            if pattern.search(value):
                yield line, word, value


def game_files(root: Path = ROOT) -> list[Path]:
    base = root / "game"
    return sorted(
        path for path in base.rglob("*")
        if path.suffix in {".gd", ".json", ".tscn"}
        and not SKIPPED_FOLDERS.intersection(path.relative_to(base).parts[:-1])
    )


def check(paths: list[Path], root: Path = ROOT) -> list[str]:
    report = []
    for path in paths:
        name = path.relative_to(root).as_posix() if path.is_relative_to(root) else path.as_posix()
        for line, word, sentence in problems(path.read_text(encoding="utf-8"), path.suffix):
            report.append(f"{name}:{line} {word} {sentence}")
    return report


def main(arguments: list[str]) -> int:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    paths = [Path(argument).resolve() for argument in arguments] or game_files()
    found = check(paths)
    print("\n".join(found) if found else f"plain words: {len(paths)} files are fine")
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
