"""Short beds for minigame rounds: one idea each, under a minute, loop-proof.

They keep the job each old track had (chase, puzzle, balance, march) but are
played in the night-shift versions of those rooms.
"""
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


def finish(s: Score, levels: dict[str, float], lufs: float = -19, low: float = 0, air: float = 2) -> Stems:
    """`low` and `air` in dB: the last tilt after hearing the balance as numbers."""
    return {"main": master(s.mix(levels), lufs, tone=(("floor", 85, low), ("shelf", 2600, air)))}


@track("shift")
def shift() -> Stems:
    """Shared bed: a counter, a bass and the vending machine's compressor. F minor, 110."""
    s = Score(110, 80, 300, swing=0.2, swing_unit=0.25)
    form = [[29, 56, 60, 63], [29, 56, 60, 65], [25, 56, 60, 65], [27, 55, 58, 65], [29, 56, 60, 63], [32, 55, 60, 63], [34, 56, 61, 65], [36, 55, 58, 64]] * 2 + [[25, 56, 60, 65], [27, 55, 58, 63], [29, 56, 60, 63], [36, 55, 58, 64]]
    for bar, chord in enumerate(form):
        at = bar * 4
        for beat, accent in steps("x..o..x...o....."):
            s.add("kit", i.kick(0.8, 120, 50, 0.12, 1.8, 0.3), at + beat, accent)
        for beat in (1, 3):
            s.add("kit", i.snare(0.55, 230, 0.05, bar % 2), at + beat, -3)
        for k in range(16):
            s.add("tick", i.wood((0.6, 0.3, 0.45, 0.3)[k % 4], 2500 - 300 * (k % 4 == 0), 0.007), at + k * 0.25, 0, 0.35)
        for beat, length, step in ((0, 0.6, 0), (0.75, 0.3, 0), (1.5, 0.4, 7), (2.5, 0.6, 0), (3.25, 0.4, 10)):
            s.play("bass", i.bass, chord[0] + 12 + step, at + beat, length, vel=0.7, bright=520, bump=0.6)
        for beat in (0.5, 2.25):
            s.play("keys", i.electric, chord[1:], at + beat, 0.5, vel=0.5)
    melody(s, "tune", lambda n, sec, vel: i.vibes(n, vel), s.motif(77) + [(10, 1, 72), (11, 1, 75), (12, 3, 73)], 16, vel=0.6)
    melody(s, "tune", lambda n, sec, vel: i.vibes(n, vel), [(0, 1, 77), (1.5, 0.5, 80), (2, 2, 79), (6, 0.5, 75), (6.5, 1.5, 77)] + [(b + 8, n, p) for b, n, p in s.motif(77)], 48, vel=0.6)
    s.echo("keys", 0.75, 0.35, 0.3); s.reverb("tune", 1.6, 0.35); s.reverb("kit", 0.7, 0.12)
    return finish(s, {"kit": -21, "tick": -32, "bass": -22, "keys": -26, "tune": -23}, low=-3, air=5)


@track("game-001")
def courier() -> Stems:
    """Balloon delivery: a courier who is late. Brushed breakbeat and one plucked line, C minor, 124."""
    s = Score(124, 80, 301, swing=0.15, swing_unit=0.25)
    form = [[36, 60, 63, 67, 70], [32, 60, 63, 68, 72], [29, 60, 65, 68, 72], [31, 59, 62, 65, 71]] * 5
    for bar, chord in enumerate(form):
        at = bar * 4
        for beat, accent in steps("x.-.o..-x.x.o--." ):
            s.add("kit", i.kick(0.8, 130, 54, 0.1, 1.6, 0.4) if accent == 0 else i.brush(0.8, 0.06, 1400, 8500, 0.002, bar % 3) if accent == -5 else i.brush(0.5, 0.03, 3000, 9000, 0.002), at + beat, accent * 0.4)
        for k in range(8):
            s.play("string", i.pluck, chord[(1, 3, 2, 4, 3, 1, 4, 2)[k]], at + k * 0.5, 0.5, 0 if k % 4 == 0 else -3, vel=0.6, tone=0.7, pan=0.4 * (-1) ** k)
        for beat, length, step in ((0, 0.9, 0), (1.5, 0.4, 0), (2, 0.9, 7), (3.5, 0.4, 5)):
            s.play("bass", i.pluck, chord[0] + (12 if chord[0] < 33 else 0) + step, at + beat, length, vel=0.8, tone=0.2)
    phrase(s, "reed", s.motif(72) + [(8, 1, 77), (9, 1, 75), (10, 2, 72), (12, 3, 74)], 16, shape="triangle", bright=2600, vibrato=18, breath=0.12)
    phrase(s, "reed", [(0, 1.5, 79), (1.5, 0.5, 77), (2, 2, 75), (4, 1.5, 80), (5.5, 0.5, 79), (6, 2, 75), (8, 1, 77), (9, 1, 75), (10, 1, 72), (11, 1, 68), (12, 3.4, 71)], 48, shape="triangle", bright=2600, vibrato=18, breath=0.12)
    s.reverb("string", 1.2, 0.2); s.reverb("reed", 1.8, 0.3); s.reverb("kit", 0.6, 0.12)
    return finish(s, {"kit": -23, "string": -24, "bass": -22, "reed": -23})


