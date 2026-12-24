"""The eleven districts and the title screen, written bar by bar.

Every cue states the same five notes (motif.py) somewhere, in that place's own
voice. Chords are spelled as MIDI voicings, lowest note first; the first number
of a chord is the bass player's.
"""
from __future__ import annotations

from typing import Callable

import numpy as np

import dsp as d
import instruments as i
from score import Score, master

Stems = dict[str, np.ndarray]
TRACKS: dict[str, Callable[[], Stems]] = {}


def track(name: str) -> Callable:
    def register(write: Callable[[], Stems]) -> Callable[[], Stems]:
        TRACKS[name] = write
        return write
    return register


def pads(s: Score, bus: str, chords: list, each: float, start: float = 0.0, skip: int = 1, overlap: float = 0.3, **voice) -> None:
    """Hold each chord for `each` beats. `skip` leaves that many low notes to the bass."""
    for k, chord in enumerate(chords):
        for n, note in enumerate(chord[skip:]):
            s.add(bus, i.pad(note + s.tune, (each + overlap) * s.beat, s.rng, **voice), start + k * each, -1.5 * n * 0.3, (n - 1.5) * 0.28)


def melody(s: Score, bus: str, voice: Callable, notes: list, start: float = 0.0, gain: float = 0.0, pan: float = 0.0, vel: float = 0.7) -> None:
    """notes: (beat, length, note[, accent dB])."""
    for beat, length, note, *accent in notes:
        s.add(bus, voice(note + s.tune, length * s.beat, vel), start + beat, gain + (accent[0] if accent else 0), pan)


def phrase(s: Score, bus: str, notes: list, start: float, gain: float = 0.0, pan: float = 0.0, vel: float = 0.75, **voice) -> None:
    """A gliding single voice over (beat, length, note)."""
    first = notes[0][0]
    timed = [((at - first) * s.beat, length * s.beat * 0.96, note + s.tune, vel * s.rng.uniform(0.88, 1.0)) for at, length, note, *_ in notes]
    s.add(bus, i.line(timed, timed[-1][0] + timed[-1][1], s.rng, **voice), start + first, gain, pan)


def steps(pattern: str, unit: float = 0.25) -> list[tuple[float, float]]:
    """'x..o' to (beat, accent dB): x strong, o soft, - ghost."""
    return [(k * unit, {"x": 0.0, "o": -5.0, "-": -11.0}[c]) for k, c in enumerate(pattern) if c != "."]


# --- welcome -------------------------------------------------------------------

def felt(note: float, seconds: float, vel: float) -> np.ndarray:
    return i.piano(note, seconds, vel, 0.35)


def box(note: float, seconds: float, vel: float) -> np.ndarray:
    return i.music_box(note, vel)


def nylon(note: float, seconds: float, vel: float) -> np.ndarray:
    return i.pluck(note, seconds, vel, 0.55, 0.996)


def _stroll() -> tuple[Score, dict[str, float]]:
    """Ukulele, upright bass and brushes at walking pace; the call finally gets an answer."""
    s = Score(92, 160, 11, swing=0.45, loose=0.007)
    G, Bm, C, D, Em, A7, Am = [43, 59, 62, 66, 67], [35, 57, 62, 66, 69], [36, 59, 64, 67, 71], [38, 60, 62, 66, 69], [40, 59, 62, 67, 71], [45, 61, 64, 67, 69], [45, 60, 64, 67, 72]
    DC, E7, Cm, GD, GB, Ds, G6 = [36, 57, 62, 66, 69], [40, 59, 62, 64, 68], [36, 60, 63, 67, 69], [38, 59, 62, 67, 71], [35, 59, 62, 67, 71], [38, 57, 62, 64, 67], [43, 59, 62, 64, 67]
    one, two = [G, Bm, C, D, Em, A7, Am, D], [G, Bm, C, D, Em, A7, (Am, D), G6]
    bridge, quiet = [C, DC, Bm, E7, Am, Cm, GD, (A7, D)], [Em, Bm, C, GB, Am, GB, C, Ds]
    form = one + two + bridge + two + quiet
    for bar, spot in enumerate(form):
        at, thin = bar * 4, bar >= 32
        halves = spot if isinstance(spot, tuple) else (spot, spot)
        for beat, up, gain in ((0, 0, 0), (1, 0, -5), (1.5, 1, -7), (2.5, 1, -4), (3, 0, -5), (3.5, 1, -8)):
            chord = halves[beat >= 2][1:]
            if thin and beat not in (0, 2.5): continue
            for k, note in enumerate(chord[::-1] if up else chord):
                s.play("uke", i.pluck, note, at + beat + k * 0.022, 0.75 if beat in (0, 2.5) else 0.32, gain - k * 0.5, -0.3, vel=0.55, tone=0.75, ring=0.99)
        for half, chord in enumerate(halves if halves[0] is not halves[1] else halves[:1]):
            s.play("keys", i.electric, chord[1:], at + half * 2, 3.7 if halves[0] is halves[1] else 1.8, -half, 0.2, strum=0.02, vel=0.34)
        ahead = form[(bar + 1) % len(form)]
        goal = (ahead[0] if isinstance(ahead, tuple) else ahead)[0]
        low, last = halves[0][0], halves[1][0]
        fifth = low + 7 if low < 41 else low - 5
        for beat, length, note, gain in ((0, 1.8, low, 0), (2, 1.3, last if last != low else fifth, -1.5), (3.5, 0.45, goal + (1 if goal < last else -1), -4)):
            if not thin or beat == 0: s.play("bass", i.pluck, note, at + beat, length * (1.8 if thin else 1), gain, vel=0.72, tone=0.22)
        if not thin:
            s.add("kit", i.kick(0.5, 105, 50, 0.1, 1.2, 0.08), at, -4)
            s.add("kit", i.kick(0.4, 105, 50, 0.09, 1.2, 0.05), at + 2.5, -9)
            for beat in (1, 3): s.add("kit", i.brush(0.6, 0.06, 1500, 7500, 0.004, beat), at + beat, -5, 0.15)
        for k in range(8): s.add("kit", i.brush((0.26, 0.16)[k % 2], 0.024, 5200, 11500, 0.014, k % 3), at + k * 0.5, -9 - 3 * thin, 0.4)
    call = s.motif(67, minor=False)[:4] + [(4, 3, 66), (8, 1.5, 76), (9.5, 0.5, 74), (10, 1, 72), (11, 1, 71), (12, 3, 69), (16, 1.5, 71), (17.5, 0.5, 79), (18, 1, 78), (19, 1, 76), (20, 3.2, 73)]
    asks = call + [(24, 1, 72), (25, 0.5, 74), (25.5, 1, 76), (26.5, 0.5, 79), (27, 1, 78), (28, 3, 74)]
    answers = call + [(24, 1, 72), (25, 0.5, 74), (25.5, 1, 76), (26.5, 0.5, 74), (27, 1, 71), (28, 3.4, 67)]
    middle = [(0, 1.5, 76), (1.5, 0.5, 79), (2, 2, 83), (4, 1.5, 81), (5.5, 0.5, 78), (6, 2, 74), (8, 1.5, 74), (9.5, 0.5, 78), (10, 2, 81), (12, 1.5, 80), (13.5, 0.5, 76), (14, 2, 71), (16, 1, 72), (17, 1, 76), (18, 1.5, 79), (19.5, 0.5, 76), (20, 3, 75), (23, 1, 72), (24, 1.5, 74), (25.5, 0.5, 71), (26, 2, 79), (28, 2, 73), (30, 1.6, 72)]
    rest = [(0, 1.5, 71), (1.5, 0.5, 78), (2, 1, 76), (3, 1, 74), (4, 3, 69), (8, 1.5, 67), (9.5, 0.5, 74), (10, 1, 72), (11, 1, 71), (12, 3, 66), (16, 1, 72), (17, 1, 74), (18, 2, 76), (20, 1, 74), (21, 1, 76), (22, 2, 79), (24, 1, 76), (25, 1, 79), (26, 2, 83), (28, 3.6, 81)]
    melody(s, "tune", felt, asks, 0, vel=0.6, pan=0.08)
    melody(s, "tune", felt, answers, 32, vel=0.66, pan=0.08)
    melody(s, "glint", box, [(b, n, p + 12) for b, n, p in answers], 32, vel=0.5, pan=-0.2)
    melody(s, "nylon", nylon, middle, 64, vel=0.72, pan=0.1)
    melody(s, "tune", felt, answers, 96, vel=0.68, pan=0.08)
    melody(s, "glint", box, [(b, n, p + 12) for b, n, p in rest], 128, 3, vel=0.6)
    # The strings only ever hold the note that moves between two chords.
    for beat, length, note in ((64, 4, 67), (68, 4, 66), (72, 4, 66), (76, 4, 68), (80, 4, 69), (84, 4, 67), (88, 4, 67), (92, 2, 67), (94, 2, 66), (96, 4, 74), (100, 4, 74), (104, 4, 72), (108, 4, 72), (112, 4, 71), (116, 4, 69), (120, 2, 69), (122, 2, 66), (124, 4, 67)):
        for n in (note, note - 12): s.add("strings", i.strings(n, length * s.beat, s.rng, 0.45, 0.5, 1.0), beat, 0, 0.25 if n == note else -0.25)
    s.chorus("keys", 1.8, 0.4)
    s.reverb("tune", 1.7, 0.22, 250, 6000); s.reverb("glint", 2.0, 0.35, 500, 8000); s.reverb("nylon", 1.6, 0.25, 250, 6500)
    s.reverb("strings", 2.0, 0.35); s.reverb("uke", 0.9, 0.14); s.reverb("kit", 0.6, 0.1)
    return s, {"uke": -26, "keys": -28, "bass": -23.5, "kit": -29, "tune": -21, "glint": -29, "nylon": -24.5, "strings": -30}


