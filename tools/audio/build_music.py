"""Render music and ambience to assets/audio as seamless Ogg Vorbis loops.

    python tools/audio/build_music.py                # everything
    python tools/audio/build_music.py harbor combat  # only these cues
    python tools/audio/build_music.py --draft DIR harbor   # WAV into DIR, no manifest

Needs ffmpeg with libvorbis. The manifest records loudness, true peak and the
measured loop seam of the decoded file, not of the render that went in.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import subprocess
import time
import zlib
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np

import dsp as d
from score import loudness, master

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/audio/music"
MANIFEST = OUT / "manifest.json"
QUALITY = {"region": 3.0, "stem": 3.0, "game": 2.0, "bed": 1.0, "spot": 1.0, "ride": 0.0}
# The far version has nothing above 3 kHz, so it needs fewer bits.
SPARE = {"welcome_worn": 0.0}
FOLDER = {"game": "games", "bed": "../ambience", "spot": "../ambience/spots", "ride": "../ambience/rides"}


def catalogue() -> dict:
    """cue -> (kind, writer). Ambience cues are named bed:harbor, spot:creak and ride:wheel."""
    from ambience import BEDS, SPOTS, render_bed
    from music_combat import TRACKS as fights
    from music_games import TRACKS as games
    from music_regions import TRACKS as regions
    from rides import RIDES, render_ride, whoop
    cues = {name: (kind, write) for kind, table in (("region", regions), ("stem", fights), ("game", games)) for name, write in table.items()}
    cues |= {f"bed:{name}": ("bed", lambda name=name: {"main": master(render_bed(name), -27, squeeze=1)}) for name in BEDS}
    cues |= {f"spot:{name}": ("spot", lambda name=name, make=make: {"main": distant(name, make)}) for name, make in SPOTS.items()}
    cues |= {f"spot:whoop_{k}": ("spot", lambda k=k: {"main": distant(f"whoop_{k}", whoop)}) for k in (1, 2, 3)}
    cues |= {f"ride:{name}": ("ride", lambda name=name: {"main": master(render_ride(name), -21)}) for name in RIDES}
    return cues


def distant(name: str, make) -> np.ndarray:
    x = make(np.random.default_rng(zlib.crc32(name.encode())))
    return d.level_to(d.highpass(x if x.ndim == 2 else np.stack([x, x], 1), 50), -24, 0.4)


def decode(path: Path) -> np.ndarray:
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-ar", str(d.SR), "-ac", "2", "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, "<f4").astype(float).reshape(-1, 2)


def seam(x: np.ndarray, window: float = 0.05) -> dict:
    """The wrap compared with ordinary moments of the same music."""
    jump = float(np.max(np.abs(x[0] - x[-1])))
    steps = np.max(np.abs(np.diff(x, axis=0)), 1)
    n = d.frames(window)
    ring = np.concatenate([x[-n:], x[:n]])
    level = lambda y: 10 * np.log10(np.mean(y ** 2) + 1e-12)
    return {"sample_jump": round(jump, 5), "usual_step_p999": round(float(np.quantile(steps, 0.999)), 5), "level_step_db": round(float(level(ring[n:]) - level(ring[:n])), 2)}


def encode(x: np.ndarray, path: Path, quality: float) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    # A fixed serial and no encoder tags keep the bytes the same on every run.
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(d.SR), "-ac", "2", "-i", "-", "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", "-c:a", "libvorbis", "-q:a", str(quality), str(path)],
        input=x.astype("<f4").tobytes(), check=True)


def render(job: tuple[str, str | None]) -> tuple[list[str], dict]:
    """One cue, in its own process."""
    name, draft = job
    kind, write = catalogue()[name]
    begun = time.time()
    stems = write()
    assert len({len(x) for x in stems.values()}) == 1, f"{name}: stems must share one length"
    lines, files = [], {}
    for stem, x in stems.items():
        label = name.split(":")[-1] if stem == "main" else f"{name}_{stem}"
        if draft:
            d.write_wav(Path(draft) / f"{label}.wav", x)
            lines.append(f"{label:22} {len(x) / d.SR:6.1f}s {loudness(x):6.1f} LUFS {20 * np.log10(d.true_peak(x)):5.1f} dBTP ({time.time() - begun:.0f}s)")
            continue
        path = (OUT / FOLDER.get(kind, "") / f"{label}.ogg").resolve()
        encode(x, path, SPARE.get(label, QUALITY[kind]))
        y = decode(path)
        assert len(y) == len(x), f"{label}: encoder changed the length, the loop would drift"
        data = path.read_bytes()
        row = {"sha256": hashlib.sha256(data).hexdigest(), "bytes": len(data), "kind": kind, "frames": len(y), "lufs": round(loudness(y), 1),
            "true_peak_db": round(float(20 * np.log10(d.true_peak(y))), 1)}
        if kind != "spot":
            row["seam"] = seam(y)
        files[path.relative_to(OUT.parent).as_posix()] = row
        lines.append(f"{label:22} {len(x) / d.SR:6.1f}s {row['lufs']:6.1f} LUFS {row['true_peak_db']:5.1f} dBTP {len(data) / 1e6:5.2f} MB seam {row.get('seam')} ({time.time() - begun:.0f}s)")
    return lines, files


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("cues", nargs="*")
    parser.add_argument("--draft", type=Path)
    parser.add_argument("--jobs", type=int, default=5)
    args = parser.parse_args()
    manifest = json.loads(MANIFEST.read_text(encoding="utf-8")) if MANIFEST.exists() else {}
    files = manifest.get("files", {})
    jobs = [(name, str(args.draft) if args.draft else None) for name in args.cues or catalogue()]
    with ProcessPoolExecutor(min(args.jobs, len(jobs))) as pool:
        for lines, made in pool.map(render, jobs):
            files |= made
            print("\n".join(lines), flush=True)
    if args.draft:
        return
    files = {name: row for name, row in sorted(files.items()) if (OUT.parent / name).exists()}
    MANIFEST.write_text(json.dumps({"license": "CC0-1.0", "included_license": "assets/audio/cc0/licenses/generated-tones.txt",
        "origin": "Original compositions and synthesis by tools/audio/build_music.py; no recordings, samples or third-party melodies.",
        "human_listening": "pending", "files": files}, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