@track("game-002")
def kite() -> Stems:
    """Kite rings: bamboo breath over a slack string, E minor pentatonic, 92."""
    s = Score(92, 64, 302, loose=0.012)
    form = [[40, 52, 59, 64, 67], [36, 52, 55, 60, 67], [33, 52, 57, 64, 67], [35, 54, 59, 62, 66]] * 4
    pads(s, "pad", form, 4, bright=900, dark=260, attack=1.2, release=1.6, shape="triangle")
    for bar, chord in enumerate(form):
        at = bar * 4
        for beat, tone in ((0, 1), (0.5, 3), (1.5, 4), (2, 2), (3, 3), (3.25, 4), (3.5, 3)):
            s.play("koto", i.pluck, chord[tone] + 12 * (tone > 2), at + beat, 1.6, 0 if beat == 0 else -3, vel=0.7, tone=0.9, pan=-0.3)
        s.play("bass", i.pluck, chord[0], at, 3.6, vel=0.8, tone=0.2)
        for beat, note, g in ((0, 36, 0), (2.5, 41, -5), (3.25, 43, -8)):
            s.add("drum", i.tom(note, 0.7, 0.3), at + beat, g)
        s.add("drum", i.wood(0.5, 1250), at + 1, -8, 0.4)
    air = dict(shape="whistle", glide=0.09, vibrato=38, breath=0.35, release=0.4)
    phrase(s, "bamboo", s.motif(76) + [(8, 2, 79), (10, 1, 76), (11, 1, 74), (12, 3.5, 71)], 8, vel=0.75, **air)
    phrase(s, "bamboo", [(0, 1, 71), (1, 3, 76), (4, 1, 74), (5, 1, 71), (6, 2, 67), (8, 1.5, 69), (9.5, 0.5, 71), (10, 2, 74), (12, 3.5, 78)] + [(b + 16, n, p) for b, n, p in s.motif(76)], 32, vel=0.75, **air)
    s.reverb("bamboo", 3.2, 0.5, 350, 6500); s.reverb("koto", 1.8, 0.3); s.reverb("drum", 2.0, 0.3, 80, 3000)
    return finish(s, {"pad": -29, "koto": -23, "bass": -25, "drum": -25, "bamboo": -22}, air=3)


