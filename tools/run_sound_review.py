"""Record a native audio driver without sending the test mix to the speakers.

Use a new folder for each capture. These cases only record the game's own
Master mix, never microphone or system audio. No human audition is implied.
"""
from __future__ import annotations

import argparse
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
from typing import NamedTuple
import wave

if __package__:
    from .run_native_capture import OFFSCREEN_POSITION, ROOT, run_validated_godot, single_native_run
else:
    from run_native_capture import OFFSCREEN_POSITION, ROOT, run_validated_godot, single_native_run


class Review(NamedTuple):
    scene: str
    timeout: int
    mix: str
    timeline: str


# Only scenes which silence Master BEFORE loading the game are eligible.
CASES = {
    "seams": Review("tests/native_cc0_audio_review", 1200, "MIC-3-native-mix.wav", "MIC-3-native-timeline.json"),
    "coast": Review("tests/native_island_audio_dynamics", 95, "MIC-2-main-master-mix.wav",
                    "MIC-2-audio-dynamics-report.json"),
    "ensemble": Review("review/ensemble_voices", 110, "ensemble.wav", "ensemble.json"),
    "voices": Review("review/island_voices", 95, "voices.wav", "voices.json"),
    "controls": Review("review/booth_soundcheck", 150, "soundcheck.wav", "soundcheck.json"),
    "games": Review("tests/native_game_audio_review", 285, "game-audio-mix.wav", "game-audio-timeline.json"),
}


def command_for(engine: str, case: str, output: Path) -> list[str]:
    if case not in CASES or not output.is_absolute():
        raise ValueError("Select a known scene and a fresh absolute output path.")
    scene = CASES[case].scene
    flags = ["--silent-device-review"]
    if case == "coast":
        flags.extend(["--audio-output", str(output)])
    elif case == "seams":
        flags.extend([f"--audio-review-output={output}", "--review-two-loops"])
    elif case == "games":
        flags.extend([f"--audio-review-output={output}", "--review-film"])
    return [
        engine, "--path", str(ROOT), "--resolution", "1152x720",
        "--position", OFFSCREEN_POSITION, f"res://game/{scene}.tscn", "--", *flags,
    ]


def verify_recording(path: Path, rate: int) -> None:
    with wave.open(str(path), "rb") as stream:
        if (stream.getnchannels(), stream.getsampwidth(), stream.getframerate()) != (2, 2, rate):
            raise ValueError(f"Unexpected channel count, format or mix rate in {path.name}")
        if stream.getnframes() < rate:
            raise ValueError(f"Short Master recording in {path.name}")
        stream.setpos(stream.getnframes() - 1)
        if len(stream.readframes(1)) != 4:
            raise ValueError(f"Truncated Master recording in {path.name}")


def verify_capture(review: Review, output: Path) -> None:
    timeline = json.loads((output / review.timeline).read_text(encoding="utf-8"))
    if not isinstance(timeline, dict) or timeline.get("output_bus_muted") is not True:
        raise ValueError("Missing final output mute check")
    driver = timeline.get("audio_driver", timeline.get("driver"))
    rate = timeline.get("pcm_mix_rate_hz", timeline.get("mix_rate"))
    if not isinstance(driver, str) or driver.strip().lower() in ("", "dummy"):
        raise ValueError("No native driver recorded")
    if not isinstance(rate, (int, float)) or not 8000 <= rate <= 384000:
        raise ValueError("Missing or invalid audio rate")
    verify_recording(output / review.mix, rate)
    if review == CASES["seams"]:
        verify_seams(output, rate, driver)


def verify_seams(output: Path, rate: int, driver: str) -> None:
    report = json.loads((output / "seams.json").read_text(encoding="utf-8"))
    if (not isinstance(report, dict) or report.get("driver") != driver
            or report.get("mix_rate") != rate or report.get("output_bus_muted") is not True):
        raise ValueError("Loop recording conditions changed")
    expected = [(track, turn) for track in ("harbor", "plaza", "game") for turn in (1, 2)]
    entries = report.get("seams")
    if not isinstance(entries, list) or len(entries) != len(expected):
        raise ValueError("Expected exactly two transitions per track")
    for (track, turn), entry in zip(expected, entries):
        if (not isinstance(entry, dict) or (entry.get("track"), entry.get("turn")) != (track, turn)
                or not all(isinstance(entry.get(k), (int, float)) for k in ("length", "previous", "next"))
                or not 8 < entry["length"] <= 900
                or not entry["length"] - 1 <= entry["previous"] <= entry["length"] + 1
                or not 0 <= entry["next"] < 1):
            raise ValueError(f"Invalid playback transition for {track} #{turn}")
        verify_recording(output / f"seam-{track}-{turn}.wav", rate)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("case", choices=CASES)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    out = args.out.resolve()
    engine = os.environ.get("GODOT_BIN", "")
    if not Path(engine).is_file():
        parser.error("GODOT_BIN must point to the Godot executable")
    review = CASES[args.case]
    try:
        with tempfile.TemporaryDirectory(prefix="snapland-audio-") as tmp, single_native_run():
            if out.exists():
                parser.error(f"Output already exists: {out}")
            # The dynamics scene owns its output directory and refuses reuse.
            if args.case != "coast":
                out.mkdir(parents=True)
            env = dict(os.environ, SNAPLAND_CAPTURE_DIR=str(out),
                       SNAPLAND_SAVE_PATH=str(Path(tmp) / "review" / "progress.json"))
            run = run_validated_godot(ROOT, command_for(engine, args.case, out), env=env, timeout=review.timeout)
    except (subprocess.TimeoutExpired, TimeoutError, OSError, ValueError) as error:
        print(error, file=sys.stderr)
        return 1
    log = run.stdout + run.stderr
    print(log)
    if run.returncode or "ERROR:" in log or "PASS:" not in log or "output bus muted" not in log:
        return 1
    try:
        verify_capture(review, out)
    except (OSError, ValueError, EOFError, wave.Error) as error:
        print(f"Invalid Master recording: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
