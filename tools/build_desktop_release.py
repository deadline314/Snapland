"""Build a pinned desktop release from tracked runtime files in a private stage.

The template may live in a workspace; no shared Godot template installation is
modified. Output must be new, so existing builds and player profiles stay intact.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import time
from typing import NamedTuple

from tools.godot_entrypoints import run_validated_godot

ROOT = Path(__file__).resolve().parents[1]
LINUX_TEMPLATE_SHA256 = "d9f79ab89b5ae369aeed11c6052d402e8218cd503bf85b4a235f9c30c46a7c63"


class DesktopTarget(NamedTuple):
    name: str
    file: str
    header: bytes
    template_sha256: str


TARGETS = {
    "linux": DesktopTarget("Linux Desktop", "Snapland.x86_64", b"\x7fELF", LINUX_TEMPLATE_SHA256),
    "windows": DesktopTarget("Windows Desktop", "Snapland.exe", b"MZ",
                             "d34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562"),
}


def digest(path: Path) -> str:
    total = hashlib.sha256()
    with path.open("rb") as handle:
        for block in iter(lambda: handle.read(1024 * 1024), b""):
            total.update(block)
    return total.hexdigest()


def select_template(text: str, target: DesktopTarget, template: Path) -> str:
    path = template.as_posix()
    if '"' in path or '\n' in path or '\r' in path:
        raise ValueError("Template path cannot contain quotes or newlines")
    active = ""
    lines = text.splitlines()
    for index, line in enumerate(lines):
        if line == f'name="{target.name}"':
            active = lines[index - 1].replace("]", ".options]")
            break
    if not active or active not in lines:
        raise ValueError(f"Missing preset for {target.name}")
    for index in range(lines.index(active) + 1, len(lines)):
        if lines[index].startswith("["):
            break
        if lines[index].startswith("custom_template/release="):
            lines[index] = f'custom_template/release="{path}"'
            return "\n".join(lines) + "\n"
    raise ValueError(f"Missing release template key in {target.name}")


def prepare_runtime_stage(root: Path, stage: Path, tracked: list[str]) -> dict[str, str]:
    """Copy player resources without importing development-only test scripts.

    Export exclusions run after editor import. Tests may depend on authoring
    tools. Review scenes can depend on those tests. Omit both directories
    before the editor scans scripts, as well as in the export presets.
    """
    copied = {}
    for name in tracked:
        if not name:
            continue
        path = Path(name)
        if path.parts[:2] in (("game", "tests"), ("game", "review")):
            continue
        if path.parts[0] not in {"assets", "game"} and name not in {"project.godot", "export_presets.cfg", "design/01-park/park.json"}:
            continue
        source = root / path
        if source.is_file():
            destination = stage / path
            destination.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(source, destination)
            copied[name] = digest(source)
    return copied


def build(engine: Path, template: Path, output: Path, platform: str = "linux") -> dict:
    target = TARGETS[platform]
    if output.exists() and any(output.iterdir()):
        raise ValueError(f"Output must be an empty private directory: {output}")
    if not engine.is_file() or not template.is_file():
        raise ValueError("Provide the pinned Godot editor and desktop release template files")
    if digest(template) != target.template_sha256:
        raise ValueError(f"Godot 4.7.2 {target.name} x86_64 release template SHA256 mismatch")
    output.mkdir(parents=True, exist_ok=True)
    stage = output / "project"
    stage.mkdir()
    env = dict(os.environ, SNAPLAND_SAVE_PATH=str(output / "build-profile" / "progress.json"))
    version = run_validated_godot(ROOT, [str(engine), "--version"], env, 15)
    if version.returncode or not version.stdout.startswith("4.7.2.stable."):
        raise ValueError("Build requires Godot 4.7.2 stable, matching the export template")
    tracked = subprocess.check_output(["git", "ls-files", "-z"], cwd=ROOT, encoding="utf-8").split("\0")
    copied = prepare_runtime_stage(ROOT, stage, tracked)
    presets = stage / "export_presets.cfg"
    text = select_template(presets.read_text(encoding="utf-8"), target, template)
    presets.write_text(text, encoding="utf-8", newline="\n")
    release = output / "release"
    release.mkdir()
    binary = release / target.file
    results = []
    for label, args in [
        ("import", ["--editor", "--import", "--quit"]),
        ("export", ["--editor", "--export-release", target.name, str(binary), "--quit"]),
    ]:
        start = time.monotonic()
        result = run_validated_godot(stage, [str(engine), "--headless", "--path", str(stage), *args], env, 300)
        log = result.stdout + result.stderr
        (output / f"{label}.log").write_text(log, encoding="utf-8")
        results.append(dict(step=label, exit=result.returncode, errors=log.count("ERROR:"), seconds=round(time.monotonic()-start, 2)))
        if result.returncode or "ERROR:" in log:
            raise RuntimeError(f"{label} failed; see {output / (label + '.log')}")
    if not binary.is_file() or binary.stat().st_size <= template.stat().st_size:
        raise RuntimeError("Export missing embedded game resources")
    with binary.open("rb") as executable:
        if executable.read(len(target.header)) != target.header:
            raise RuntimeError(f"Wrong executable format for {target.name}")
    if platform == "linux":
        binary.chmod(binary.stat().st_mode | 0o111)
    report = dict(
        engine=version.stdout.strip(),
        source_commit=subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip(),
        template_sha256=target.template_sha256,
        source_sha256=copied,
        steps=results,
        binary=dict(file=binary.name, bytes=binary.stat().st_size, sha256=digest(binary)),
        scope=f"{target.name} x86_64 release executable with embedded PCK; runtime acceptance is a separate step",
    )
    (output / "build.json").write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return report


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", type=Path, required=True)
    parser.add_argument("--template", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--platform", choices=TARGETS, default="linux")
    args = parser.parse_args()
    report = build(args.godot.resolve(), args.template.resolve(), args.output.resolve(), args.platform)
    print(f"PASS: {args.platform.capitalize()} release export", json.dumps(report["binary"]))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