@track("game-003")
def fountain() -> Stems:
    """Fountain timing: tuned pipes on a straight grid so the beat is easy to feel. D minor, 108."""
    s = Score(108, 64, 303, loose=0.002)
    form = [[38, 62, 65, 69, 72], [38, 62, 67, 70, 74], [34, 62, 65, 70, 74], [36, 60, 64, 67, 72]] * 4
    for bar, chord in enumerate(form):
        at = bar * 4
        for k in range(16):
            if (k * 3) % 8 < 5:
                x = i.clank(d.midi(chord[1 + k % 4]), 0.0001, 0.05) * 0 + d.modal(0.5, [(d.midi(chord[1 + (k * 3) % 4]), 0.1, 1), (d.midi(chord[1 + (k * 3) % 4]) * 3.93, 0.03, 0.3), (d.midi(chord[1 + (k * 3) % 4]) * 9.2, 0.012, 0.12)], s.rng)[:d.frames(0.25)]
                s.add("pipes", d.fade(x, 0.0004, 0.05), at + k * 0.25, 0 if k % 4 == 0 else -4, 0.5 * np.sin(k * 2))
        for beat in range(4):
            s.add("kit", i.kick(0.9, 125, 50, 0.13, 1.8, 0.4), at + beat, 0 if beat % 2 == 0 else -5, tight=True)
            s.add("kit", i.hat(0.5, 0.03, beat), at + beat + 0.5, -6, 0.3, tight=True)
        s.add("kit", i.snare(0.6, 240, 0.06), at + 2, -2, tight=True)
        for beat, step in ((0, 0), (1.5, 0), (2, 12), (3.5, 7)):
            s.play("bass", i.bass, chord[0] + step, at + beat, 0.4, vel=0.7, bright=600, bump=0.8)
        # Water answers on the last beat of every other bar.
        if bar % 2:
            for k in range(4):
                s.add("drops", d.osc(d.curve(0.08, [(0, 700 + 160 * k), (0.08, 1500 + 260 * k)], True), 0.08) * d.decay(0.08, 0.025, 0.003), at + 3 + k * 0.25, -k, 0.5 - 0.3 * k)
    melody(s, "bell", lambda n, sec, vel: i.bell(n, vel, 3.98, 1.2, 1.0), s.motif(74), 16, vel=0.6)
    melody(s, "bell", lambda n, sec, vel: i.bell(n, vel, 3.98, 1.2, 1.0), s.motif(74) + [(9, 1, 70), (10, 2, 69), (12, 3, 67)], 40, vel=0.6)
    s.echo("drops", 0.75, 0.4, 0.4); s.reverb("pipes", 1.0, 0.18); s.reverb("bell", 2.0, 0.35)
    return finish(s, {"pipes": -23, "kit": -21.5, "bass": -23, "drops": -31, "bell": -24}, low=-3, air=8)


@track("game-004")
def crowd() -> Stems:
    """Crowd traffic: boots, a whistle and orders from the balcony. G minor march, 116."""
    s = Score(116, 64, 304, loose=0.006)
    form = [[31, 55, 58, 62], [31, 55, 58, 62], [27, 55, 58, 63], [26, 54, 57, 62], [36, 55, 60, 63], [31, 55, 58, 62], [33, 57, 60, 63], [26, 54, 57, 60]] * 2
    for bar, chord in enumerate(form):
        at = bar * 4
        for beat in range(4):
            boots = d.lowpass(sum(np.roll(i.brush(0.5, 0.03, 200, 2600, 0.002, k), k * 260) for k in range(4)), 2200)
            s.add("boots", boots, at + beat, 0 if beat % 2 == 0 else -2, 0.2 * (-1) ** beat)
        for beat, accent in steps("x..oo.x.x.oox.oo"):
            s.add("snare", i.snare(0.6, 205, 0.07, bar % 3), at + beat, accent - 1, 0.25)
        for beat, step in ((0, 0), (1, 7), (2, 0), (3, 7)):
            s.play("tuba", i.bass, chord[0] + (12 if chord[0] < 30 else 0) + step - (12 if step and chord[0] > 32 else 0), at + beat, 0.5, vel=0.8, bright=420, shape="triangle", sub=0.6)
        for beat in (1.5, 3.5):
            for n in chord[1:]:
                s.add("horn", i.brass(n, 0.25 * s.beat, s.rng, 0.6, 0.02, 0.08), at + beat, -4, (n % 3 - 1) * 0.3)
        if bar % 8 == 7:
            pea = i.wave("sine", 2350 + 120 * np.sign(np.sin(d.TAU * 34 * d.clock(0.5)))) * d.adsr(0.5, 0.02, 1, 0.9, 0.05)
            s.add("whistle", pea, at + 3, 0, 0.5)
    for b, n, p in s.motif(67) + [(8, 1, 72), (9, 0.5, 70), (9.5, 0.5, 72), (10, 1, 75), (11, 1, 72), (12, 1, 70), (13, 1, 69), (14, 2, 67)]:
        s.add("horn", i.brass(p, n * s.beat * 0.9, s.rng, 0.85), 16 + b, 2)
        s.add("horn", i.brass(p + (0 if b < 8 else -12), n * s.beat * 0.9, s.rng, 0.85), 48 + b, 2)
    s.reverb("snare", 1.0, 0.2); s.reverb("horn", 1.5, 0.28); s.reverb("whistle", 2.0, 0.6); s.reverb("boots", 0.9, 0.2)
    return finish(s, {"boots": -25, "snare": -25, "tuba": -22, "horn": -21.5, "whistle": -36}, low=-3)


