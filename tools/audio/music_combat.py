"""Fight music in stems. All stems of one cue share a clock and add up under the ceiling."""
from __future__ import annotations

from typing import Callable

import numpy as np

import dsp as d
import instruments as i
from music_regions import Stems, melody, pads, phrase, steps
from score import Score, master

TRACKS: dict[str, Callable[[], Stems]] = {}


def track(name: str) -> Callable:
    def register(write: Callable[[], Stems]) -> Callable[[], Stems]:
        TRACKS[name] = write
        return write
    return register


def stack(stems: Stems, ceiling_db: float = -1.4) -> Stems:
    """One gain for the whole stack: balance stays, and every layer together still clears the ceiling."""
    peak = d.true_peak(sum(stems.values()))
    gain = min(1.0, d.db(ceiling_db) / peak)
    return {name: x * gain for name, x in stems.items()}


@track("combat")
def combat() -> Stems:
    """E phrygian at 132. pulse = someone is in the room; drive = they have started; edge = you might lose."""
    s = Score(132, 128, 201, loose=0.0025)
    E, F, C, G, B7, Bb, Am = [28, 52, 55, 59, 64], [29, 53, 57, 60, 65], [36, 52, 55, 60, 64], [31, 50, 55, 59, 62], [35, 51, 57, 59, 63], [34, 53, 58, 62, 65], [33, 52, 57, 60, 64]
    form = [E, E, F, E, E, G, F, B7] * 2 + [Am, Am, E, E, F, F, B7, B7] + [E, Bb, F, E, C, G, F, B7]
    kicks = []
    for bar, chord in enumerate(form):
        at, half = bar * 4, 16 <= bar < 20
        root = chord[0] + (12 if chord[0] < 28 else 0)
        # pulse
        for k in range(16):
            strong = k in (0, 3, 6, 10, 12)
            s.play("throb", i.bass, root + (12 if k in (6, 14) else 1 if k == 15 and bar % 4 == 3 else 0), at + k * 0.25, 0.19, 0 if strong else -7, vel=0.62, bright=520, fall=0.08, bump=0.8, sub=0.5, grit=2.0)
        for beat in (0, 2.5) if bar % 2 == 0 else (0, 1.5, 2.5):
            s.add("heart", i.kick(0.9, 105, 42, 0.17, 1.6, 0.05), at + beat, 0 if beat == 0 else -4, tight=True)
        for k in range(8):
            s.add("tick", i.wood(0.5, 2400 if k % 2 else 3000, 0.007), at + k * 0.5, -4 * (k % 2), 0.4)
        if bar % 4 == 2:
            s.add("tick", i.clank(143, 0.7, 0.5, 1), at + 3, 5, -0.5)
        # drive
        pattern = "x..x..x...x..o.." if bar % 4 != 3 else "x..x..x...x.xoxx"
        for beat, accent in steps("x..........o...." if half else pattern):
            s.add("kick", i.kick(1.0, 175, 50, 0.15, 3.0, 1.0), at + beat, accent * 0.5, tight=True)
            kicks.append(at + beat)
        for beat in (2,) if half else (1, 3):
            s.add("snare", i.snare(1.0, 176, 0.12, bar % 3, gate=0.17), at + beat, 0, tight=True)
            s.add("snare", i.clank(262, 0.8, 0.09, int(beat), 13, 2.8), at + beat, -4, tight=True)
        if not half:
            for k in range(16):
                s.add("hats", i.hat((0.6, 0.25, 0.45, 0.3)[k % 4], 0.018 if (k + bar) % 8 != 6 else 0.08, k % 4), at + k * 0.25, 0, 0.3)
            for k in range(16):
                if (k * 5 + bar) % 16 < 5:
                    s.add("scrap", i.clank(610 + 140 * (k % 5), 0.5, 0.035, k % 6, 7, 2.2), at + k * 0.25, -3 * (k % 2), -0.6)
        for beat, length, step in ((0, 0.65, 0), (0.75, 0.6, 0), (1.5, 0.4, 0), (2.25, 0.2, 0), (2.5, 0.65, 0), (3.25, 0.2, 12 if bar % 2 else 1), (3.5, 0.4, 0)):
            s.add("growl", i.reese(root + step, length * s.beat, s.rng, ((0, 1500), (0.09, 480), (0.4, 700)), 4.0, 0.004), at + beat, 0)
        if bar % 8 == 7:
            for k in range(8):
                s.add("snare", i.tom((50, 50, 47, 47, 43, 43, 38, 38)[k], 0.9, 0.16), at + 2 + k * 0.25, -1, 0.6 - 0.16 * k)
        if bar % 8 == 0:
            s.add("hats", i.crash(0.8, 0.8, bar % 3), at, 6, -0.3)
        # edge
        run = [chord[1], chord[2], chord[3], chord[2] + 12, chord[4], chord[3], chord[2], chord[3] + 12]
        for k in range(16):
            s.play("arp", i.bass, run[(k * 3 + bar) % 8] + 12, at + k * 0.25, 0.13, (0, -5, -2, -5)[k % 4], vel=0.75, bright=3200, fall=0.06, bump=1.2, sub=0.0, shape="square", pan=0.6 * np.sin(k * 2.1 + bar))
        if bar % 2 == 0 or bar >= 24:
            for beat, length in ((0, 0.45), (0.75, 0.3)) if bar % 4 == 0 else ((0, 1.6),):
                for n in chord[1:4]:
                    s.add("stabs", i.brass(n, length * s.beat, s.rng, 0.95, 0.025, 0.12), at + beat, 0, (n % 5 - 2) * 0.25)
        for n in chord[2:4]:
            s.add("voices", i.choir(n, 4 * s.beat, s.rng, "ah", "eh", 0.12, 0.35, 0.04), at, 0, (n % 5 - 2) * 0.3)
    blade = dict(shape="saw", glide=0.035, vibrato=22, bright=5200, release=0.2)
    call = s.motif(76) + [(8, 0.75, 77), (8.75, 0.75, 76), (9.5, 0.5, 72), (10, 1.8, 77), (12, 1, 76), (13, 1, 72), (14, 1.8, 71)]
    phrase(s, "lead", call, 32, vel=0.85, **blade)
    phrase(s, "lead", [(16, 1.5, 79), (17.5, 0.5, 78), (18, 1, 76), (19, 1, 71), (20, 3, 74), (24, 1.5, 77), (25.5, 0.5, 81), (26, 2, 79), (28, 3.4, 75)], 32, vel=0.85, **blade)
    phrase(s, "lead", s.motif(76) + [(8, 1, 81), (9, 1, 77), (10, 1, 72), (11, 1, 71), (12, 3.4, 76), (16, 1.5, 79), (17.5, 0.5, 76), (18, 2, 72), (20, 1.5, 74), (21.5, 0.5, 71), (22, 2, 67), (24, 1, 69), (25, 1, 72), (26, 1, 77), (27, 1, 76), (28, 3.4, 75)], 96, vel=0.9, **blade)
    s.pump(["growl", "arp", "voices"], kicks, 0.5, 0.1)
    s.reverb("snare", 0.8, 0.16, 250, 6500)
    s.reverb("tick", 1.4, 0.3)
    s.reverb("stabs", 1.2, 0.22)
    s.reverb("voices", 2.4, 0.4)
    s.echo("lead", 0.75, 0.38, 0.32)
    s.echo("arp", 0.75, 0.4, 0.35, 4500, 600)
    s.reverb("lead", 1.6, 0.2)
    pulse = s.mix({"throb": -21, "heart": -23, "tick": -31})
    drive = s.mix({"kick": -21, "snare": -21.5, "hats": -31, "scrap": -29, "growl": -21})
    edge = s.mix({"arp": -27, "stabs": -23, "voices": -26, "lead": -21})
    return stack({"pulse": master(pulse, -20, -5, tone=(("floor", 60, -5), ("bell", 700, 4, 1.0))), "drive": master(drive, -18.5, -4, tone=(("floor", 55, -4), ("bell", 420, 3, 1.0))), "edge": master(edge, -20.5, -6)})