@track("welcome")
def welcome() -> Stems:
    """A walk through the park by day. The second stem is the same take from an old
    speaker a street away: still in tune, only thinner and further off."""
    s, levels = _stroll()
    near = s.mix(levels)
    s.buses["far"] = near.copy()
    s.eq("far", ("high", 260), ("low", 3000), ("bell", 1300, 3, 0.8))
    s.wobble("far", 1.6)
    s.reverb("far", 2.6, 0.5, 300, 3000, 0.06)
    return {"clean": master(near, -18.5), "worn": master(s.bus("far"), -20)}


# --- harbor --------------------------------------------------------------------

@track("harbor")
def harbor() -> Stems:
    """A minor at engine speed. The melody is a foghorn; the percussion is what the tide moves."""
    s = Score(72, 96, 21, loose=0.012)
    chords = [[33, 45, 52, 59, 60, 64], [29, 45, 53, 57, 60, 64], [26, 45, 53, 57, 62, 64], [28, 43, 52, 55, 59, 62],
        [33, 45, 52, 59, 60, 64], [31, 43, 52, 55, 60, 67], [34, 46, 53, 57, 62, 64], [28, 44, 52, 56, 59, 62],
        [29, 41, 53, 57, 62, 67], [31, 43, 50, 58, 62, 64], [33, 45, 52, 59, 60, 64], [33, 45, 50, 57, 60, 62]]
    pads(s, "pad", chords, 8, bright=900, dark=220, attack=2.4, release=3.2, overlap=0.6)
    for k in range(3):
        s.add("drone", i.reese(33, 31 * s.beat, s.rng, ((0, 130), (13, 330), (26, 130)), 2.0, 3.5), k * 32)
    for bar, chord in enumerate(chords):
        at = bar * 8
        for beat, gain in ((0, 0), (0.62, -5), (4, -2), (4.62, -7)):
            s.add("pulse", i.kick(0.8, 92, 41, 0.2, 1.4, 0.05), at + beat, gain)
        if bar >= 2:
            for k in range(16):
                if (k * 5) % 8 != 3:
                    s.play("engine", i.bass, chord[0] + (12 if k % 8 == 6 else 0), at + k * 0.5, 0.32, -3 if k % 4 else 0, vel=0.45, bright=320, bump=0.3, sub=0.35)
        # Chain over a cleat, then the shackle.
        for beat, seed in ((3.2, 0), (6.7, 1)) if bar % 2 else ((5.4, 2),):
            links = d.grains(1.1, 26, s.rng, 1300, 5200, 0, 0.016, 1.2)
            s.add("chain", links * d.curve(1.1, [(0, 0.2), (0.35, 1), (1.1, 0.3)]), at + beat, -2, -0.55 if bar % 4 < 2 else 0.6)
            s.add("chain", i.clank(196 + 31 * seed, 0.6, 0.35, seed), at + beat + 0.95, -3, -0.4 if bar % 4 < 2 else 0.5)
        if bar % 2 == 0:
            s.add("sonar", i.bell(88, 0.55, 1.0, 1.1, 0.4), at + 5, 0, 0.35 if bar % 4 else -0.35)
    horn = dict(shape="triangle", glide=0.09, vibrato=9, bright=1500, release=0.9, breath=0.05)
    phrase(s, "horn", s.motif(57, stretch=2), 16, vel=0.8, **horn)
    phrase(s, "horn", [(0, 3, 60), (3, 1, 59), (4, 4, 55), (8, 3, 57), (11, 1, 53), (12, 4, 52)], 40, vel=0.7, **horn)
    phrase(s, "horn", s.motif(69, stretch=2), 64, vel=0.7, **horn)
    for k, note in enumerate([57, 64, 67, 71, 72, 71, 67, 64] * 4):
        s.play("string", i.pluck, note - (12 if k % 8 == 0 else 0) - (2 if 8 <= k < 16 else 0), 32 + k, 1.8, 0, vel=0.5, tone=0.4, pan=0.4 * np.sin(k))
    for k, note in enumerate([53, 60, 62, 67, 69, 67, 62, 60, 55, 58, 62, 64, 67, 64, 62, 58]):
        s.play("string", i.pluck, note, 64 + k, 1.8, 0, vel=0.5, tone=0.4, pan=-0.4 * np.sin(k))
    s.echo("string", 1.5, 0.5, 0.5)
    s.echo("sonar", 2, 0.62, 0.6, 2600)
    s.reverb("horn", 4.2, 0.55, 160, 3600, 0.05)
    s.reverb("chain", 3.0, 0.45, 300, 5200)
    s.reverb("sonar", 4.0, 0.5)
    s.reverb("string", 2.4, 0.35)
    s.reverb("pad", 3.0, 0.25)
    s.reverb("pulse", 1.2, 0.12, 60, 900)
    s.pump(["drone", "pad"], [b * 8 + o for b in range(12) for o in (0, 4)], 0.3, 0.5)
    return {"main": master(s.mix({"pad": -25, "drone": -24, "pulse": -24, "engine": -26, "chain": -29, "sonar": -31, "horn": -22, "string": -26}), -18.5, tone=(("floor", 90, -3), ("shelf", 3000, 5)))}


# --- candy ---------------------------------------------------------------------

