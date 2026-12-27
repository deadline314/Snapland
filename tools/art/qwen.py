"""Batch picture generation with the local ComfyUI and Qwen Image 2.1.

    python tools/art/qwen.py jobs.json --out D:/Cache/snapland/art
    python tools/art/qwen.py --stop

jobs.json is a list of {"name", "prompt", "w", "h", "seed", "steps", "refs"};
refs (local paths) switch the model to edit mode and keep the first picture's
size. A finished job with the same settings is reused, so a rerun only makes
what is missing. One batch runs at a time across checkouts; the server starts
on demand and keeps its models loaded until --stop.

The model paints transparency itself: ask for "Transparent background, isolated
cut-out with an empty alpha channel behind it" and use the picture as it comes.
Never paint on a plain backdrop to cut it out afterwards; that leaves pale edges.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import time
import urllib.error
import urllib.request
import uuid

# Not ComfyUI's usual 8188: Windows reserves blocks of ports around it on some days.
PORT = os.environ.get("COMFYUI_PORT", "18188")
HOST = f"http://127.0.0.1:{PORT}"
COMFY = Path(os.environ.get("COMFYUI_DIR", "C:/ComfyUI"))
UNET = "qwen-image-2.1-UC-int8_convrot.safetensors"
CLIP = "qwen3vl_8b_int8_convrot.safetensors"
VAE = "qwen_image_2.1_vae_bf16.safetensors"
LOCK = Path(tempfile.gettempdir()) / "snapland-qwen.lock"
# One file per waiting batch, named by arrival time; the oldest live one goes next.
LINE = Path(tempfile.gettempdir()) / "snapland-qwen-line"
WAIT_LIMIT = 4 * 3600.0
PID_FILE = Path(tempfile.gettempdir()) / "snapland-qwen.pid"
JOB_TIMEOUT = 420.0
# The server outlives the batch (and a killed terminal), so its models stay loaded.
SERVER_FLAGS = getattr(subprocess, "CREATE_NO_WINDOW", 0) | getattr(subprocess, "CREATE_NEW_PROCESS_GROUP", 0)


def _call(path: str, data: bytes | None = None, headers: dict | None = None, timeout: float = 30.0) -> bytes:
    request = urllib.request.Request(HOST + path, data, headers or {})
    with urllib.request.urlopen(request, timeout=timeout) as reply:
        return reply.read()


def ready() -> bool:
    try:
        _call("/system_stats", timeout=3)
        return True
    except OSError:
        return False


def start(cache: Path) -> None:
    if ready():
        return
    python = next(p for p in (COMFY / "venv/Scripts/python.exe", COMFY / ".venv/Scripts/python.exe") if p.is_file())
    cache.mkdir(parents=True, exist_ok=True)
    for folder in ("comfy-out", "comfy-temp"):
        (cache / folder).mkdir(exist_ok=True)
    with (cache / "comfy.log").open("w", encoding="utf-8") as log:
        process = subprocess.Popen(
            [str(python), "main.py", "--listen", "127.0.0.1", "--port", PORT, "--disable-auto-launch",
             "--output-directory", str(cache / "comfy-out"), "--temp-directory", str(cache / "comfy-temp"),
             *os.environ.get("COMFYUI_FLAGS", "--reserve-vram 1.5 --cache-lru 400").split()],
            cwd=COMFY, stdout=log, stderr=subprocess.STDOUT, creationflags=SERVER_FLAGS)
    PID_FILE.write_text(str(process.pid))
    deadline = time.monotonic() + 150
    while not ready():
        if process.poll() is not None or time.monotonic() > deadline:
            raise RuntimeError(f"ComfyUI did not start; see {cache / 'comfy.log'}")
        time.sleep(1.5)


def stop() -> None:
    """Stop only the server this tool started."""
    if not PID_FILE.is_file():
        print("no server started by this tool")
        return
    subprocess.run(["taskkill", "/PID", PID_FILE.read_text().strip(), "/T", "/F"], capture_output=True, check=False)
    PID_FILE.unlink()


def upload(path: Path) -> str:
    name = hashlib.sha1(path.read_bytes()).hexdigest()[:16] + ".png"
    mark = uuid.uuid4().hex
    body = (f'--{mark}\r\nContent-Disposition: form-data; name="overwrite"\r\n\r\ntrue\r\n--{mark}\r\n'
            f'Content-Disposition: form-data; name="image"; filename="{name}"\r\nContent-Type: image/png\r\n\r\n').encode()
    body += path.read_bytes() + f"\r\n--{mark}--\r\n".encode()
    return json.loads(_call("/upload/image", body, {"Content-Type": f"multipart/form-data; boundary={mark}"}, 60))["name"]


def graph(job: dict, refs: list[str]) -> dict:
    nodes = {
        "1": {"class_type": "UNETLoader", "inputs": {"unet_name": UNET, "weight_dtype": "default"}},
        "1c": {"class_type": "QwenImage21Cache", "inputs": {"model": ["1", 0], "device": "cpu", "dtype": "default"}},
        "2": {"class_type": "CLIPLoader", "inputs": {"clip_name": CLIP, "type": "qwen_image", "device": "default"}},
        "3": {"class_type": "VAELoader", "inputs": {"vae_name": VAE}},
        "4": {"class_type": "TextEncodeQwenImage21", "inputs": {
            "clip": ["2", 0], "prompt": job["prompt"], "negative_prompt": "", "vae": ["3", 0], "resolution": int(job.get("resolution", 1024))}},
        "5": {"class_type": "EmptyLatentImage", "inputs": {"width": job.get("w", 1024), "height": job.get("h", 1024), "batch_size": 1}},
        "6": {"class_type": "KSampler", "inputs": {
            "model": ["1c", 0], "positive": ["4", 0], "negative": ["4", 1], "latent_image": ["5", 0], "seed": job["seed"],
            "steps": job.get("steps", 20), "cfg": 1.0, "sampler_name": "euler", "scheduler": "simple", "denoise": 1.0}},
        "7": {"class_type": "VAEDecode", "inputs": {"samples": ["6", 0], "vae": ["3", 0]}},
        "8": {"class_type": "SaveImage", "inputs": {"images": ["7", 0], "filename_prefix": "snapland"}},
    }
    for index, name in enumerate(refs):
        nodes[f"L{index}"] = {"class_type": "LoadImage", "inputs": {"image": name}}
        nodes[f"A{index}"] = {"class_type": "JoinImageWithAlpha", "inputs": {"image": [f"L{index}", 0], "alpha": [f"L{index}", 1]}}
        nodes["4"]["inputs"][f"images.image_{index + 1}"] = [f"A{index}", 0]
    if refs:
        nodes["6"]["inputs"]["latent_image"] = ["4", 2]
        del nodes["5"]
    return nodes


def finish(ticket: str, name: str) -> dict:
    deadline = time.monotonic() + JOB_TIMEOUT
    while True:
        history = json.loads(_call(f"/history/{ticket}"))
        if ticket in history:
            break
        if time.monotonic() > deadline:
            raise TimeoutError(f"{name} did not finish in {JOB_TIMEOUT:.0f} s")
        time.sleep(0.5)
    if history[ticket]["status"]["status_str"] == "error":
        raise RuntimeError(json.dumps(history[ticket]["status"])[:1500])
    return history[ticket]


def queue(nodes: dict) -> str:
    try:
        return json.loads(_call("/prompt", json.dumps({"prompt": nodes}).encode(), {"Content-Type": "application/json"}, 60))["prompt_id"]
    except urllib.error.HTTPError as error:
        raise RuntimeError(error.read().decode("utf-8", "replace")[:1500]) from error


def encode(job: dict) -> None:
    """Read the prompt (and references) now, so the text encoder and the painter
    are each loaded once per batch instead of once per picture."""
    nodes = graph(job, [upload(Path(p)) for p in job.get("refs", [])])
    keep = {key: node for key, node in nodes.items() if key in ("2", "3", "4") or key[0] in "LA"}
    keep["p"] = {"class_type": "PreviewAny", "inputs": {"source": ["4", 0]}}
    finish(queue(keep), job["name"])


def done(job: dict, out: Path) -> bool:
    picture, mark = out / f"{job['name']}.png", out / f"{job['name']}.key"
    return picture.is_file() and mark.is_file() and mark.read_text() == settings_key(job)


def done_safely(job: dict, out: Path) -> bool:
    return all(Path(p).is_file() for p in job.get("refs", [])) and done(job, out)


def settings_key(job: dict) -> str:
    refs = [hashlib.sha1(Path(p).read_bytes()).hexdigest() for p in job.get("refs", [])]
    return hashlib.sha1(json.dumps([UNET, job, refs], sort_keys=True).encode()).hexdigest()


def render(job: dict, out: Path) -> Path:
    refs = [Path(p) for p in job.get("refs", [])]
    picture, mark = out / f"{job['name']}.png", out / f"{job['name']}.key"
    if done(job, out):
        return picture
    key = settings_key(job)
    entry = finish(queue(graph(job, [upload(p) for p in refs])), job["name"])
    images = [image for node in entry.get("outputs", {}).values() for image in node.get("images", [])]
    if not images:
        raise RuntimeError(json.dumps(entry["status"])[:1500])
    image = images[0]
    picture.parent.mkdir(parents=True, exist_ok=True)
    picture.write_bytes(_call(f"/view?filename={image['filename']}&subfolder={image['subfolder']}&type={image['type']}", timeout=60))
    mark.write_text(key)
    return picture


def take_turn() -> bool:
    """Wait in line for the card, first come first served. False after WAIT_LIMIT."""
    LINE.mkdir(exist_ok=True)
    ticket = LINE / f"{time.time_ns()}-{os.getpid()}"
    ticket.touch()
    began = time.monotonic()
    try:
        while time.monotonic() - began < WAIT_LIMIT:
            # A waiting batch touches its ticket every round; a killed one stops.
            os.utime(ticket)
            if not any(other.name < ticket.name and _age(other) < 30 for other in LINE.iterdir()):
                try:
                    LOCK.mkdir()
                    return True
                except FileExistsError:
                    # The holder touches its lock before every picture; a dead one stops.
                    if JOB_TIMEOUT + 60 < _age(LOCK) < float("inf"):
                        try:
                            LOCK.rmdir()
                        except FileNotFoundError:
                            pass
            time.sleep(2)
        return False
    finally:
        ticket.unlink(missing_ok=True)


def _age(path: Path) -> float:
    """Seconds since `path` was touched; endless when it has just been removed."""
    try:
        return time.time() - path.stat().st_mtime
    except FileNotFoundError:
        return float("inf")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("jobs", nargs="?", type=Path)
    parser.add_argument("--out", type=Path, default=Path("D:/Cache/snapland/art"))
    parser.add_argument("--cache", type=Path, default=Path("D:/Cache/snapland/comfy"))
    parser.add_argument("--stop", action="store_true")
    args = parser.parse_args()
    if args.stop:
        stop()
        return 0
    if args.jobs is None:
        parser.error("jobs.json is required")
    jobs = json.loads(args.jobs.read_text(encoding="utf-8"))
    if not take_turn():
        print("another batch is still running", file=sys.stderr)
        return 1
    failed = 0
    try:
        start(args.cache)
        for job in jobs:
            # A picture made from another one in this batch is read when its turn comes.
            if not done_safely(job, args.out) and all(Path(p).is_file() for p in job.get("refs", [])):
                os.utime(LOCK)
                try:
                    encode(job)
                except (RuntimeError, TimeoutError, OSError) as error:
                    print(f"encode {job['name']}: {error}", file=sys.stderr, flush=True)
        for job in jobs:
            os.utime(LOCK)
            began = time.monotonic()
            try:
                print(f"{render(job, args.out)} {time.monotonic() - began:.1f}s", flush=True)
            except (RuntimeError, TimeoutError, OSError) as error:
                failed += 1
                print(f"FAILED {job['name']}: {error}", file=sys.stderr, flush=True)
    finally:
        LOCK.rmdir()
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
