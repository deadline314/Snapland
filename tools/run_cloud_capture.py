"""Photograph or film a review scene on a machine without a graphics card.

Godot draws with the software Vulkan driver on a display nobody sees. The
picture is the game's own forward_plus one; when the driver cannot give it, the
run fails and says why (see game/review/cloud_stage.gd). Progress goes to a
throwaway save. How to prepare a machine: design/runtime/cloud-capture.md.

Photographs (the scene writes them to SNAPLAND_CAPTURE_DIR):
    python tools/run_cloud_capture.py res://game/review/look_tour.tscn --out build/look spots=harbor phases=noon,night

A film, in short runs with two engines at once:
    python tools/run_cloud_capture.py res://game/review/park_film.tscn --out build/film --film rides.mp4 --split rides show=rides rides=pier_swing,sky_wheel
"""
from __future__ import annotations

import argparse
from collections.abc import Iterator, Sequence
from concurrent.futures import ThreadPoolExecutor
from contextlib import contextmanager
from dataclasses import dataclass
import json
import os
from pathlib import Path
import select
import shutil
import subprocess
import sys
import tempfile
import time

if __package__:
    from .godot_entrypoints import run_validated_godot
else:
    from godot_entrypoints import run_validated_godot

ROOT = Path(__file__).resolve().parents[1]
STAGE = "res://game/review/cloud_stage.tscn"
READY = "STAGE_READY "
CUT = "FILM_CUT "
DRIVER_FOLDERS = (Path("/usr/share/vulkan/icd.d"), Path("/etc/vulkan/icd.d"))
PACKAGES = "sudo apt-get install -y mesa-vulkan-drivers xvfb ffmpeg"
DISPLAY_SECONDS = 15.0
# What a run stopped by the kernel returns; Windows has no name for this signal.
KILLED = -9
IMPORT_SECONDS = 900.0


class CaptureError(RuntimeError):
    """Something a person has to fix; the message says what."""


@dataclass(frozen=True)
class Take:
    """What one engine run left behind."""

    stage: dict
    cuts: list[tuple[int, int]]
    frames: list[Path]
    log: str

    def kept(self) -> list[Path]:
        """The frames worth showing: the scene's cuts, or all after the stage was ready."""
        cuts = self.cuts or [(int(self.stage["frame"]), len(self.frames) - 1)]
        return [self.frames[index] for first, last in cuts for index in range(max(first, 0), min(last + 1, len(self.frames)))]


# --- Reading what the engine said ---------------------------------------------

def _rows(log: str, mark: str) -> list[dict]:
    return [json.loads(line[len(mark):]) for line in log.splitlines() if line.startswith(mark)]


def read_take(log: str, returncode: int, frames: Sequence[Path] = ()) -> Take:
    """Turn a finished run into a Take, or explain why its pictures cannot be used."""
    refused = [line.split("STAGE_REFUSED: ", 1)[1] for line in log.splitlines() if "STAGE_REFUSED: " in line]
    if refused:
        raise CaptureError(f"The stage refused to open: {refused[0]}")
    stage = _rows(log, READY)
    if not stage:
        raise CaptureError("The engine stopped before the stage was ready; read the log above.")
    if returncode == KILLED:
        raise CaptureError("The machine ran out of memory and stopped the engine; use --jobs 1 or a smaller --batch.")
    if returncode != 0:
        raise CaptureError(f"The engine stopped with code {returncode}; read the log above.")
    # What the engine finds left over while closing comes after the last picture.
    errors = [line for line in log.splitlines() if "ERROR:" in line and "at exit" not in line]
    if errors:
        raise CaptureError(f"The scene reported {len(errors)} errors, first: {errors[0].strip()}")
    return Take(stage[0], [(int(row["first"]), int(row["last"])) for row in _rows(log, CUT)], sorted(frames), log)


def share_out(arguments: Sequence[str], key: str, batch: int) -> list[list[str]]:
    """Cut the comma list in `key=a,b,c` into runs of at most `batch` names, keeping its order."""
    if not key:
        return [list(arguments)]
    index = next((i for i, value in enumerate(arguments) if value.startswith(key + "=")), None)
    names = [name for name in arguments[index].split("=", 1)[1].split(",") if name] if index is not None else []
    if not names:
        raise CaptureError(f"--split {key} needs {key}=first,second,... among the scene's arguments.")
    batch = max(1, batch)
    return [[*arguments[:index], f"{key}={','.join(names[start:start + batch])}", *arguments[index + 1:]]
            for start in range(0, len(names), batch)]