@track("candy")
def candy() -> Stems:
    """Five beats to a bar, because the press takes five. The music box has syrup in it."""
    s = Score(112, 140, 31, loose=0.007)
    Cm, Aug, Ab, Fm, G7, Db, Dd = [36, 60, 63, 67, 72], [32, 60, 64, 68, 72], [32, 60, 63, 68, 72], [29, 60, 65, 68, 74], [31, 59, 65, 68, 71], [37, 61, 65, 68, 72], [38, 62, 65, 68, 71]
    form = [Cm, Cm, Aug, Ab, Fm, Fm, G7, G7] * 2 + [Db, Db, Cm, Cm, Dd, G7] + [Cm, Aug, Fm, G7, Cm, Db]
    box = lambda note, seconds, vel: i.music_box(note, vel, 0.55)
    for bar, chord in enumerate(form):
        at, quiet = bar * 5, 16 <= bar < 22
        for k, (beat, tone) in enumerate(((0, 1), (0.5, 3), (1, 2), (1.75, 4), (2.5, 3), (3, 2), (3.5, 4), (4.25, 3))):
            if not quiet or k in (0, 3, 6):
                s.add("box", box(chord[tone] + 12, 0, 0.5 + 0.2 * (k == 0)), at + beat, -3, 0.35 if k % 2 else -0.3)
        if not quiet:
            s.add("press", i.kick(1.0, 150, 44, 0.2, 3.4, 0.9), at, 0)
            s.add("press", i.clank(104, 0.9, 0.22, bar % 3, 14, 2.4), at, -3, -0.15)
            s.add("press", i.kick(0.8, 130, 50, 0.12, 2.6, 0.5), at + 3, -3)
            s.add("press", i.clank(171, 0.7, 0.1, bar % 2, 10), at + 3, -7, 0.3)
            s.add("hiss", i.brush(0.6, 0.12, 3000, 11000, 0.05), at + 2.4, 0, 0.5)
            for k in range(3 + bar % 2):
                s.add("hiss", i.wood(0.5, 2300 + 160 * k, 0.012), at + 4 + k * 0.25, -4, -0.5)
            for beat, length, step in ((0, 0.6, 0), (1.5, 0.35, 12), (2, 0.4, 0), (3, 0.6, 7 if bar % 2 else 0), (4, 0.3, 10), (4.5, 0.3, 11)):
                s.play("acid", i.bass, chord[0] + (step if step not in (10, 11) or bar % 4 == 3 else 0), at + beat, length, vel=0.8, bright=1300, fall=0.11, bump=2.2, sub=0.45, grit=2.6)
        else:
            s.add("press", i.clank(82, 0.6, 0.5, 5), at, -5)
            s.play("acid", i.bass, chord[0], at, 3.6, 0, vel=0.5, bright=300, bump=0.4)
            for n in chord[1:4]:
                s.add("voices", i.choir(n - 12, 5 * s.beat, s.rng, "oo", "ah", 0.8, 1.2), at, 0, (n % 5 - 2) * 0.2)
        # Slow bubbles in the vat.
        for _ in range(int(s.rng.integers(1, 4))):
            low = s.rng.uniform(170, 420)
            blip = d.osc(d.curve(0.09, [(0, low), (0.09, low * 2.3)], True), 0.09) * d.decay(0.09, 0.03, 0.01)
            s.add("bubble", blip, at + s.rng.uniform(0, 5), s.rng.uniform(-9, 0), s.rng.uniform(-0.8, 0.8))
    lead = lambda note, seconds, vel: 0.6 * i.music_box(note + 12, vel, 0.4) + 0
    theme = [(b, n, p) for b, n, p in s.motif(72, stretch=1.25)] + [(10, 1.5, 75), (11.5, 1, 74), (12.5, 2.5, 71), (15, 1.5, 68), (16.5, 1, 67), (17.5, 2, 71)]
    melody(s, "lead", lead, theme, 20, vel=0.9)
    melody(s, "lead", lead, [(b, n, p - 0) for b, n, p in theme], 60, vel=0.9)
    phrase(s, "saw", [(0, 4, 68), (4, 1, 67), (5, 3, 65), (8, 2, 61), (10, 4, 63), (14, 1, 62), (15, 4.6, 60), (20, 4, 65), (24, 1, 62), (25, 4.4, 59)], 80, shape="triangle", glide=0.13, vibrato=34, bright=2200, release=0.5)
    melody(s, "lead", lead, s.motif(72, stretch=1.25), 110, vel=0.9)
    pads(s, "pad", form, 5, bright=700, dark=260, attack=0.7, release=0.8, shape="pulse", spread=16)
    s.wobble("box", 1.6)
    s.wobble("pad", 3.0)
    s.reverb("box", 1.3, 0.25, 500, 8000)
    s.reverb("lead", 2.2, 0.4, 400, 8000)
    s.reverb("saw", 2.4, 0.4)
    s.reverb("press", 0.9, 0.2, 120, 4200)
    s.reverb("voices", 3.0, 0.5)
    s.echo("bubble", 0.75, 0.4, 0.4, 2400)
    s.pump(["pad", "acid"], [b * 5 for b in range(28) if not 16 <= b < 22], 0.55, 0.16)
    return {"main": master(s.mix({"box": -25, "press": -21, "hiss": -31, "acid": -22, "voices": -26, "bubble": -33, "lead": -23, "saw": -23, "pad": -29}), -18, tone=(("floor", 80, -3), ("shelf", 3500, 4)))}


# --- night market --------------------------------------------------------------

@track("nightmarket")
def nightmarket() -> Stems:
    """F sharp minor, four on the wet floor. The lead only gets two verses before the police walk by."""
    s = Score(98, 128, 41, swing=0.12, swing_unit=0.25, loose=0.004)
    Fs, D, Bm, Cs, E, A, C7 = [30, 57, 61, 64, 68], [26, 57, 61, 64, 66], [35, 57, 61, 62, 66], [37, 56, 59, 64, 68], [28, 56, 59, 61, 68], [33, 56, 61, 64, 69], [29, 56, 59, 62, 65]
    form = [Fs, D, Bm, Cs, Fs, D, E, Cs] * 2 + [D, E, Fs, Fs, D, E, C7, C7] + [Fs, D, A, E, Fs, D, Bm, Cs]
    kicks = []
    for bar, chord in enumerate(form):
        at, down = bar * 4, 16 <= bar < 20
        for beat, accent in steps("x.....o.x..o...." if bar % 2 else "x.......x.....o."):
            if not down:
                s.add("drums", i.kick(1.0, 165, 48, 0.17, 2.4, 0.6), at + beat, accent * 0.5, tight=True)
                kicks.append(at + beat)
        for beat in (1, 3):
            if not down:
                s.add("snare", i.snare(0.9, 182, 0.13, bar % 3, gate=0.24), at + beat, 0, tight=True)
        if bar >= 4 and not down:
            for k in range(16):
                s.add("hats", i.hat((0.55, 0.2, 0.42, 0.24)[k % 4], 0.022 if k % 8 != 6 else 0.09, k % 4), at + k * 0.25, 0, 0.25)
        if bar % 8 == 7:
            for k, note in enumerate((50, 50, 47, 47, 43, 38)):
                s.add("snare", i.tom(note, 0.8), at + 2.5 + k * 0.25, -3, 0.5 - k * 0.2)
        for k in range(16):
            if down and k % 8:
                continue
            s.play("bass", i.bass, chord[0] + 12 * (k % 4 == 2) + (12 if chord[0] < 28 else 0), at + k * 0.25, 0.2 if not down else 1.8, 0 if k % 4 else 1.5, vel=0.75, bright=850, fall=0.09, bump=0.7, sub=0.55, grit=2.2)
        run = (chord[1:] + [chord[2] + 12, chord[1] + 12] + chord[:1:-1])[:8]
        if bar >= 2:
            for k in range(16):
                s.play("arp", i.bass, run[(k * 3) % 8] + 12, at + k * 0.25, 0.14, (0, -6, -3, -6)[k % 4], vel=0.6, bright=2400 if bar < 16 else 1500, fall=0.07, bump=0.9, sub=0.0, shape="pulse", pan=0.55 * np.sin(k * 1.3))
    pads(s, "pad", form, 4, bright=2600, dark=420, attack=0.25, release=0.7, spread=13)
    neon = dict(shape="saw", glide=0.05, vibrato=20, bright=4200, release=0.35)
    verse = s.motif(66) + [(8, 1, 69), (9, 0.5, 71), (9.5, 0.5, 73), (10, 1.5, 76), (11.5, 0.5, 73), (12, 3.4, 71), (16, 1.5, 73), (17.5, 0.5, 76), (18, 1.5, 78), (19.5, 0.5, 76), (20, 1, 73), (21, 1, 69), (22, 1.8, 66), (24, 1.5, 68), (25.5, 0.5, 71), (26, 2, 68), (28, 3.6, 64)]
    phrase(s, "lead", verse, 32, vel=0.8, **neon)
    phrase(s, "lead", [(0, 3, 73), (3, 1, 71), (4, 4, 68), (8, 2, 69), (10, 2, 66), (12, 3.6, 61)], 64, -2, vel=0.6, shape="triangle", glide=0.1, vibrato=18, bright=1800, release=0.8)
    phrase(s, "lead", [(b, n, p + 12 if p < 70 else p) for b, n, p in verse], 96, vel=0.85, **neon)
    s.chorus("pad", 3.0, 0.6)
    s.echo("lead", 0.75, 0.42, 0.42)
    s.echo("arp", 0.75, 0.5, 0.5, 4200, 500)
    s.reverb("lead", 2.4, 0.3)
    s.reverb("snare", 1.0, 0.16, 300, 7000)
    s.reverb("pad", 2.4, 0.3)
    s.pump(["pad", "arp", "bass"], kicks, 0.6, 0.15)
    s.ride("pad", [(0, 0), (60, 0), (64, 4), (80, 3), (84, 0), (127, 0)])
    return {"main": master(s.mix({"drums": -20.5, "snare": -23, "hats": -32, "bass": -21.5, "arp": -27, "pad": -25, "lead": -21.5}), -17.5, tone=(("floor", 80, -3), ("shelf", 4000, 3)))}