@track("game-005")
def hat() -> Stems:
    """Hat rescue: a chase on squeezebox and plucked strings, A harmonic minor, 144."""
    s = Score(144, 96, 305, swing=0.25, swing_unit=0.5)
    form = [[33, 57, 60, 64], [33, 57, 60, 64], [28, 56, 59, 62], [28, 56, 59, 64], [26, 57, 62, 65], [33, 57, 60, 64], [28, 56, 59, 62], [33, 57, 60, 64]] * 3
    for bar, chord in enumerate(form):
        at = bar * 4
        for beat in (0, 2):
            s.play("bass", i.pluck, chord[0] + (12 if chord[0] < 30 else 0) + (0 if beat == 0 else 7 if chord[0] < 33 else -5), at + beat, 0.8, vel=0.9, tone=0.25)
        for beat in (1, 3):
            s.play("chop", i.pluck, chord[1:], at + beat, 0.2, vel=0.8, tone=0.9, strum=0.02, pan=0.35)
            s.add("kit", i.brush(0.6, 0.04, 1800, 9000, 0.002, bar % 3), at + beat, -4)
        for k in range(8):
            s.add("kit", i.wood(0.4 if k % 2 == 0 else 0.25, 1500, 0.012), at + k * 0.5, -8, -0.4)
        s.add("kit", i.kick(0.6, 110, 52, 0.09, 1.3, 0.2), at, -3)
    squeeze = lambda n, sec, vel: i.reed(n, sec * 0.9, s.rng, vel, 15)
    first = s.motif(69) + [(8, 0.5, 71), (8.5, 0.5, 74), (9, 0.5, 71), (9.5, 0.5, 68), (10, 1, 71), (11, 1, 74), (12, 0.5, 72), (12.5, 0.5, 71), (13, 0.5, 72), (13.5, 0.5, 76), (14, 1.8, 69), (16, 1, 77), (17, 0.5, 76), (17.5, 0.5, 74), (18, 1, 77), (19, 1, 74), (20, 1, 76), (21, 0.5, 74), (21.5, 0.5, 72), (22, 1, 76), (23, 1, 72), (24, 0.5, 71), (24.5, 0.5, 72), (25, 0.5, 74), (25.5, 0.5, 71), (26, 1, 68), (27, 1, 64), (28, 3, 69)]
    melody(s, "reed", squeeze, first, 0, vel=0.7)
    for k in range(32):
        c = form[8 + k // 4]
        s.play("chop", i.pluck, c[1 + (k * 2) % 3] + 12, 32 + k, 0.4, -2, vel=0.7, tone=0.8)
        s.play("chop", i.pluck, c[1 + (k * 2 + 1) % 3] + 12, 32 + k + 0.5, 0.4, -5, vel=0.6, tone=0.8)
    melody(s, "reed", squeeze, [(b, n, p - 12) for b, n, p in first if b < 8 or b >= 24], 32, vel=0.5, pan=-0.3)
    melody(s, "reed", squeeze, first, 64, vel=0.75)
    s.reverb("reed", 1.0, 0.18); s.reverb("chop", 0.9, 0.15); s.reverb("kit", 0.7, 0.14)
    return finish(s, {"bass": -22, "chop": -25, "kit": -26, "reed": -21.5})


@track("game-007")
def pipes() -> Stems:
    """Flower pipes: thinking music. Tine piano, slow drip, room to be stuck in. B flat minor, 72."""
    s = Score(72, 48, 307, loose=0.015)
    form = [[34, 56, 61, 65, 72], [30, 56, 61, 65, 70], [39, 54, 61, 66, 70], [32, 54, 58, 63, 66], [34, 56, 61, 65, 72], [37, 56, 60, 65, 68], [30, 53, 58, 61, 68], [32, 54, 58, 63, 66], [39, 54, 61, 65, 70], [29, 57, 60, 63, 66], [34, 56, 61, 65, 72], [34, 55, 60, 65, 68]]
    pads(s, "pad", form, 4, bright=700, dark=230, attack=1.5, release=2.2)
    for bar, chord in enumerate(form):
        at = bar * 4
        s.play("keys", i.electric, chord[1:], at + 0.02, 3.4, vel=0.35, strum=0.03)
        for beat, tone in ((1.5, 3), (2, 4), (3, 2)):
            s.play("keys", i.electric, chord[tone] + 12, at + beat, 1.5, -5, 0.3, vel=0.4)
        s.play("bass", i.bass, chord[0] + (12 if chord[0] < 33 else 0), at, 3.0, vel=0.45, bright=240, bump=0.1, shape="triangle", sub=0.8)
        for beat, hz in ((0.75, 900), (2.6, 1130), (3.4, 760))[: 2 + bar % 2]:
            s.add("drip", d.osc(d.curve(0.07, [(0, hz), (0.07, hz * 1.9)], True), 0.07) * d.decay(0.07, 0.018, 0.002), at + beat, -3, 0.5 * np.sin(beat * 7))
        s.add("drip", i.brush(0.25, 0.05, 2500, 8000, 0.02), at + 2, -6)
    melody(s, "bell", lambda n, sec, vel: i.bell(n, vel, 2.01, 1.6, 0.8), s.motif(70), 8, vel=0.5)
    melody(s, "bell", lambda n, sec, vel: i.bell(n, vel, 2.01, 1.6, 0.8), s.motif(70) + [(9, 1, 65), (10, 3, 68)], 32, vel=0.5)
    s.chorus("keys", 2.0, 0.4); s.echo("drip", 1.5, 0.55, 0.6, 4000); s.reverb("drip", 3.0, 0.5); s.reverb("keys", 1.8, 0.25); s.reverb("bell", 3.0, 0.45)
    return finish(s, {"pad": -28, "keys": -22, "bass": -26, "drip": -32, "bell": -25}, -20, air=9)


@track("game-008")
def balance() -> Stems:
    """Sign balance: three beats, always leaning. C sharp minor, 90."""
    s = Score(90, 60, 308, loose=0.009)
    form = [[37, 56, 61, 64], [36, 56, 60, 63], [33, 57, 61, 64], [32, 56, 60, 66]] * 5
    for bar, chord in enumerate(form):
        at = bar * 3
        s.play("cello", i.pluck, chord[0], at, 1.8, vel=0.8, tone=0.3)
        for beat in (1, 2):
            s.play("pizz", i.pluck, chord[1:], at + beat + 0.06 * (beat == 2), 0.25, 0 if beat == 1 else -4, vel=0.6, tone=0.6, strum=0.015, pan=-0.25)
        for k in range(6):
            s.add("clock", i.wood(0.5 if k % 2 == 0 else 0.3, 1800 if k % 2 == 0 else 1400, 0.012), at + k * 0.5, 0, 0.5 - (k % 2))
        # The sign creaks as it swings back.
        if bar % 2:
            creak = d.fm(d.curve(0.7, [(0, 310), (0.35, 390), (0.7, 290)], True), 0.247, 5.0, 0.7) * d.adsr(0.7, 0.15, 1, 0.8, 0.3)
            s.add("creak", d.bandpass(creak, 500, 3600), at + 1.4, 0, 0.6 * (-1) ** (bar // 2))
    phrase(s, "clar", [(b * 0.75, n * 0.75, p) for b, n, p in s.motif(61)] + [(6, 2, 60), (8, 1, 63), (9, 3, 61), (12, 2, 64), (14, 1, 63), (15, 2, 61), (17, 1, 57), (18, 2, 56), (20, 1, 60), (21, 3, 61)], 12, shape="square", bright=1300, vibrato=10, breath=0.08, glide=0.03)
    phrase(s, "clar", [(0, 2, 68), (2, 1, 64), (3, 3, 63), (6, 2, 60), (8, 1, 63), (9, 3, 61), (12, 3, 63)], 40, shape="square", bright=1300, vibrato=10, breath=0.08, glide=0.03)
    s.reverb("clar", 1.8, 0.3); s.reverb("pizz", 1.2, 0.2); s.reverb("creak", 1.8, 0.4); s.reverb("clock", 1.2, 0.25)
    return finish(s, {"cello": -22, "pizz": -25, "clock": -31, "creak": -34, "clar": -22}, -20)


@track("game-009")
def shadow() -> Stems:
    """Shadow alignment: footsteps in an alley, upright bass, a lamp that hums in tune. D minor, 78."""
    s = Score(78, 48, 309, swing=0.45, swing_unit=0.25, loose=0.01)
    form = [[38, 53, 57, 60, 64], [38, 53, 57, 60, 65], [34, 53, 57, 62, 64], [33, 52, 55, 61, 65]] * 3
    for bar, chord in enumerate(form):
        at = bar * 4
        for beat, accent in steps("x.....-.o.x....-"):
            s.add("kit", i.kick(0.9, 110, 46, 0.18, 1.8, 0.3), at + beat, accent)
        for beat in (1, 3):
            s.add("kit", i.snare(0.7, 165, 0.09, bar % 2), at + beat, -1)
        for k in range(8):
            s.add("kit", i.hat(0.5 if k % 2 == 0 else 0.3, 0.03, k % 4, 5500), at + k * 0.5, -9, 0.3)
        for beat, length, step in ((0, 1.3, 0), (1.75, 0.2, -2), (2, 0.9, 0), (3, 0.4, 7), (3.5, 0.4, 5 if bar % 2 else 3)):
            s.play("bass", i.pluck, chord[0] + step, at + beat, length, vel=0.85, tone=0.18)
        s.play("keys", i.electric, chord[1:], at + 0.5, 0.35, vel=0.55)
        s.play("keys", i.electric, chord[1:], at + 2.75, 1.0, -3, vel=0.45)
    phrase(s, "mute", s.motif(69) + [(8, 1, 67), (9, 1, 65), (10, 2, 64), (12, 3.5, 62)], 8, shape="pulse", bright=1700, vibrato=24, breath=0.1, glide=0.04, vel=0.7)
    phrase(s, "mute", [(0, 1.5, 73), (1.5, 0.5, 76), (2, 1.5, 69), (3.5, 0.5, 70), (4, 3, 69), (8, 1.5, 65), (9.5, 0.5, 67), (10, 2, 64), (12, 3, 61)], 28, shape="pulse", bright=1700, vibrato=24, breath=0.1, glide=0.04, vel=0.7)
    s.eq("mute", ("bell", 1500, 6, 0.4), ("high", 350)); s.echo("mute", 1.5, 0.35, 0.3); s.reverb("mute", 2.6, 0.4); s.reverb("kit", 1.0, 0.2); s.echo("keys", 0.75, 0.4, 0.3)
    s.buses["dust"] = np.where(s.rng.random((s.n, 2)) > 0.99985, s.rng.uniform(-1, 1, (s.n, 2)), 0) + s.rng.standard_normal((s.n, 2)) * 0.004
    s.eq("dust", ("high", 900), ("low", 6000))
    return finish(s, {"kit": -22, "bass": -21.5, "keys": -26, "mute": -23, "dust": -42})


@track("game-010")
def bubble() -> Stems:
    """Bubble photo: a toy keyboard with a dying battery, six-eight, E flat, 96 to the dotted beat."""
    s = Score(144, 72, 310, loose=0.007)
    form = [[39, 58, 63, 67, 70], [36, 58, 60, 63, 67], [32, 56, 60, 63, 67], [34, 56, 58, 62, 65]] * 6
    for bar, chord in enumerate(form):
        at = bar * 3
        for k in range(6):
            s.play("toy", i.bass, chord[(1, 3, 4, 2, 4, 3)[k]] + 12, at + k * 0.5, 0.3, 0 if k % 3 == 0 else -4, vel=0.55, bright=1500, fall=0.12, bump=0.6, sub=0.0, shape="square", pan=0.35 * (-1) ** k, grit=1.1)
        s.play("bass", i.bass, chord[0], at, 1.2, vel=0.6, bright=380, shape="triangle", sub=0.7)
        s.play("bass", i.bass, chord[0] + 7, at + 1.5, 1.0, -3, vel=0.6, bright=380, shape="triangle", sub=0.7)
        s.add("kit", i.kick(0.7, 120, 54, 0.1, 1.3, 0.2), at)
        s.add("kit", i.snare(0.4, 260, 0.05), at + 1.5, -3)
        for k in (1, 2, 4, 5):
            s.add("kit", i.hat(0.3, 0.02, k % 4), at + k * 0.5, -6, 0.3)
        if bar % 2 == 0:
            low = 300 + 60 * (bar % 5)
            s.add("pop", d.osc(d.curve(0.4, [(0, low), (0.4, low * 2.6)], True), 0.4) * d.curve(0.4, [(0, 0), (0.33, 1), (0.36, 0), (0.4, 0)]), at + 1, 0, s.rng.uniform(-0.6, 0.6))
            s.add("pop", i.wood(0.8, 2100, 0.008), at + 1 + 0.36 / s.beat, 4)
    tune = [(b * 0.75, n * 0.75, p) for b, n, p in s.motif(75, minor=False)] + [(6, 1.5, 72), (7.5, 0.5, 74), (8, 1, 75), (9, 3, 70)]
    melody(s, "lead", lambda n, sec, vel: i.music_box(n, vel, 0.3), tune, 24, vel=0.7)
    melody(s, "lead", lambda n, sec, vel: i.music_box(n, vel, 0.3), tune + [(12, 1.5, 79), (13.5, 0.5, 77), (14, 1, 75), (15, 3, 72), (18, 1.5, 68), (19.5, 0.5, 72), (20, 1, 70), (21, 3, 74)], 48, vel=0.7)
    s.wobble("toy", 4.5, 0.08); s.wobble("lead", 2.0); s.chorus("toy", 2.6, 0.4); s.reverb("lead", 1.8, 0.35); s.reverb("pop", 1.4, 0.3)
    return finish(s, {"toy": -24, "bass": -23, "kit": -25, "pop": -32, "lead": -22}, low=-4, air=5)


@track("game-011")
def bench() -> Stems:
    """Bench swap: the lobby bossa after midnight, minor, nobody dancing. G minor, 96."""
    s = Score(96, 64, 311, loose=0.009)
    form = [[31, 53, 58, 62, 65], [31, 53, 57, 62, 65], [36, 51, 58, 62, 67], [29, 51, 57, 60, 67], [34, 53, 57, 62, 65], [39, 55, 58, 62, 65], [33, 51, 55, 60, 63], [38, 54, 60, 63, 66]] * 2
    for bar, chord in enumerate(form):
        at = bar * 4
        for beat, length in ((0, 0.8), (1.5, 0.6), (3, 0.8)) if bar % 2 == 0 else ((0.5, 0.8), (2, 0.6), (3.5, 0.4)):
            s.play("nylon", i.pluck, chord[1:], at + beat, length, vel=0.5, tone=0.45, strum=0.018, pan=-0.25)
        root = chord[0] + (12 if chord[0] < 31 else 0)
        for beat, length, step in ((0, 1.3, 0), (1.5, 0.4, 7), (2, 1.3, 7), (3.5, 0.4, 0)):
            s.play("bass", i.pluck, root + (step if root < 37 else step - 12 if step else 0), at + beat, length, vel=0.8, tone=0.18)
        for beat in ((0, 1.5, 3) if bar % 2 == 0 else (1, 2.5)):
            s.add("kit", i.wood(0.5, 1350, 0.018), at + beat, -3, 0.35)
        for k in range(8):
            s.add("kit", i.brush(0.3 if k % 2 == 0 else 0.18, 0.05, 2600, 9000, 0.03, k % 3), at + k * 0.5, -6, -0.3)
    melody(s, "keys", lambda n, sec, vel: i.piano(n, sec, vel, 0.3), s.motif(67) + [(8, 1.5, 70), (9.5, 0.5, 72), (10, 2, 69), (13, 1, 67), (14, 2, 65)], 0, vel=0.5, pan=0.2)
    phrase(s, "flute", s.motif(79) + [(8, 1.5, 82), (9.5, 0.5, 81), (10, 2, 77), (12, 1, 75), (13, 1, 72), (14, 2, 74)], 32, shape="whistle", vibrato=24, breath=0.2)
    melody(s, "keys", lambda n, sec, vel: i.piano(n, sec, vel, 0.3), [(0, 0.5, 74), (0.5, 0.5, 77), (1, 2, 74), (4, 0.5, 70), (4.5, 0.5, 74), (5, 2, 70), (8, 1, 67), (9, 1, 70), (10, 2, 63), (12, 1, 66), (13, 1, 69), (14, 1.5, 72)], 48, vel=0.5, pan=0.2)
    s.reverb("keys", 1.8, 0.28); s.reverb("flute", 2.2, 0.4); s.reverb("nylon", 1.1, 0.16); s.reverb("kit", 0.9, 0.15)
    return finish(s, {"nylon": -24, "bass": -22, "kit": -29, "keys": -22, "flute": -24})