@track("boss")
def boss() -> Stems:
    """D minor at 144. The register reads names; the second stem is the register losing its place."""
    s = Score(144, 144, 211, loose=0.0025)
    Dm, Bb, Gm, A, Ebm, F, Cs = [26, 50, 57, 62, 65], [34, 50, 58, 62, 65], [31, 50, 55, 58, 62], [33, 49, 57, 61, 64], [27, 51, 58, 63, 66], [29, 53, 57, 60, 65], [25, 49, 55, 58, 64]
    form = [Dm, Dm, Bb, Bb, Gm, Gm, A, A] + [Dm, F, Bb, Gm, Dm, Ebm, A, A] + [Ebm, Ebm, Dm, Dm, Ebm, Ebm, Cs, A] + [Dm, F, Bb, Gm, Ebm, Dm, Cs, A] + [Dm, Ebm, Dm, A]
    kicks = []
    for bar, chord in enumerate(form):
        at, still = bar * 4, 16 <= bar < 20
        root = chord[0]
        for k, on in enumerate("x.x.xx.x.x.xx.x." if bar % 2 == 0 else "x.xx.x.xx.x.xxxx"):
            if on == "x" and not still:
                s.play("bass", i.bass, root + 12 + (12 if k in (5, 11) else 0), at + k * 0.25, 0.2, 0 if k % 4 == 0 else -3, vel=0.85, bright=1000, fall=0.08, bump=0.9, sub=0.7, grit=3.4)
        if still:
            s.add("bass", i.reese(root + 12, 4 * s.beat, s.rng, ((0, 200), (1.6, 900)), 2.6, 0.2), at, 4)
        for beat, accent in steps("x...............") if still else steps("x.x...x.x.x...x." if bar % 2 == 0 else "x.x...x.x..x..xx"):
            s.add("kick", i.kick(1.0, 180, 48, 0.17, 3.4, 1.0), at + beat, accent, tight=True)
            kicks.append(at + beat)
        for beat in () if still else (1, 3):
            s.add("snare", i.snare(1.0, 168, 0.15, bar % 3, gate=0.2), at + beat, 0, tight=True)
        for beat, note in ((0, 38), (0.75, 38), (1.5, 41), (2.25, 38), (3, 43), (3.5, 41)):
            s.add("taiko", i.tom(note - 5, 0.95, 0.34), at + beat, 0 if beat == 0 else -4, (note - 40) * 0.14)
        for k in range(8):
            s.add("strings", i.strings(chord[1 + (k % 2)] + (12 if k % 4 == 3 else 0), 0.36 * s.beat, s.rng, 0.85, 0.018, 0.09), at + k * 0.5, 0 if k % 4 == 0 else -3, -0.35)
        for n in chord[1:]:
            s.add("low brass", i.brass(n - (12 if n > 60 else 0), (3.4 if bar % 2 else 1.6) * s.beat, s.rng, 0.9, 0.04, 0.25), at, 0, (n % 5 - 2) * 0.25)
        if bar % 4 == 0:
            s.add("snare", i.crash(0.9, 1.1, bar % 3), at, -5, 0.3)
        # rage
        for k in range(16):
            s.add("saws", i.bass(chord[1 + (k * 3 + bar) % 4] + 24, 0.09, 0.9, 5200, 0.05, 1.4, "square", 0.0, 2.4), at + k * 0.25, (0, -5, -2, -4)[k % 4], 0.7 * np.sin(k * 1.7))
            s.add("rush", i.hat((0.7, 0.35, 0.55, 0.4)[k % 4], 0.016, k % 4), at + k * 0.25, 0, -0.35)
        for beat in (0.5, 1.5, 2.5, 3.5):
            s.add("rush", i.clank(330 + 60 * (bar % 3), 0.7, 0.06, int(beat), 10, 2.8), at + beat, 3, 0.5)
        for n in chord[2:]:
            s.add("choir", i.choir(n + (12 if n < 58 else 0), 4 * s.beat, s.rng, "ah" if bar % 2 == 0 else "eh", "oo", 0.07, 0.3, 0.06), at, 0, (n % 5 - 2) * 0.3)
    theme = s.motif(62) + [(8, 1, 65), (9, 1, 64), (10, 1, 62), (11, 1, 58), (12, 3.5, 62), (16, 1.5, 67), (17.5, 0.5, 74), (18, 1, 70), (19, 1, 69), (20, 3.5, 67), (24, 1.5, 69), (25.5, 0.5, 73), (26, 2, 76), (28, 3.6, 73)]
    for start in (32, 96):
        for b, n, p in theme:
            s.add("horns", i.brass(p, n * s.beat, s.rng, 1.0, 0.04, 0.2), start + b, 0, 0.2)
            s.add("horns", i.brass(p - 12, n * s.beat, s.rng, 0.95, 0.04, 0.2), start + b, -2, -0.2)
    for b, n, p in [(b * 2, n * 2, p) for b, n, p in s.motif(63)]:
        s.add("horns", i.strings(p + 12, n * s.beat, s.rng, 0.9, 0.2, 0.6), 64 + b, 3)
    phrase(s, "scream", [(b, n, p + 12) for b, n, p in theme], 32, vel=0.8, shape="saw", glide=0.03, vibrato=30, bright=6000, release=0.2)
    phrase(s, "scream", [(b, n, p + 24 if p < 70 else p + 12) for b, n, p in theme], 96, vel=0.85, shape="saw", glide=0.03, vibrato=30, bright=6000, release=0.2)
    phrase(s, "scream", [(0, 2, 82), (2, 2, 79), (4, 4, 75), (8, 2, 81), (10, 2, 77), (12, 4, 74), (16, 2, 82), (18, 2, 78), (20, 4, 75), (24, 2, 79), (26, 2, 76), (28, 3.5, 73)], 64, vel=0.7, shape="saw", glide=0.05, vibrato=30, bright=4200, release=0.3)
    s.pump(["bass", "low brass", "choir", "saws"], kicks, 0.42, 0.09)
    for name, seconds, wet in (("snare", 1.0, 0.2), ("taiko", 1.6, 0.3), ("strings", 1.4, 0.25), ("low brass", 1.6, 0.25), ("horns", 1.9, 0.3), ("choir", 2.8, 0.45), ("scream", 1.8, 0.25)):
        s.reverb(name, seconds, wet)
    s.echo("scream", 0.75, 0.4, 0.3)
    base = s.mix({"bass": -22, "kick": -21.5, "snare": -22, "taiko": -23.5, "strings": -25, "low brass": -24, "horns": -21})
    rage = s.mix({"saws": -26, "rush": -28, "choir": -22, "scream": -22})
    return stack({"base": master(base, -17, -3, tone=(("floor", 80, -3), ("bell", 400, 1.5, 1.0))), "rage": master(rage, -19.5, -5)})