# --- circus --------------------------------------------------------------------

@track("circus")
def circus() -> Stems:
    """A waltz that keeps losing its third beat. In the middle the belt slips and the organ plays to nobody."""
    s = Score(138, 168, 51, loose=0.011)
    Gm, D7, G7, Cm, Eb, Bb, F7, Dd = [31, 58, 62, 67], [38, 57, 60, 66], [35, 59, 62, 65], [36, 60, 63, 67], [27, 58, 63, 67], [34, 58, 62, 65], [29, 57, 60, 63], [33, 57, 60, 63]
    A = [Gm, Gm, D7, D7, D7, D7, Gm, Gm]
    A2 = [Gm, G7, Cm, Dd, Gm, D7, Gm, D7]
    B = [Eb, Bb, Cm, G7, Cm, F7, Bb, D7]
    form = A + A2 + B + [Gm, None, Eb, None, Dd, None, D7, None] + A + B + A2
    organ = lambda note, seconds, vel: i.pipe(note, max(seconds * 0.86, 0.09), s.rng, vel, sour=(-14, 9, 0, 22, -8)[int(note) % 5])
    for bar, chord in enumerate(form):
        at = bar * 3
        if chord is None:
            continue
        gone = 24 <= bar < 32
        low = chord[0] + (12 if chord[0] < 31 else 0)
        if gone:
            s.play("comb", lambda n, sec: i.music_box(n + 12, 0.6, 0.9), chord[1:], at, 1, 0, strum=0.5)
            continue
        s.play("oom", i.bass, low if bar % 2 == 0 else low - 5 if low > 35 else low + 7, at, 0.8, vel=0.75, bright=420, fall=0.2, bump=0.2, shape="triangle", sub=0.8, grit=1.6)
        s.add("kit", i.kick(0.7, 105, 50, 0.13, 1.5, 0.2), at, -2)
        for beat in (1, 2):
            if beat == 2 and bar % 7 == 4:
                continue  # the missing beat
            s.play("pah", lambda n, sec: i.reed(n, sec, s.rng, 0.6, 19), chord[1:], at + beat, 0.42, 0 if beat == 1 else -2, pan=-0.3)
            s.add("kit", i.brush(0.5, 0.045, 1600, 9000, 0.003, bar % 3), at + beat, -4 - beat, 0.3)
        if bar % 8 == 7:
            s.add("kit", i.crash(0.45, 0.6, bar % 2), at, -4, 0.4)
    tune_a = [(0, 2, 79), (2, 1, 86), (3, 2, 84), (5, 1, 82), (6, 3, 78), (9, 1, 81), (10, 1, 84), (11, 1, 87), (12, 2, 86), (14, 1, 84), (15, 1, 81), (16, 1, 78), (17, 1, 81), (18, 4, 79)]
    tune_a2 = [(0, 2, 79), (2, 1, 86), (3, 2, 84), (5, 1, 83), (6, 2, 84), (8, 1, 87), (9, 2, 84), (11, 1, 81), (12, 2, 82), (14, 1, 79), (15, 1, 78), (16, 1, 81), (17, 1, 78), (18, 3, 79), (22, 1, 77)]
    tune_b = [(0, 3, 82), (3, 2, 77), (5, 1, 79), (6, 3, 75), (9, 2, 79), (11, 1, 83), (12, 3, 84), (15, 1, 81), (16, 1, 84), (17, 1, 87), (18, 3, 86), (21, 1, 84), (22, 1, 81), (23, 1, 78)]
    for start, tune in ((0, tune_a), (24, tune_a2), (48, tune_b), (96, tune_a), (120, tune_b), (144, tune_a2)):
        melody(s, "organ", organ, tune, start, vel=0.7, pan=0.12)
        if start >= 96:
            melody(s, "reedy", lambda n, sec, vel: i.reed(n - 12, sec, s.rng, vel, 21), tune, start, vel=0.6, pan=-0.35)
    # The motif survives the stop, very slow, on one pipe.
    melody(s, "solo", organ, [(b * 2, n * 2, p) for b, n, p in s.motif(67)], 73, vel=0.45)
    s.play("solo", lambda n, sec: i.strings(n, sec, s.rng, 0.4, 1.5, 2), [55, 62], 72, 22, -8)
    for k in range(8):
        s.add("solo", i.wood(0.3, 900 + 40 * (k % 2), 0.02), 73.5 + k * 3 - 0.04 * k, -14, 0.6)
    s.wobble("organ", 2.6, 0.05)
    s.wobble("solo", 5.5, 0.08)
    s.wobble("reedy", 2.2)
    s.reverb("organ", 1.7, 0.3, 300, 5200)
    s.reverb("solo", 4.5, 0.75, 200, 3800, 0.06)
    s.reverb("comb", 3.0, 0.5, 400, 7000)
    s.reverb("pah", 1.2, 0.2)
    s.reverb("kit", 1.2, 0.2)
    return {"main": master(s.mix({"oom": -22, "pah": -25, "kit": -26, "organ": -21, "reedy": -26, "solo": -25, "comb": -26}), -18, tone=(("floor", 90, -5), ("shelf", 4000, 3)))}


# --- toy -----------------------------------------------------------------------