def engine_command(engine: str, size: str, fps: int, arguments: Sequence[str], movie: Path | None) -> list[str]:
    command = [engine, "--path", str(ROOT), "--rendering-driver", "vulkan", "--rendering-method", "forward_plus",
               "--audio-driver", "Dummy", "--resolution", size, "--fixed-fps", str(fps)]
    if movie is not None:
        command += ["--write-movie", str(movie)]
    command.append(STAGE)
    return command + (["--", *arguments] if arguments else [])


# --- The machine --------------------------------------------------------------

def software_driver(folders: Sequence[Path] = DRIVER_FOLDERS) -> Path:
    """The Vulkan driver that draws on the processor (Mesa's lavapipe)."""
    for folder in folders:
        found = sorted(folder.glob("lvp_icd*.json"))
        if found:
            return found[0]
    raise CaptureError(f"The software Vulkan driver is missing. Install it with: {PACKAGES}")


def check_machine(film: bool) -> str:
    engine = os.environ.get("GODOT_BIN", "")
    if not engine or not Path(engine).is_file():
        raise CaptureError("GODOT_BIN must point to the Godot 4.7.2 executable.")
    for program in ["Xvfb", *(["ffmpeg"] if film else [])]:
        if shutil.which(program) is None:
            raise CaptureError(f"{program} is missing. Install it with: {PACKAGES}")
    return engine


@contextmanager
def unseen_display(size: str) -> Iterator[str]:
    """A display of our own, so runs never meet on one and nothing is left behind."""
    reader, writer = os.pipe()
    server = subprocess.Popen(
        ["Xvfb", "-displayfd", str(writer), "-screen", "0", f"{size}x24", "-nolisten", "tcp"],
        pass_fds=(writer,), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
    )
    os.close(writer)
    try:
        ready, _, _ = select.select([reader], [], [], DISPLAY_SECONDS)
        number = os.read(reader, 16).decode().strip() if ready else ""
        if not number:
            raise CaptureError("Xvfb did not open a display.")
        yield f":{number}"
    finally:
        os.close(reader)
        server.terminate()
        try:
            server.wait(5)
        except subprocess.TimeoutExpired:
            server.kill()
            server.wait()


def import_project(engine: str) -> None:
    """A fresh checkout has no imported pictures yet; the engine makes them once."""
    if (ROOT / ".godot" / "imported").is_dir():
        return
    print("First run in this checkout: importing the project (about a minute).", flush=True)
    result = run_validated_godot(ROOT, [engine, "--headless", "--editor", "--import", "--path", str(ROOT)], timeout=IMPORT_SECONDS)
    if result.returncode != 0:
        raise CaptureError("The project could not be imported:\n" + (result.stdout + result.stderr)[-2000:])


def shoot(engine: str, scene: str, arguments: Sequence[str], out: Path, work: Path, size: str, fps: int, timeout: float, film: bool) -> Take:
    """One engine run on its own display with its own save."""
    work.mkdir(parents=True)
    env = dict(os.environ)
    env.update({
        "SNAPLAND_STAGE_SCENE": scene,
        "SNAPLAND_CAPTURE_DIR": str(out),
        "SNAPLAND_SAVE_PATH": str(work / "profile" / "progress.json"),
        "VK_DRIVER_FILES": str(software_driver()),
        "VK_ICD_FILENAMES": str(software_driver()),
    })
    movie = work / "frame.png" if film else None
    with unseen_display(size) as display:
        env["DISPLAY"] = display
        try:
            result = run_validated_godot(ROOT, engine_command(engine, size, fps, arguments, movie), env=env, timeout=timeout)
        except subprocess.TimeoutExpired as error:
            raise CaptureError(f"Stopped after {timeout:.0f} s; raise --timeout or ask for less.\n{str(error.output or '')[-2000:]}") from None
    log = result.stdout + result.stderr
    print(log, flush=True)
    return read_take(log, result.returncode, list(work.glob("frame*.png")))


# --- What the user gets -------------------------------------------------------

