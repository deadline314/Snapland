"""Keep single-colour shapes out of the painted minigame scenes.

A prop drawn with draw_rect, draw_circle, draw_line and the like looks pasted on
in front of a painted backdrop. Things that stand in a scene are pictures or use
the textured kit (game/ui/pixel_props.gd); liquids and beams use a shader or
painted frames. See design/runtime/scene-building-standards.md, section 3.1.

A function that really is a meter, mark, particle, shadow or glow says so in the
comment above it and is then left out of the count:

    ## Flat: meter
    func _draw_pressure() -> void:

One such line inside a painted function ends in `# flat: particle` instead.

Everything else is counted per view. Known debt sits in
tests/flat_props_baseline.json; a new view starts at zero and no count may rise.

    python tools/check_flat_props.py            check
    python tools/check_flat_props.py --list ID  show the counted lines of a view
    python tools/check_flat_props.py --write    record lower counts (never higher)
"""
from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
VIEWS = ROOT / "game" / "minigames"
BASELINE = ROOT / "tests" / "flat_props_baseline.json"
REASONS = ("meter", "mark", "particle", "shadow", "glow")

FLAT = r"draw_(?:rect|colored_polygon|circle|ellipse|line|dashed_line|polyline|polyline_colors|multiline|multiline_colors|arc|polygon|primitive)"
FLAT_CALL = re.compile(rf"\b{FLAT}\s*\(")
FUNCTION = re.compile(r"^(?:static )?func (\w+)\s*\((.*)$")
EXCUSE = re.compile(r"^##\s*Flat:\s*(.*?)\s*$")
LINE_EXCUSE = re.compile(r"#\s*flat:\s*(.*?)\s*$")


def _functions(source: str):
    """Yields (name, signature, excuse, [(line number, code)]) for each function."""
    name, signature, excuse, body, waiting = "", "", "", [], ""
    for number, line in enumerate(source.splitlines(), 1):
        note = EXCUSE.match(line)
        if note:
            waiting = note.group(1)
            continue
        head = FUNCTION.match(line)
        if head:
            if name:
                yield name, signature, excuse, body
            name, signature, excuse, body, waiting = head.group(1), head.group(2), waiting, [], ""
        elif line and not line[0].isspace() and not line.startswith("#"):
            waiting = ""
        if name and not line.strip().startswith("#"):
            body.append((number, line))
    if name:
        yield name, signature, excuse, body


def audit(source: str) -> tuple[list[tuple[int, str]], list[str]]:
    """Counted flat lines and wrong excuses of one view."""
    parts = list(_functions(source))
    wrong = [f"{name}: '## Flat: {excuse}' must be one of {', '.join(REASONS)}"
             for name, _signature, excuse, _body in parts if excuse and excuse not in REASONS]
    # A helper that fills shapes with a colour it is given is a flat brush: every
    # call to it is one more flat shape, so wrapping draw_rect hides nothing.
    brushes = [name for name, signature, excuse, body in parts
               if not excuse and "Color" in signature and any(FLAT_CALL.search(line) and not LINE_EXCUSE.search(line) for _n, line in body)]
    brush_call = re.compile(rf"(?<!func )\b(?:{'|'.join(brushes)})\s*\(") if brushes else None
    found: list[tuple[int, str]] = []
    for _name, _signature, excuse, body in parts:
        if excuse:
            continue
        for number, line in body:
            note = LINE_EXCUSE.search(line)
            if note:
                if note.group(1) not in REASONS:
                    wrong.append(f"line {number}: '# flat: {note.group(1)}' must be one of {', '.join(REASONS)}")
                continue
            code = line.split("#", 1)[0] if '"' not in line else line
            hits = len(FLAT_CALL.findall(code)) + (len(brush_call.findall(code)) if brush_call else 0)
            found += [(number, line.strip())] * hits
    return found, wrong


def views() -> dict[str, Path]:
    return {path.relative_to(VIEWS).as_posix(): path for path in sorted(VIEWS.rglob("*_view.gd"))}


def check(counts: dict[str, int], known: dict[str, int]) -> list[str]:
    problems = []
    for name, count in counts.items():
        allowed = known.get(name, 0)
        if count > allowed:
            problems.append(
                f"{name}: {count} single-colour shapes, {allowed} allowed. Paint the prop or use the textured kit; "
                f"see `python tools/check_flat_props.py --list {name}`.")
        elif count < allowed:
            problems.append(f"{name}: down to {count} from {allowed}. Keep it: run `python tools/check_flat_props.py --write`.")
    problems += [f"{name}: view is gone. Run `python tools/check_flat_props.py --write`." for name in known if name not in counts]
    return problems


def run() -> tuple[dict[str, int], list[str]]:
    counts, problems = {}, []
    for name, path in views().items():
        found, wrong = audit(path.read_text(encoding="utf-8"))
        counts[name] = len(found)
        problems += [f"{name}: {item}" for item in wrong]
    return counts, problems


def main() -> int:
    if "--list" in sys.argv:
        path = views()[sys.argv[sys.argv.index("--list") + 1]]
        for number, line in audit(path.read_text(encoding="utf-8"))[0]:
            print(f"{number}: {line}")
        return 0
    counts, problems = run()
    known = json.loads(BASELINE.read_text(encoding="utf-8")) if BASELINE.is_file() else None
    if "--write" in sys.argv:
        kept = {name: count if known is None else min(count, known.get(name, 0)) for name, count in counts.items()}
        kept = {name: count for name, count in kept.items() if count}
        BASELINE.write_text(json.dumps(kept, indent=1) + "\n", encoding="utf-8", newline="\n")
        known = kept
    problems += check(counts, known or {})
    print("\n".join(problems) if problems else f"Flat props: {len(counts)} views, {sum(counts.values())} known shapes left, none new.")
    return 1 if problems else 0


if __name__ == "__main__":
    raise SystemExit(main())