@track("toy")
def toy() -> Stems:
    """An assembly line that found a groove. Nobody plays the tune; a mascot head on the belt does."""
    s = Score(126, 144, 61, swing=0.1, swing_unit=0.25, loose=0.003)
    riff = [(0, 0.6, 28), (0.75, 0.3, 28), (1.5, 0.4, 31), (2, 0.6, 28), (2.75, 0.3, 28), (3.5, 0.4, 27)]
    turn = [(0, 0.6, 28), (0.75, 0.3, 28), (1.5, 0.4, 34), (2, 0.6, 33), (2.75, 0.3, 31), (3.5, 0.4, 27)]
    kicks = []
    for bar in range(36):
        at = bar * 4
        idle, full = 16 <= bar < 22, 8 <= bar < 16 or bar >= 24
        if idle:
            for k in range(8):
                s.add("clock", i.wood(0.6 if k % 2 == 0 else 0.4, 1900 if k % 2 == 0 else 1500, 0.014), at + k * 0.5, -3, 0.3 - 0.6 * (k % 2))
        else:
            for beat, accent in steps("x..o..x...x.o..." if bar % 4 != 3 else "x..o..x.x..xo.x."):
                s.add("stamp", i.kick(1.0, 150, 47, 0.14, 3.6, 1.0), at + beat, accent * 0.6, tight=True)
                kicks.append(at + beat)
            for beat in (1, 3):
                s.add("plate", i.clank(228, 0.9, 0.11, int(beat), 13, 2.6), at + beat, 0, 0.1)
                s.add("plate", i.snare(0.7, 210, 0.07, bar % 2), at + beat, -5)
            for k in range(16):
                if (k * 7) % 16 < 7:
                    s.add("ratchet", i.wood((0.7, 0.35, 0.5, 0.35)[k % 4], 2600 + 300 * (k % 3), 0.009), at + k * 0.25, 0, -0.6)
                if full and (k * 5) % 16 < 5:
                    s.add("ratchet", i.clank(890 + 170 * (k % 4), 0.4, 0.03, k % 5, 6), at + k * 0.25, -4, 0.65)
            s.add("steam", i.brush(0.6, 0.16, 2600, 12000, 0.03, bar % 2), at + 3.5, 0, 0.5)
            for beat, length, note in turn if bar % 4 == 3 else riff:
                s.add("bass", i.reese(note, length * s.beat, s.rng, ((0, 900), (0.12, 340)), 3.4, 0.004), at + beat)
        if bar % 8 == 7 and not idle:
            for k in range(8):
                s.add("plate", i.clank(330 - 24 * k, 0.8, 0.06, k, 9, 2.0), at + 2 + k * 0.25, -4, -0.7 + 0.2 * k)
    key = lambda note, seconds, vel: i.music_box(note + 12, vel, 1.0)
    call = s.motif(64)
    melody(s, "toy", key, call, 32, vel=0.8)
    melody(s, "toy", key, [(0, 1, 67), (1, 1, 70), (2, 1, 69), (3, 1, 64), (4, 1, 63), (5, 3, 64)], 48, vel=0.8)
    melody(s, "toy", key, [(b * 1.5, n, p) for b, n, p in call], 65, vel=0.65)
    melody(s, "toy", key, [(0, 1, 71), (1.5, 1, 70), (3, 1, 64), (5, 3, 62)], 78, vel=0.6)
    melody(s, "toy", key, call + [(8, 1, 67), (9, 1, 70), (10, 1.5, 69), (11.5, 0.5, 67), (12, 3, 64)], 96, vel=0.85)
    melody(s, "toy", key, call, 128, vel=0.85)
    for start, notes in ((24, (40, 47, 52)), (56, (40, 46, 52)), (112, (40, 47, 52)), (120, (36, 43, 52)), (136, (34, 41, 50)), (140, (35, 42, 51))):
        for note in notes:
            s.add("horns", i.brass(note + 12, 0.5 * s.beat, s.rng, 0.9), start, 0, (note % 3 - 1) * 0.4)
            s.add("horns", i.brass(note + 12, 1.6 * s.beat, s.rng, 0.95), start + 1.5, 0, (note % 3 - 1) * 0.4)
    for start in (64, 72, 80):
        s.add("steam", d.fade(d.bandpass(s.rng.standard_normal(d.frames(3.4)), 180, 900) * 0.2, 1.2, 1.2), start, -2)
    s.reverb("toy", 1.8, 0.35, 500, 8000)
    s.reverb("plate", 0.8, 0.22, 200, 6500)
    s.reverb("stamp", 0.7, 0.12, 90, 3000)
    s.reverb("horns", 1.6, 0.3)
    s.reverb("clock", 2.6, 0.4)
    s.pump(["bass"], kicks, 0.45, 0.1)
    return {"main": master(s.mix({"stamp": -21, "plate": -21.5, "ratchet": -28, "steam": -31, "clock": -28, "bass": -22, "toy": -23.5, "horns": -24}), -17.5, tone=(("floor", 80, -4), ("bell", 320, 1.5, 0.8), ("shelf", 5000, 2)))}


# --- garden --------------------------------------------------------------------

@track("garden")
def garden() -> Stems:
    """D flat lydian, no pulse. Light that breathes; the tune is far enough apart to be weather."""
    s = Score(60, 80, 71, loose=0.02)
    chords = [[37, 49, 56, 60, 65, 68], [34, 46, 53, 60, 61, 65], [30, 42, 53, 58, 61, 68], [32, 44, 54, 58, 61, 65],
        [37, 49, 56, 60, 63, 65], [27, 39, 54, 58, 61, 65], [33, 45, 52, 56, 59, 63], [32, 44, 54, 58, 61, 63]]
    pads(s, "glow", chords, 10, bright=1300, dark=240, attack=3.6, release=4.2, shape="triangle", spread=7, overlap=0.5)
    pads(s, "haze", [[c[0]] + [n + 12 for n in c[3:]] for c in chords], 10, start=3, bright=2600, dark=500, attack=4.0, release=4.0, spread=12)
    for k, chord in enumerate(chords):
        at = k * 10
        swell = i.wave("sine", i.flat(d.midi(chord[0] + (12 if chord[0] < 33 else 0)), 10)) * np.sin(np.pi * d.clock(10) / 10) ** 2
        s.add("sub", swell, at + 0.5)
        scale = [n + 12 * o for n in chord[2:] for o in (1, 2)]
        for _ in range(7):
            s.add("spores", i.bell(float(s.rng.choice(scale)), float(s.rng.uniform(0.25, 0.6)), 2.01, 1.4, 1.1), at + s.rng.uniform(0, 10), 0, s.rng.uniform(-0.8, 0.8))
        for j, note in enumerate(chord[2:6]):
            s.play("drops", i.pluck, note + 12, at + 2 + j * (0.5 + 0.12 * j), 1.5, -2 * j, vel=0.45, tone=0.6, pan=0.5 - 0.3 * j)
        if k % 2:
            s.add("breath", i.choir(chord[3], 8, s.rng, "mm", "oo", 3.0, 3.0), at + 1, 0, -0.3)
            s.add("breath", i.choir(chord[4], 8, s.rng, "mm", "oo", 3.0, 3.0), at + 1.5, 0, 0.3)
    glass = lambda note, seconds, vel: i.bell(note + 12, vel, 3.98, 2.4, 0.7)
    melody(s, "motif", glass, s.motif(61, minor=False, stretch=2), 4, vel=0.65)
    melody(s, "motif", glass, [(0, 2, 68), (3, 1, 65), (4, 3, 63), (8, 4, 58)], 26, vel=0.55, pan=0.3)
    melody(s, "motif", glass, s.motif(61, minor=False, stretch=2), 42, vel=0.6, pan=-0.3)
    melody(s, "motif", glass, [(0, 2, 64), (2, 1, 63), (3, 3, 59), (9, 4, 58)], 61, vel=0.5)
    s.echo("spores", 0.75, 0.6, 0.6, 5000, 500)
    s.echo("drops", 1.25, 0.55, 0.6, 3600)
    for name, seconds, wet in (("spores", 5.0, 0.7), ("drops", 3.6, 0.45), ("motif", 5.2, 0.6), ("glow", 3.5, 0.3), ("haze", 5.0, 0.6), ("breath", 4.5, 0.6)):
        s.reverb(name, seconds, wet, 260, 7500, 0.03)
    return {"main": master(s.mix({"glow": -24, "haze": -31, "sub": -26, "spores": -28, "drops": -27, "breath": -28, "motif": -22}), -20, squeeze=1.5, tone=(("shelf", 2500, 6),))}