def _in_a_row(pictures: Sequence[Path], folder: Path) -> str:
    """Number `pictures` 0, 1, 2 ... in `folder`, the way ffmpeg reads them."""
    folder.mkdir()
    for number, picture in enumerate(pictures):
        linked = folder / f"{number:06d}.png"
        try:
            linked.symlink_to(picture.resolve())
        except OSError:
            # Windows lets only administrators make links.
            shutil.copyfile(picture, linked)
    return str(folder / "%06d.png")


def _ffmpeg(arguments: Sequence[str]) -> None:
    result = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", *arguments], capture_output=True, text=True)
    if result.returncode != 0:
        raise CaptureError("ffmpeg failed: " + result.stderr.strip()[-1000:])


def write_film(frames: Sequence[Path], fps: int, target: Path, work: Path) -> None:
    if not frames:
        raise CaptureError("Not one frame to put in the film.")
    _ffmpeg(["-framerate", str(fps), "-i", _in_a_row(frames, work / "row"), "-c:v", "libx264", "-preset", "slow", "-crf", "18",
             "-pix_fmt", "yuv420p", "-movflags", "+faststart", str(target)])


def write_sheet(pictures: Sequence[Path], columns: int, target: Path, work: Path) -> None:
    rows = -(-len(pictures) // columns)
    _ffmpeg(["-i", _in_a_row(pictures, work / "tiles"), "-vf", f"scale=800:-2:flags=lanczos,tile={columns}x{rows}:padding=8:margin=8:color=0x15191c",
             "-frames:v", "1", "-q:v", "2", str(target)])


def capture(args: argparse.Namespace) -> None:
    engine = check_machine(bool(args.film or args.sheet))
    software_driver()
    runs = share_out(args.scene_args, args.split, args.batch)
    out = Path(args.out).resolve()
    out.mkdir(parents=True, exist_ok=True)
    import_project(engine)
    started = time.time()
    # Beside the result, not in /tmp: a minute of film passes through as 1.5 GB of frames.
    with tempfile.TemporaryDirectory(prefix=".capture-", dir=out) as folder:
        work = Path(folder)
        with ThreadPoolExecutor(max(1, args.jobs)) as pool:
            jobs = [pool.submit(shoot, engine, args.scene, run, out, work / f"run{number}", args.size, args.fps, args.timeout, bool(args.film))
                    for number, run in enumerate(runs)]
            takes = [job.result() for job in jobs]
        pictures = sorted(path for path in out.glob("*.png") if path.stat().st_mtime >= started - 1.0)
        frames = [frame for take in takes for frame in take.kept()]
        if args.film:
            write_film(frames, args.fps, out / args.film, work)
        elif not pictures:
            raise CaptureError("The scene ended without a picture.")
        if args.sheet and pictures:
            write_sheet(pictures, args.sheet, out / "sheet.jpg", work)
    stage = takes[0].stage
    print(f"CLOUD CAPTURE: {len(pictures)} pictures, {len(frames) / args.fps if args.film else 0:.1f} s of film in {time.time() - started:.0f} s; "
          f"{stage['device']}, edge smoothing {stage['smoothing']}. Look at them before you call it done.")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("scene", help="review scene to show, e.g. res://game/review/look_tour.tscn")
    parser.add_argument("--out", required=True, help="folder that receives the pictures and the film")
    parser.add_argument("--film", metavar="NAME.mp4", help="also film the run; a scene picks its own cuts by printing FILM_CUT lines")
    parser.add_argument("--sheet", type=int, metavar="COLUMNS", help="put the pictures side by side in sheet.jpg")
    parser.add_argument("--split", metavar="KEY", default="", help="cut the list in KEY=a,b,c into runs of --batch names; the film keeps the order")
    parser.add_argument("--batch", type=int, default=3, help="names per engine; memory grows with every district an engine has built")
    parser.add_argument("--jobs", type=int, default=2, help="engines at once with --split; one uses about two processors and 4 to 8 GB")
    parser.add_argument("--size", default="1280x720", help="picture size, WIDTHxHEIGHT")
    parser.add_argument("--fps", type=int, choices=(24, 30, 60), default=24, help="frame clock of the run and of the film")
    parser.add_argument("--timeout", type=float, default=1800.0, help="seconds before a run is stopped")
    parser.add_argument("scene_args", nargs="*", help="key=value arguments for the scene")
    args = parser.parse_intermixed_args()
    try:
        capture(args)
    except (CaptureError, ValueError) as error:
        print(f"Cloud capture failed: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