# --- hotel ---------------------------------------------------------------------

@track("hotel")
def hotel() -> Stems:
    """The piano is tuned to the ceiling light: B is 120 Hz, twice the mains. One tube is failing."""
    tune = 12 * np.log2(120 / d.midi(47))
    s = Score(54, 72, 81, loose=0.02, tune=tune)
    t = np.arange(s.n) / SR if (SR := d.SR) else None
    turns = round(60 * s.n / SR) / (s.n / SR)
    hum = sum(a * np.sin(d.TAU * turns * k * t + p) for k, a, p in ((1, 0.35, 0), (2, 1.0, 0.4), (3, 0.16, 1), (4, 0.5, 2), (6, 0.32, 0.3), (8, 0.2, 1.7), (10, 0.14, 2.6), (14, 0.09, 0.9), (20, 0.05, 0.2)))
    s.buses["hum"] = np.stack([hum, np.roll(hum, 90)], 1)
    for beat in (13.2, 13.5, 13.62, 38.1, 38.2, 55.4, 55.5, 55.9):
        buzz = d.bandpass(i.wave("pulse", i.flat(turns * 2, 0.16)), 900, 6000) * d.decay(0.16, 0.05, 0.004)
        s.add("tube", buzz, beat, 0, 0.55)
        s.add("tube", i.wood(0.5, 4200, 0.006), beat, 2, 0.55)
    soft = lambda note, seconds, vel: i.piano(note, seconds, vel, 0.85)
    right = s.motif(71) + [(9, 1, 71), (10, 2, 74), (12, 4, 73), (17, 1, 71), (18, 1, 69), (19, 3, 66),
        (24, 1.5, 71), (25.5, 0.5, 78), (26, 1, 76), (27, 1, 74), (28, 3, 76), (32, 1, 74), (33, 1, 71), (34, 5, 67),
        (41, 1, 66), (42, 1, 67), (43, 4, 71), (49, 0.5, 74), (49.5, 0.5, 73), (50, 4, 66), (56, 1.5, 83), (57.5, 0.5, 90), (58, 1, 88), (59, 1, 86), (60, 7, 81)]
    left = [(0, 3.6, (47, 54)), (4, 3.6, (45, 52, 61)), (8, 3.6, (43, 50, 59)), (12, 3.6, (42, 49, 58)), (16, 3.6, (40, 47, 55)), (20, 3.6, (42, 52)), (24, 3.6, (47, 54, 62)), (28, 3.6, (43, 54)),
        (32, 7, (40, 47, 54)), (40, 7, (43, 50, 57)), (48, 6, (42, 49, 57)), (56, 3.8, (47, 54, 62)), (60, 8, (43, 50, 61))]
    melody(s, "piano", soft, right, 0.5, vel=0.42, pan=0.12)
    for beat, length, notes in left:
        s.play("piano", lambda n, sec: i.piano(n, sec, 0.34, 0.9), notes, beat, length, -2, -0.15, strum=0.03)
    # Somebody down the corridor is still on a monitor. For two bars they are not.
    for k in range(48):
        beat = k * 1.5
        if not 43 < beat < 52:
            s.add("monitor", d.osc(d.midi(90 + tune), 0.11) * d.adsr(0.11, 0.004, 1, 1, 0.02), beat, 0, -0.7, human=0.3)
    for beat, note in ((24, 78), (32, 79), (40, 78), (48, 73), (56, 78)):
        s.add("glass", i.strings(note + 12 + tune, 7.5 * s.beat, s.rng, 0.25, 3, 3), beat)
        s.add("glass", i.strings(note + tune, 7.5 * s.beat, s.rng, 0.25, 3, 3), beat, -3)
    s.eq("monitor", ("low", 2400))
    s.reverb("monitor", 2.6, 1.0, 400, 2400, 0.05, dry=0.35)
    s.reverb("piano", 2.8, 0.34, 180, 4200, 0.03)
    s.reverb("glass", 4.0, 0.6)
    s.reverb("tube", 1.4, 0.3)
    s.wobble("piano", 0.7)
    return {"main": master(s.mix({"hum": -33, "tube": -36, "piano": -21, "monitor": -36, "glass": -31}), -20, squeeze=1.6, tone=(("shelf", 3000, 5),))}


# --- sky -----------------------------------------------------------------------

@track("sky")
def sky() -> Stems:
    """Above the smog the tune is allowed to be major. Still only one person whistling it."""
    s = Score(76, 96, 91, loose=0.009)
    E, B, Cs, A, EG, Fs, A9, Bs = [40, 52, 59, 64, 66, 71], [35, 51, 59, 63, 66, 71], [37, 52, 59, 61, 64, 71], [33, 52, 57, 61, 64, 68], [44, 52, 59, 64, 66, 71], [42, 52, 57, 61, 64, 68], [33, 52, 59, 61, 64, 68], [35, 52, 57, 59, 64, 66]
    form = [E, B, Cs, A, E, EG, Fs, Bs, E, B, Cs, A, Fs, EG, A9, Bs, Cs, A, E, B, Cs, A, A9, Bs]
    for bar, chord in enumerate(form):
        at = bar * 4
        for n in chord[2:]:
            s.add("strings", i.strings(n, 4.3 * s.beat, s.rng, 0.45, 1.1, 1.8), at, 0, (n % 7 - 3) * 0.2)
        pattern = [1, 3, 5, 4, 2, 4, 5, 3]
        for k, tone in enumerate(pattern):
            s.play("guitar", i.pluck, chord[tone] + (12 if tone < 3 else 0), at + k * 0.5, 2.2, 0 if k % 4 == 0 else -3, vel=0.55, tone=0.55, pan=0.45 * (-1) ** k)
        s.play("bass", i.bass, chord[0] + (12 if chord[0] < 36 else 0) - 0, at, 3.7, vel=0.5, bright=260, bump=0.1, shape="triangle", sub=0.8, grit=1.2)
        if bar >= 8:
            for beat, note, gain in ((0, 38, 0), (1.5, 38, -6), (2.5, 43, -4), (3.5, 45, -8)):
                s.add("drums", i.tom(note, 0.7, 0.3), at + beat, gain, (note - 41) * 0.1)
            for k in range(8):
                s.add("shine", i.brush(0.3 if k % 2 else 0.18, 0.04, 6000, 14000, 0.02, k % 3), at + k * 0.5, 0, 0.35)
        if bar % 8 == 0:
            s.add("shine", i.crash(0.5, 1.6, 1) * np.minimum(1, d.clock(6.4) / 0.4)[:len(i.crash(0.5, 1.6, 1))], at, -4)
    air = dict(shape="whistle", glide=0.07, vibrato=26, release=0.5, breath=0.18)
    first = s.motif(76, minor=False) + [(8, 1.5, 76), (9.5, 0.5, 80), (10, 1, 78), (11, 1, 76), (12, 3.5, 73), (16, 1.5, 71), (17.5, 0.5, 78), (18, 2, 76), (20, 1, 75), (21, 1, 76), (22, 2, 73), (24, 1, 73), (25, 1, 76), (26, 1.5, 78), (27.5, 0.5, 80), (28, 3.4, 78)]
    phrase(s, "whistle", first, 0, vel=0.7, **air)
    phrase(s, "whistle", s.motif(76, minor=False) + [(8, 1.5, 83), (9.5, 0.5, 85), (10, 2, 88), (12, 1, 85), (13, 1, 83), (14, 2, 80), (16, 1.5, 81), (17.5, 0.5, 80), (18, 1, 78), (19, 1, 76), (20, 4, 78), (24, 3, 80), (27, 1, 76), (28, 3.4, 71)], 32, vel=0.8, **air)
    for beat, length, note in [(0, 3, 68), (3, 1, 71), (4, 3, 73), (7, 1, 71), (8, 4, 68), (12, 3.5, 66), (16, 3, 68), (19, 1, 71), (20, 2, 76), (22, 2, 73), (24, 4, 71), (28, 3.5, 66)]:
        s.add("cello", i.strings(note - 12, length * s.beat, s.rng, 0.7, 0.18, 0.7), 64 + beat)
    phrase(s, "whistle", [(16, 1.5, 88), (17.5, 0.5, 90), (18, 2, 88), (24, 3, 85), (28, 3, 83)], 64, vel=0.5, **air)
    s.echo("guitar", 0.75, 0.45, 0.45, 4200)
    s.echo("whistle", 1.5, 0.45, 0.35, 3800, 500)
    s.reverb("whistle", 4.0, 0.45, 350, 6500, 0.05)
    s.reverb("strings", 3.2, 0.35)
    s.reverb("cello", 2.8, 0.35)
    s.reverb("drums", 2.6, 0.35, 90, 3600)
    s.reverb("guitar", 2.0, 0.2)
    s.ride("strings", [(0, -3), (32, 0), (64, 1.5), (92, 0)])
    return {"main": master(s.mix({"strings": -25, "guitar": -25, "bass": -25, "drums": -26, "shine": -34, "whistle": -22, "cello": -23}), -18.5, tone=(("shelf", 4500, 3),))}


# --- cinema --------------------------------------------------------------------

@track("cinema")
def cinema() -> Stems:
    """The channel ident, taped seven years ago. Applause comes from a cartridge and stops when the cartridge does."""
    s = Score(88, 112, 101, loose=0.006)
    Bb, EbB, FA, Gm, Ebm, BbF, F7, Gb, B_ = [34, 58, 62, 65], [34, 58, 63, 67], [33, 57, 60, 65], [31, 58, 62, 67], [39, 58, 60, 66], [29, 58, 62, 65], [29, 57, 60, 63], [30, 58, 61, 66], [35, 59, 63, 66]
    ident = [Bb, EbB, FA, Bb, Gm, EbB, F7, Bb]
    call = s.motif(70, minor=False) + [(8, 1, 70), (9, 0.5, 74), (9.5, 0.5, 77), (10, 1, 82), (11, 1, 81), (12, 3, 82)] + [(16, 1.5, 79), (17.5, 0.5, 77), (18, 1, 74), (19, 1, 70), (20, 1.5, 75), (21.5, 0.5, 74), (22, 2, 72), (24, 1, 69), (25, 1, 72), (26, 1, 75), (27, 1, 74), (28, 3.6, 70)]

    def fanfare(bars: list, start: float, sour: float) -> None:
        for bar, chord in enumerate(bars):
            at = start + bar * 4
            for beat, length in ((0, 1.4), (1.5, 0.4), (2, 1.8)):
                for n in chord[1:]:
                    s.add("brass", i.brass(n + sour * s.rng.uniform(-1, 1), length * s.beat, s.rng, 0.75), at + beat, -3 if beat else 0, (n % 5 - 2) * 0.25)
            s.add("drum", i.tom(chord[0] + (12 if chord[0] < 33 else 0), 0.9, 0.35), at, 0)
            s.add("drum", i.tom(chord[0] + (12 if chord[0] < 33 else 0), 0.7, 0.35), at + 2, -4)
            for beat, accent in steps("x.ooo.x.x.oox-o-"):
                s.add("drum", i.snare(0.55, 200, 0.07, bar % 3), at + beat, accent - 3, 0.2)
        s.add("drum", i.crash(0.7, 1.0), start, -3, -0.2)

    fanfare(ident, 0, 0.04)
    for b, n, p in call:
        s.add("brass", i.brass(p, n * s.beat, s.rng, 0.95), b, 2)
    fanfare([Bb, EbB, Gb, B_], 64, 0.22)
    for b, n, p in s.motif(70, minor=False) + [(8, 1.5, 73), (9.5, 0.5, 78), (10, 2, 80), (12, 3.6, 78)]:
        s.add("brass", i.brass(p + s.rng.uniform(-0.25, 0.1), n * s.beat, s.rng, 0.95), 64 + b, 2)
    # Canned clapping: many separate hands, chopped off by the operator.
    for start, length in ((31, 4.6), (79, 2.2)):
        clip = np.zeros(d.frames(length))
        for _ in range(int(230 * length)):
            clap = d.bandpass(s.rng.standard_normal(d.frames(0.03)), s.rng.uniform(700, 1100), s.rng.uniform(2200, 4200)) * d.decay(0.03, 0.006)
            d.place(clip, clap, s.rng.uniform(0, length - 0.03), s.rng.uniform(0.1, 0.5))
        s.add("claps", clip * np.minimum(1, d.clock(length) / 0.6), start)
        s.add("claps", i.wood(0.8, 700, 0.01), start + length / s.beat, 6)
    hollow = [[43, 50, 58, 62], [42, 51, 58, 63], [41, 50, 58, 65], [41, 51, 57, 60], [43, 50, 58, 62], [39, 51, 55, 58], [38, 50, 57, 65], [41, 48, 57, 63]]
    for start, bars in ((32, hollow), (80, hollow)):
        for bar, chord in enumerate(bars):
            for n in chord:
                s.add("strings", i.strings(n, 4.2 * s.beat, s.rng, 0.35, 0.9, 1.6), start + bar * 4, 0, (n % 5 - 2) * 0.25)
        for k in range(32):
            s.add("ticker", i.wood(0.4, 2700, 0.006), start + k + (0.5 if k % 8 == 7 else 0), 0, -0.6)
            if k % 8 == 0:
                s.add("ticker", i.bell(82, 0.3, 1.5, 0.3, 1.0), start + k, 0, -0.6)
    far = lambda note, seconds, vel: i.brass(note, seconds, s.rng, vel, 0.12, 0.5)
    melody(s, "far", far, s.motif(67) + [(9, 1, 70), (10, 1, 69), (11, 1, 65), (12, 3.5, 62), (17, 1, 63), (18, 1, 67), (19, 1, 70), (20, 3, 74), (24, 1.5, 69), (25.5, 0.5, 72), (26, 5, 65)], 32, vel=0.4)
    melody(s, "far", far, s.motif(67, stretch=1.5) + [(14, 2, 70), (17, 1, 69), (18, 5, 62), (25, 1, 63), (26, 4, 60)], 81, vel=0.35)
    s.eq("brass", ("high", 260), ("low", 4300), ("bell", 1400, 3, 0.7))
    s.eq("drum", ("high", 60), ("low", 5200))
    s.buses["set"] = d.drive(s.mix({"brass": -20, "drum": -23}) * 4, 1.6) / 4
    s.wobble("set", 1.8, 0.05)
    s.reverb("set", 1.0, 0.16)
    s.reverb("far", 5.0, 0.9, 250, 3200, 0.08, dry=0.4)
    s.reverb("strings", 3.4, 0.4)
    s.reverb("ticker", 1.8, 0.3)
    s.eq("claps", ("low", 4500), ("high", 500))
    return {"main": master(s.mix({"set": -20, "strings": -23.5, "far": -23, "ticker": -34, "claps": -25}), -18.5, tone=(("shelf", 5000, 4),))}


# --- theatre -------------------------------------------------------------------

@track("theatre")
def theatre() -> Stems:
    """Under the safelight: sub-bass, a choir that never opens its mouth all the way, one drum."""
    s = Score(50, 64, 111, loose=0.02)
    chords = [[24, 48, 55, 60, 63], [20, 47, 51, 56, 59], [29, 48, 53, 56, 60], [25, 49, 53, 56, 61], [24, 48, 51, 55, 60], [30, 48, 51, 54, 57], [31, 47, 50, 55, 62], [24, 48, 55, 60, 62]]
    for k, chord in enumerate(chords):
        at = k * 8
        for n in chord[1:]:
            s.add("choir", i.choir(n, 8 * s.beat, s.rng, "oo" if k % 2 == 0 else "mm", "ah" if k in (3, 6) else "oo", 2.6, 3.4, 0.07), at, 0, (n % 7 - 3) * 0.22)
        root = chord[0] + (12 if chord[0] < 24 else 0)
        s.add("sub", i.reese(root + 12, 8 * s.beat, s.rng, ((0, 90), (4, 230), (9, 90)), 1.8, 1.8), at)
        s.add("sub", i.wave("sine", i.flat(d.midi(root + 12), 9)) * d.adsr(9, 1.2, 6, 0.8, 2), at, -2)
        s.add("drum", i.kick(1.0, 78, 34, 0.55, 1.6, 0.05), at, 0)
        s.add("drum", i.kick(0.7, 70, 34, 0.45, 1.6, 0.03), at + 0.75, -7)
        if k % 2:
            s.add("drum", i.tom(33, 0.6, 0.5), at + 6, -5, -0.3)
            s.add("drum", i.tom(31, 0.6, 0.5), at + 6.75, -4, 0.3)
        # Film moving through the enlarger.
        for j in range(12):
            s.add("reel", i.wood(0.5, 1300 + 120 * (j % 3), 0.008), at + 3.5 + j * 0.11, -2 - 0.6 * j, 0.6)
        swell = d.bandpass(s.rng.standard_normal(d.frames(3.4)), 260, 2400) * np.clip(d.clock(3.4) / 3.3, 0, 1) ** 3
        s.add("swell", d.fade(swell, 0.01, 0.04), at + 8 - 3.36 / s.beat, 0, 0.5 * (-1) ** k)
    low = lambda note, seconds, vel: i.choir(note, seconds, s.rng, "ah", "oo", 0.5, 1.4, 0.08)
    melody(s, "voice", low, [(b * 2, n * 1.8, p) for b, n, p in s.motif(48)], 0, vel=0.8)
    melody(s, "voice", low, [(0, 3, 55), (3, 1, 53), (4, 4, 51), (8, 3, 54), (11, 3, 51), (16, 4, 50)], 32, vel=0.8)
    melody(s, "bell", lambda n, sec, vel: i.bell(n, vel, 1.41, 3.2, 1.8), [(b * 2, n, p) for b, n, p in s.motif(60)], 56, vel=0.5, pan=-0.2)
    s.reverb("choir", 6.0, 0.7, 140, 4200, 0.05)
    s.reverb("voice", 5.0, 0.6, 140, 4200, 0.04)
    s.reverb("bell", 6.0, 0.8, 300, 5000, 0.05)
    s.reverb("drum", 3.6, 0.35, 45, 1200, 0.02)
    s.reverb("reel", 1.6, 0.4)
    s.pump(["choir", "sub"], [k * 8 for k in range(8)], 0.4, 0.7)
    return {"main": master(s.mix({"choir": -23, "sub": -22, "drum": -24, "reel": -37, "swell": -33, "voice": -23, "bell": -28}), -19, squeeze=1.8, tone=(("floor", 45, -4), ("shelf", 1800, 7)))}


# --- title ---------------------------------------------------------------------

@track("menu")
def menu() -> Stems:
    """Closing time at the ferry pier. The metronome is a shutter."""
    s = Score(70, 80, 121, loose=0.012)
    Dm, Bb, Gm, A, F, C, Em = [38, 53, 57, 60, 64], [34, 53, 57, 58, 65], [31, 55, 58, 62, 65], [33, 52, 57, 61, 64], [41, 53, 57, 60, 67], [36, 52, 55, 60, 62], [40, 52, 55, 58, 62]
    form = [Dm, Dm, Bb, Bb, Gm, Gm, A, A, Dm, C, Bb, F, Gm, Em, A, A, Bb, C, Dm, Dm]
    pads(s, "pad", form, 4, bright=1500, dark=260, attack=1.4, release=2.2, overlap=0.4)
    soft = lambda note, seconds, vel: i.piano(note, seconds, vel, 0.5)
    tune = s.motif(69 + 5) + [(8, 1.5, 77), (9.5, 0.5, 81), (10, 1, 79), (11, 1, 77), (12, 3.6, 74), (16, 1.5, 70), (17.5, 0.5, 77), (18, 1, 76), (19, 1, 74), (20, 3.6, 70), (24, 1, 73), (25, 1, 76), (26, 1, 79), (27, 1, 76), (28, 3.4, 69)]
    melody(s, "piano", soft, tune, 0, vel=0.55, pan=0.1)
    melody(s, "piano", lambda n, sec, vel: i.piano(n - 12, sec, vel, 0.5), [(b, n, p) for b, n, p in tune if b < 28], 32, vel=0.6)
    for b, n, p in tune:
        s.add("strings", i.strings(p, n * s.beat, s.rng, 0.6, 0.25, 0.8), 32 + b, 0, 0.2)
    melody(s, "piano", soft, [(0, 1.5, 77), (1.5, 0.5, 74), (2, 2, 70), (4, 1.5, 76), (5.5, 0.5, 72), (6, 2, 67), (8, 1.5, 74), (9.5, 0.5, 81), (10, 1, 79), (11, 1, 77), (12, 4, 72)], 64, vel=0.45, pan=0.1)
    for bar, chord in enumerate(form):
        at = bar * 4
        s.play("piano", lambda n, sec: i.piano(n, sec, 0.42, 0.6), [chord[0], chord[0] + 12], at, 3.8, -3, -0.2, strum=0.02)
        if bar >= 8:
            for k in range(8):
                s.play("pulse", i.bass, chord[0] + (12 if chord[0] < 36 else 0), at + k * 0.5, 0.36, 0 if k % 4 == 0 else -4, vel=0.5, bright=500, bump=0.5, sub=0.6)
            s.add("beat", i.kick(0.8, 120, 44, 0.24, 1.6, 0.15), at, 0)
            s.add("beat", i.kick(0.6, 120, 44, 0.2, 1.6, 0.1), at + 2.5, -5)
        s.add("shutter", i.clank(1150, 0.35, 0.02, 1, 6), at + 1, 0, 0.45)
        s.add("shutter", i.clank(820, 0.5, 0.026, 2, 7), at + 1.09, 0, 0.45)
        s.add("shutter", i.wood(0.3, 2100, 0.008), at + 3, -4, -0.45)
    s.reverb("piano", 2.6, 0.32, 180, 5200, 0.03)
    s.reverb("strings", 3.0, 0.45)
    s.reverb("shutter", 2.6, 0.45, 400, 6000)
    s.reverb("beat", 2.0, 0.25, 50, 1500)
    s.reverb("pad", 2.6, 0.25)
    s.wobble("piano", 0.5)
    return {"main": master(s.mix({"pad": -26, "piano": -21, "strings": -25, "pulse": -27, "beat": -25, "shutter": -34}), -19, tone=(("floor", 70, -2), ("shelf", 3000, 5)))}
