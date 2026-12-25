"""Recipes for melee, machine and terminal sounds.

Weight comes from four layers that arrive in order: a click under 2 ms, a body
thump whose pitch falls, the struck material, then a short concrete tail. Each
recipe takes the variant index and its own random stream; variants move pitch,
timing and debris, never the role of the sound.
"""
from __future__ import annotations

from typing import Callable

import numpy as np

import dsp as d
from motif import MAJOR, MINOR

Recipe = Callable[[int, np.random.Generator], np.ndarray]
RECIPES: dict[str, tuple[Recipe, int, float]] = {}


def sound(name: str, variants: int, lufs: float) -> Callable[[Recipe], Recipe]:
    """`lufs` is the loudest 100 ms after levelling: the mix balance lives here, not in the game."""
    def register(recipe: Recipe) -> Recipe:
        RECIPES[name] = (recipe, variants, lufs)
        return recipe
    return register


# --- shared parts --------------------------------------------------------------

def click(rng: np.random.Generator, hz: float = 3200, length: float = 0.0035) -> np.ndarray:
    return d.highpass(d.noise(0.03, rng), hz) * d.decay(0.03, length, 0.0002) * 3


def thump(top: float, bottom: float, seconds: float, tau: float, bend: float = 0.02, grit: float = 2.2) -> np.ndarray:
    t = d.clock(seconds)
    pitch = bottom + (top - bottom) * np.exp(-t / bend)
    level = d.decay(seconds, tau, 0.0012)
    # Saturation stretches the tail, so the envelope is applied again after it; the grit
    # layer an octave and a half up keeps the punch on speakers that stop at 120 Hz.
    body = d.drive(d.osc(pitch, seconds, phase=0.4) * level, grit) * level ** 0.6
    knock = d.osc(pitch * 2.8, seconds, "triangle", partials=9) * d.decay(seconds, tau * 0.45, 0.0008)
    return d.fade(body * 0.55 + knock * 0.34, 0.0002, 0.03)


def crack(rng: np.random.Generator, seconds: float, low: float, high: float, tau: float) -> np.ndarray:
    return d.drive(d.bandpass(d.noise(seconds, rng), low, high) * d.decay(seconds, tau, 0.0004) * 3.4, 2.4) * 1.25


def clang(rng: np.random.Generator, base: float, seconds: float, tau: float, count: int = 12, tilt: float = 0.7) -> np.ndarray:
    modes = d.plate_modes(base, count, tau, rng, tilt)
    beating = [(f * 1.006, t * 0.9, a * 0.7) for f, t, a in modes[:5]]
    return d.modal(seconds, modes + beating, rng) * 0.6


def relay(rng: np.random.Generator, pitch: float = 1.0) -> np.ndarray:
    """Contact closes, bounces once, and the coil body answers."""
    body = d.modal(0.05, [(1850 * pitch, 0.006, 1), (3120 * pitch, 0.004, 0.8), (640 * pitch, 0.009, 0.7)], rng, 0.04)
    return d.layer(0.06, (click(rng, 2500, 0.0012), 0, -4), (body, 0.0003, -3), (click(rng, 3600, 0.0008), rng.uniform(0.007, 0.011), -11))


def servo(points: list[tuple[float, float]], seconds: float, rng: np.random.Generator, load: float = 1.0) -> np.ndarray:
    """Small geared motor: brush whine, its gear-mesh sidebands and bearing hiss."""
    speed = d.curve(seconds, points, log=True) * (1 + 0.006 * d.lowpass(d.noise(seconds, rng), 40) * 8)
    whine = d.fm(speed, 0.5, 1.4 * load, seconds) * 0.5 + d.osc(speed * 2.98, seconds, "sine") * 0.22 + d.osc(speed * 0.25, seconds, "square", partials=9) * 0.18
    hiss = d.bandpass(d.noise(seconds, rng), 2400, 6800) * (0.4 + 0.6 * (np.sin(d.TAU * np.cumsum(speed / 9) / d.SR) > 0)) * 0.5
    return d.bandpass(whine + hiss, 220, 7500) * d.fade(np.ones(len(speed)), 0.012, 0.03)


def swish(rng: np.random.Generator, seconds: float, centre: list[tuple[float, float]], peak: float, width: float = 0.75) -> np.ndarray:
    """Air: bell-shaped level around `peak`, two bands an octave apart so it has a front edge."""
    t = d.clock(seconds)
    rise, fall = peak * 0.42, (seconds - peak) * 0.36
    level = np.exp(-0.5 * ((t - peak) / np.where(t < peak, rise, fall)) ** 2)
    main = d.moving_band(d.noise(seconds, rng), centre, width, 256)
    edge = d.moving_band(d.noise(seconds, rng), [(a, f * 2.6) for a, f in centre], width * 0.6, 256)
    return d.fade((main + 0.45 * edge) * level * 3, 0.004, 0.02)


def shutter(rng: np.random.Generator, pitch: float = 1.0, gap: float = 0.062, wind: bool = True) -> np.ndarray:
    """Old mechanical SLR: mirror slaps up, curtain and mirror land together, spring rings, film winds on."""
    up = d.layer(0.09, (click(rng, 1900, 0.0018), 0, 0), (d.modal(0.08, [(410 * pitch, 0.012, 1), (980 * pitch, 0.009, 0.9), (2240 * pitch, 0.006, 0.7), (4100 * pitch, 0.003, 0.5)], rng, 0.03), 0, -3))
    down = d.layer(0.14, (click(rng, 1500, 0.0026), 0, 2), (d.modal(0.13, [(265 * pitch, 0.018, 1.2), (730 * pitch, 0.013, 1), (1650 * pitch, 0.009, 0.8), (3480 * pitch, 0.016, 0.28), (5230 * pitch, 0.012, 0.16)], rng, 0.03), 0, 0))
    curtain = d.moving_band(d.noise(gap, rng), [(0, 3000), (gap, 5200)], 0.5, 128) * 0.55
    out = d.layer(0.34, (up, 0, -2), (curtain, 0.004, -8), (down, gap, 0))
    if wind:
        d.place(out, servo([(0, 520), (0.03, 900), (0.13, 780)], 0.14, rng) * 0.17, gap + 0.035)
        d.place(out, relay(rng, 0.8) * 0.3, gap + 0.18)
    return out


def room(rng: np.random.Generator, tau: float, high: float = 5200) -> np.ndarray:
    return d.impulse(tau * 4.5, tau, rng, 160, high)


def chip(points: list[tuple[float, float, float]], rng: np.random.Generator, shape: str = "square", rate: float = 11025) -> np.ndarray:
    """Terminal beeper: (start, length, hz) tones through a small resonant speaker."""
    seconds = max(a + b for a, b, _ in points) + 0.05
    out = np.zeros(d.frames(seconds))
    for at, length, hz in points:
        tone = d.osc(hz * (1 + 0.002 * rng.uniform(-1, 1)), length, shape, partials=15) * d.adsr(length, 0.0012, 0.03, 0.55, min(0.02, length * 0.5))
        d.place(out, tone, at)
    out = d.bandpass(d.crush(out * 0.6, rate, 7), 420, 5200)
    return d.peak_eq(out, 1700, 6, 1.4)


# --- blades and air ------------------------------------------------------------

@sound("swing_light", 4, -23)
def swing_light(v: int, rng: np.random.Generator) -> np.ndarray:
    k = (1.0, 1.13, 0.9, 1.05)[v]
    air = swish(rng, 0.2, [(0, 620 * k), (0.07, 2500 * k), (0.2, 900 * k)], 0.065 + 0.006 * v)
    steel = d.modal(0.2, [(2740 * k, 0.05, 1), (4180 * k, 0.035, 0.6)], rng) * d.curve(0.2, [(0, 0), (0.07, 1), (0.2, 0)])
    return d.layer(0.21, (air, 0, 0), (steel, 0, -27))


@sound("swing_heavy", 3, -18)
def swing_heavy(v: int, rng: np.random.Generator) -> np.ndarray:
    k = (1.0, 0.9, 1.09)[v]
    air = swish(rng, 0.36, [(0, 210 * k), (0.15, 1250 * k), (0.36, 300 * k)], 0.145, 0.95)
    flutter = 1 + 0.35 * np.sin(d.TAU * 31 * d.clock(0.36) + v)
    low = d.osc(d.curve(0.36, [(0, 58), (0.15, 96), (0.36, 50)], True), 0.36) * d.curve(0.36, [(0, 0), (0.15, 1), (0.33, 0)])
    motor = servo([(0, 240 * k), (0.13, 760 * k), (0.3, 300 * k)], 0.31, rng) * d.curve(0.31, [(0, 0.2), (0.13, 1), (0.31, 0)])
    return d.layer(0.37, (air * flutter, 0, 0), (low, 0, -13), (motor, 0, -21))


@sound("dash_slash", 3, -14)
def dash_slash(v: int, rng: np.random.Generator) -> np.ndarray:
    k = (1.0, 1.08, 0.93)[v]
    air = swish(rng, 0.44, [(0, 480 * k), (0.09, 3600 * k), (0.2, 1500 * k), (0.44, 380 * k)], 0.09, 0.8)
    blade = d.modal(0.44, [(1960 * k, 0.12, 1), (3170 * k, 0.1, 0.7), (4720 * k, 0.07, 0.5), (3190 * k, 0.1, 0.6)], rng)
    blade *= d.curve(0.44, [(0, 0), (0.06, 0.2), (0.085, 1), (0.44, 0.7)])
    push = thump(150 * k, 52, 0.3, 0.075, 0.03)
    return d.layer(0.46, (air, 0, 0), (blade, 0, -19), (push, 0.045, -8), (relay(rng), 0.0, -14))


@sound("dodge", 3, -22)
def dodge(v: int, rng: np.random.Generator) -> np.ndarray:
    k = (1.0, 1.1, 0.92)[v]
    cloth = swish(rng, 0.27, [(0, 340 * k), (0.08, 900 * k), (0.27, 420 * k)], 0.07, 1.0)
    flap = d.bandpass(d.noise(0.27, rng), 700, 3800) * (0.5 + 0.5 * np.sin(d.TAU * 38 * d.clock(0.27))) * d.decay(0.27, 0.07, 0.02)
    step = thump(120, 62, 0.12, 0.03)
    return d.layer(0.28, (cloth, 0, 0), (flap, 0, -9), (step, 0.0, -7), (step * 0.6, 0.17, -9))


# --- hits ----------------------------------------------------------------------

@sound("hit_light", 4, -15)
def hit_light(v: int, rng: np.random.Generator) -> np.ndarray:
    k = (1.0, 1.07, 0.94, 1.12)[v]
    shell = clang(rng, 430 * k, 0.2, 0.05, 9)
    dry = d.layer(0.24, (click(rng), 0, -1), (thump(230 * k, 82 * k, 0.2, 0.05, 0.016), 0, 0),
        (crack(rng, 0.1, 800, 3400 * k, 0.018), 0.001, -4), (shell, 0.002, -10))
    return d.reverb(d.drive(dry, 1.4), room(rng, 0.045), 0.16)


@sound("hit_heavy", 4, -11)
def hit_heavy(v: int, rng: np.random.Generator) -> np.ndarray:
    k = (1.0, 0.92, 1.06, 0.97)[v]
    dry = d.layer(0.6, (click(rng, 2200, 0.005), 0, 1), (thump(185 * k, 47 * k, 0.5, 0.125, 0.024, 3.2), 0, 2),
        (crack(rng, 0.2, 380, 2800, 0.042), 0.001, -1), (crack(rng, 0.12, 1400, 6200, 0.02), 0.011 + 0.003 * v, -7),
        (clang(rng, 235 * k, 0.5, 0.13, 13), 0.003, -8), (d.grains(0.55, 9, rng, 1200, 5200, 0.05), 0, -15))
    return d.reverb(d.drive(dry, 1.7), room(rng, 0.085), 0.2)


@sound("hit_finisher", 3, -8)
def hit_finisher(v: int, rng: np.random.Generator) -> np.ndarray:
    k = (1.0, 0.93, 1.06)[v]
    blast = d.moving_band(d.noise(0.9, rng), [(0, 2600), (0.12, 900), (0.5, 240), (0.9, 150)], 1.5, 256) * d.decay(0.9, 0.17, 0.001) * 3
    sub = d.osc(d.curve(1.2, [(0, 88 * k), (0.09, 46 * k), (1.2, 29)], True), 1.2) * d.decay(1.2, 0.36, 0.004)
    dry = d.layer(1.45, (click(rng, 1600, 0.007), 0, 3), (thump(210 * k, 38, 0.8, 0.21, 0.03, 4.5), 0, 2), (sub, 0.01, -2), (blast, 0, 3),
        (crack(rng, 0.2, 1800, 8000, 0.03), 0.018, -6), (clang(rng, 164 * k, 1.2, 0.42, 16, 0.55), 0.004, -4),
        (d.grains(1.4, 34, rng, 900, 6400, 0.07, 0.016), 0, -10), (servo([(0, 1900), (0.35, 260)], 0.38, rng), 0.09, -19))
    return d.reverb(d.drive(dry, 1.9), room(rng, 0.24), 0.26)


@sound("hit_metal", 4, -14)
def hit_metal(v: int, rng: np.random.Generator) -> np.ndarray:
    k = (1.0, 1.14, 0.88, 1.05)[v]
    ring = clang(rng, 610 * k, 0.75, 0.24, 15, 0.35)
    dry = d.layer(0.78, (click(rng, 3000, 0.004), 0, 2), (thump(190, 90, 0.15, 0.03), 0, -5), (ring, 0, 0), (crack(rng, 0.06, 2500, 8000, 0.01), 0, -4))
    return d.reverb(dry, room(rng, 0.09, 7000), 0.18)


@sound("launch", 3, -16.5)
def launch(v: int, rng: np.random.Generator) -> np.ndarray:
    k = (1.0, 1.08, 0.94)[v]
    lift = swish(rng, 0.42, [(0, 380), (0.3, 3300 * k), (0.42, 4200 * k)], 0.12, 0.8)
    rise = d.osc(d.curve(0.4, [(0, 88 * k), (0.4, 390 * k)], True), 0.4, "triangle", partials=9) * d.decay(0.4, 0.13, 0.004)
    dry = d.layer(0.5, (click(rng), 0, 0), (thump(165, 66, 0.2, 0.05), 0, 1), (crack(rng, 0.12, 700, 3600, 0.022), 0, -3), (lift, 0.01, -4),
        (rise, 0.01, -8), (clang(rng, 380 * k, 0.35, 0.09, 9), 0.002, -13))
    return d.reverb(dry, room(rng, 0.07), 0.16)


@sound("slam", 3, -9)
def slam(v: int, rng: np.random.Generator) -> np.ndarray:
    k = (1.0, 0.94, 1.07)[v]
    rubble = d.lowpass(d.noise(0.9, rng), 900) * d.decay(0.9, 0.16, 0.006) * (0.6 + 0.4 * np.abs(d.lowpass(d.noise(0.9, rng), 24) * 9))
    dry = d.layer(1.15, (click(rng, 1200, 0.007), 0, 1), (thump(125 * k, 33, 0.9, 0.26, 0.035, 3.8), 0, 4), (crack(rng, 0.25, 240, 1900, 0.06), 0, 0),
        (rubble, 0.01, 1), (d.grains(1.1, 28, rng, 500, 3000, 0.08, 0.011), 0, -10), (clang(rng, 118 * k, 0.8, 0.2, 10), 0.004, -11))
    return d.reverb(d.drive(dry, 1.8), room(rng, 0.17, 3600), 0.25)


@sound("guard_break", 3, -9)
def guard_break(v: int, rng: np.random.Generator) -> np.ndarray:
    k = (1.0, 1.06, 0.92)[v]
    shards = d.grains(1.0, 46, rng, 2200, 8600, 0.012, 0.03, 1.7)
    split = d.modal(0.8, [(1370 * k, 0.16, 1), (1391 * k, 0.15, 0.8), (2230 * k, 0.12, 0.8), (3560 * k, 0.09, 0.6), (5110 * k, 0.06, 0.5)], rng)
    die = d.osc(d.curve(0.55, [(0, 620), (0.12, 280), (0.55, 70)], True), 0.55, "saw", partials=18) * d.decay(0.55, 0.16) * (np.sin(d.TAU * 27 * d.clock(0.55)) > -0.35)
    dry = d.layer(1.05, (click(rng, 2600, 0.006), 0, 4), (thump(240, 44, 0.45, 0.11, 0.022, 3.6), 0, 2), (crack(rng, 0.16, 1500, 9000, 0.03), 0.001, 1),
        (split, 0.002, -9), (shards, 0, -4), (d.lowpass(die, 2600), 0.03, -11), (relay(rng, 0.7), 0.2, -6), (relay(rng, 0.9), 0.31, -9))
    return d.reverb(d.drive(dry, 1.5), room(rng, 0.13, 7500), 0.22)


# --- camera --------------------------------------------------------------------

@sound("shutter_push", 3, -16.5)
def shutter_push(v: int, rng: np.random.Generator) -> np.ndarray:
    k = (1.0, 1.04, 0.95)[v]
    flash = d.fm(d.curve(0.32, [(0, 5200), (0.32, 2100)], True), 1.41, 0.8, 0.32) * d.decay(0.32, 0.07, 0.002)
    puff = d.bandpass(d.noise(0.25, rng), 90, 700) * d.decay(0.25, 0.05, 0.004) * 2.5
    dry = d.layer(0.42, (shutter(rng, k), 0, 0), (thump(135, 58, 0.25, 0.06), 0.062, -2), (puff, 0.064, -4), (flash, 0.062, -25))
    return d.reverb(dry, room(rng, 0.05), 0.14)


@sound("shutter_perfect", 2, -11)
def shutter_perfect(v: int, rng: np.random.Generator) -> np.ndarray:
    """The one bright sound in a fight: a bell on the motif's fifth over a falling sub."""
    root = d.midi(74 + v * 0.12)
    t = d.clock(1.5)
    bell = d.modal(1.5, [(root, 0.62, 1), (root * 1.4983, 0.5, 0.75), (root * 2.0, 0.42, 0.6), (root * 2.76, 0.3, 0.55), (root * 2.768, 0.3, 0.4),
        (root * 4.07, 0.18, 0.4), (root * 5.43, 0.11, 0.3), (root * 8.2, 0.05, 0.2)], rng)
    halo = d.fm(root * 2, 3.503, 1.6 * np.exp(-t / 0.3), 1.5) * d.decay(1.5, 0.45, 0.01)
    drop = d.osc(d.curve(1.1, [(0, 118), (0.1, 62), (1.1, 31)], True), 1.1) * d.decay(1.1, 0.34, 0.004)
    dry = d.layer(1.5, (shutter(rng, 1.12, 0.045, False), 0, 2), (click(rng, 4200, 0.004), 0.045, 3), (bell, 0.045, -5), (halo, 0.045, -17),
        (d.drive(drop, 1.8), 0.05, -3), (d.moving_band(d.noise(0.7, rng), [(0, 7000), (0.7, 700)], 0.6) * d.decay(0.7, 0.16), 0.047, -8))
    return d.reverb(dry, room(rng, 0.3, 9000), 0.22)


@sound("shutter_empty", 2, -24)
def shutter_empty(v: int, rng: np.random.Generator) -> np.ndarray:
    dry = d.modal(0.09, [(1290, 0.007, 1), (2610, 0.005, 0.7), (740, 0.01, 0.6)], rng, 0.05)
    spring = d.modal(0.22, [(3350 + 60 * v, 0.045, 1), (3391 + 60 * v, 0.04, 0.8)], rng)
    return d.layer(0.26, (click(rng, 2600, 0.0014), 0, 0), (dry, 0, 0), (spring, 0.003, -20), (dry * 0.6, 0.085, -4))


@sound("evidence", 2, -16.5)
def evidence(v: int, rng: np.random.Generator) -> np.ndarray:
    """A name goes back on the register: shutter, film advance, then the motif's last two notes."""
    out = d.layer(1.35, (shutter(rng, 0.96, 0.07, False), 0, 0), (servo([(0, 420), (0.04, 760), (0.3, 700), (0.34, 380)], 0.35, rng), 0.12, -17))
    for i in range(7):
        d.place(out, relay(rng, 1.3) * d.db(-17), 0.14 + i * 0.045)
    for at, step in ((0.44, MAJOR[1]), (0.62, MAJOR[0] + 12)):
        hz = d.midi(62 + step)
        tone = d.fm(hz, 2.0, 1.5 * np.exp(-d.clock(0.7) / 0.12), 0.7) * d.decay(0.7, 0.21, 0.004) + 0.4 * d.osc(hz, 0.7) * d.decay(0.7, 0.28, 0.01)
        d.place(out, tone * d.db(-11), at)
    return d.reverb(out, room(rng, 0.16), 0.2)


@sound("photo_snap", 2, -20)
def photo_snap(v: int, rng: np.random.Generator) -> np.ndarray:
    """The same camera in peacetime: no blast of air, the film winds on unhurried."""
    out = d.layer(0.62, (shutter(rng, 1.0 + 0.04 * v, 0.07, False), 0, 0), (servo([(0, 380), (0.05, 700), (0.26, 660), (0.3, 340)], 0.31, rng), 0.13, -16))
    for i in range(6):
        d.place(out, relay(rng, 1.35) * d.db(-17), 0.15 + i * 0.045)
    return d.place(out, relay(rng, 0.8) * d.db(-9), 0.44)


# --- enemies -------------------------------------------------------------------

@sound("enemy_telegraph", 2, -15)
def enemy_telegraph(v: int, rng: np.random.Generator) -> np.ndarray:
    """Must read under everything else: hard relay, then a tritone alarm that climbs until the strike."""
    n = 0.46
    climb = d.curve(n, [(0, 1.0), (0.3, 1.06), (n, 1.32)], True)
    pulse = 0.55 + 0.45 * np.sign(np.sin(d.TAU * np.cumsum(d.curve(n, [(0, 13), (n, 30)])) / d.SR))
    pulse = d.lowpass(pulse, 260)
    base = 740 * (1 + 0.03 * v)
    alarm = d.osc(base * climb, n, "square", partials=11) + 0.8 * d.osc(base * 1.4142 * climb, n, "square", partials=9)
    alarm = d.bandpass(alarm * pulse, 500, 4600) * d.curve(n, [(0, 0.75), (0.05, 0.5), (0.36, 0.9), (0.43, 1), (n, 0)])
    return d.reverb(d.layer(0.5, (relay(rng, 0.85), 0, 3), (alarm, 0.004, -5), (servo([(0, 300), (n, 1250)], n, rng), 0, -15)), room(rng, 0.05), 0.12)


@sound("enemy_attack", 3, -14)
def enemy_attack(v: int, rng: np.random.Generator) -> np.ndarray:
    k = (1.0, 0.9, 1.1)[v]
    dry = d.layer(0.42, (servo([(0, 260 * k), (0.07, 1150 * k), (0.2, 420 * k)], 0.22, rng, 1.6), 0, -7),
        (swish(rng, 0.32, [(0, 260), (0.1, 1150 * k), (0.32, 280)], 0.1, 0.95), 0, 0), (thump(105 * k, 48, 0.25, 0.06), 0.09, -1),
        (clang(rng, 290 * k, 0.25, 0.05, 8), 0.1, -13), (relay(rng, 0.6), 0, -6))
    return d.reverb(d.drive(dry, 1.6), room(rng, 0.06), 0.15)


@sound("enemy_down", 3, -12)
def enemy_down(v: int, rng: np.random.Generator) -> np.ndarray:
    k = (1.0, 0.88, 1.1)[v]
    n = 1.05
    t = d.clock(n)
    pitch = d.curve(n, [(0, 430 * k), (0.16, 330 * k), (0.62, 96 * k), (n, 24)], True)
    gate = d.lowpass((np.sin(d.TAU * np.cumsum(d.curve(n, [(0, 46), (n, 7)])) / d.SR) > -0.5).astype(float), 300)
    motor = d.lowpass(d.osc(pitch, n, "saw", partials=24) * gate, 2400) * np.exp(-t / 0.55)
    dry = d.layer(1.35, (motor, 0, -6), (d.fm(pitch * 2.01, 0.5, 2.0, n) * gate * np.exp(-t / 0.4), 0, -13), (relay(rng, 0.6), 0.0, -2), (relay(rng, 0.7), 0.21, -6),
        (thump(118 * k, 40, 0.5, 0.12, 0.03, 3), 0.64, 2), (clang(rng, 172 * k, 0.6, 0.16, 12), 0.642, -7), (crack(rng, 0.2, 300, 2400, 0.05), 0.64, -5),
        (d.grains(0.65, 18, rng, 800, 4200, 0.02), 0.68, -9), (crack(rng, 0.03, 3000, 9000, 0.004), 0.31, -9), (crack(rng, 0.03, 3000, 9000, 0.004), 0.37, -12))
    return d.reverb(d.drive(dry, 1.5), room(rng, 0.13), 0.2)


@sound("dismantle", 2, -12)
def dismantle(v: int, rng: np.random.Generator) -> np.ndarray:
    out = np.zeros(d.frames(1.2))
    for i in range(5):
        at = 0.02 + i * (0.047 - 0.003 * v)
        d.place(out, relay(rng, 0.75 + 0.06 * i), at, 1.1)
        d.place(out, clang(rng, 520 + 30 * i, 0.06, 0.012, 6), at, 0.7)
    hiss = d.bandpass(d.noise(0.4, rng), 1800, 7800) * d.decay(0.4, 0.09, 0.006)
    twist = servo([(0, 210), (0.2, 640), (0.24, 200)], 0.26, rng, 2)
    parts = d.layer(1.2, (twist, 0.02, -11), (hiss, 0.3, -5), (thump(170, 52, 0.4, 0.09, 0.02, 3.4), 0.29, 2), (crack(rng, 0.15, 500, 4200, 0.03), 0.29, -1),
        (clang(rng, 260, 0.7, 0.17, 13), 0.292, -5))
    for i, at in enumerate((0.56, 0.69, 0.77, 0.82)):
        d.place(parts, d.modal(0.18, [(2150 + 90 * v, 0.05, 1), (3480, 0.035, 0.7), (5320, 0.02, 0.4)], rng, 0.04), at, 0.42 * 0.66 ** i)
    return d.reverb(d.drive(out + parts, 1.4), room(rng, 0.1), 0.18)


# --- the player ----------------------------------------------------------------

@sound("player_hurt", 3, -12)
def player_hurt(v: int, rng: np.random.Generator) -> np.ndarray:
    """Dull and close, unlike every hit the player lands; the visor glitches after it."""
    k = (1.0, 0.93, 1.08)[v]
    glitch = d.crush(d.osc(d.curve(0.14, [(0, 1450), (0.14, 380)], True), 0.14, "square", partials=9) * (rng.uniform(0, 1, 7)[(d.clock(0.14) * 49).astype(int)] > 0.35), 6000, 5)
    dry = d.layer(0.42, (thump(150 * k, 56, 0.35, 0.085, 0.02, 2.6), 0, 3), (crack(rng, 0.12, 200, 1300, 0.03), 0, 0), (click(rng, 1400, 0.004), 0, -6),
        (d.bandpass(glitch, 500, 4200), 0.035, -13))
    return d.reverb(d.lowpass(dry, 4200), room(rng, 0.04, 2400), 0.12)


@sound("player_down", 1, -11)
def player_down(v: int, rng: np.random.Generator) -> np.ndarray:
    fall = d.osc(d.curve(1.5, [(0, 294), (0.5, 233), (1.5, 73)], True), 1.5, "triangle", partials=9) * d.decay(1.5, 0.6, 0.02)
    whine = d.osc(d.curve(1.3, [(0, 2300), (1.3, 420)], True), 1.3) * d.decay(1.3, 0.5, 0.05)
    dry = d.layer(1.9, (thump(140, 38, 0.8, 0.2, 0.03, 3.5), 0, 3), (crack(rng, 0.2, 180, 1500, 0.05), 0, 0), (d.lowpass(fall, 1500), 0.02, -8), (whine, 0.05, -27),
        (thump(72, 40, 0.4, 0.09), 0.62, -1), (thump(68, 38, 0.4, 0.09), 0.82, -5), (thump(64, 36, 0.4, 0.1), 1.35, -7), (relay(rng, 0.5), 1.58, -7))
    return d.reverb(d.lowpass(dry, 5200), room(rng, 0.3, 2600), 0.26)


# --- pickups and flow ----------------------------------------------------------

@sound("pickup_part", 3, -21)
def pickup_part(v: int, rng: np.random.Generator) -> np.ndarray:
    k = (1.0, 1.12, 0.9)[v]
    nut = [(1980 * k, 0.045, 1), (3240 * k, 0.03, 0.8), (5070 * k, 0.02, 0.5)]
    return d.layer(0.26, (d.modal(0.2, nut, rng), 0, 0), (d.modal(0.2, [(f * 1.335, t, a) for f, t, a in nut], rng), 0.062, 0), (click(rng, 3800, 0.001), 0, -6), (relay(rng, 1.2), 0.062, -9))


@sound("pickup_film", 2, -20)
def pickup_film(v: int, rng: np.random.Generator) -> np.ndarray:
    hz = d.midi(81 + 2 * v)
    tone = d.fm(hz, 3.0, 0.9 * np.exp(-d.clock(0.4) / 0.06), 0.4) * d.decay(0.4, 0.1, 0.003)
    out = d.layer(0.46, (d.modal(0.12, [(820, 0.014, 1), (1510, 0.011, 0.8), (2680, 0.008, 0.5)], rng, 0.05), 0, -1), (tone, 0.09, -2))
    for i in range(6):
        d.place(out, click(rng, 2400, 0.001) * d.db(-9 - i), 0.03 + i * 0.012)
    return out


@sound("wave_start", 1, -13)
def wave_start(v: int, rng: np.random.Generator) -> np.ndarray:
    horn = np.zeros(d.frames(1.0))
    for cents, note in ((0, 45), (9, 45), (-8, 52), (4, 51)):
        horn += d.osc(d.midi(note) * 2 ** (cents / 1200) * d.curve(1.0, [(0, 0.94), (0.06, 1), (0.8, 1), (1.0, 0.95)]), 1.0, "saw", phase=rng.uniform(0, 6), partials=30)
    horn = d.shape_spectrum(horn * 0.3, lambda t, hz: 1 / (1 + (hz / (500 + 2300 * np.clip(t / 0.12, 0, 1) * np.exp(-t / 0.7))) ** 4), 256)
    horn *= d.adsr(1.0, 0.03, 0.4, 0.6, 0.3)
    dry = d.layer(1.3, (relay(rng, 0.5), 0, 4), (thump(110, 46, 0.3, 0.07), 0, -2), (d.drive(horn, 2.2), 0.05, -3), (clang(rng, 210, 0.4, 0.1, 9), 0.0, -12))
    return d.reverb(dry, room(rng, 0.36, 3800), 0.3)


@sound("boss_intro", 1, -9)
def boss_intro(v: int, rng: np.random.Generator) -> np.ndarray:
    n = 3.0
    braam = np.zeros(d.frames(n))
    for note, cents in ((26, 0), (26, 11), (38, -9), (38, 7), (45, 3), (46, -4)):
        braam += d.osc(d.midi(note) * 2 ** (cents / 1200) * d.curve(n, [(0, 1.02), (0.3, 1), (n, 0.985)]), n, "saw", phase=rng.uniform(0, 6), partials=60)
    braam = d.shape_spectrum(braam * 0.16, lambda t, hz: 1 / (1 + (hz / (180 + 2600 * np.minimum(1, t / 0.16) * np.exp(-t / 0.75))) ** 4), 512) * d.adsr(n, 0.05, 1.3, 0.35, 1.0)
    groan = d.fm(d.curve(1.8, [(0, 190), (0.6, 240), (1.8, 105)], True), 1.37, 3.4, 1.8) * d.adsr(1.8, 0.3, 0.8, 0.4, 0.6)
    dry = d.layer(n + 0.1, (click(rng, 1500, 0.008), 0, 2), (thump(130, 29, 1.4, 0.4, 0.04, 4), 0, 5), (d.drive(braam, 3), 0.015, 2), (d.bandpass(groan, 150, 2600), 0.35, -14),
        (clang(rng, 92, 2.4, 0.7, 14, 0.5), 0.005, -8), (d.grains(1.8, 24, rng, 600, 3600, 0.15), 0, -14), (thump(96, 30, 0.9, 0.25, 0.04, 3), 1.52, 1), (relay(rng, 0.5), 2.2, -6))
    return d.reverb(d.drive(dry, 1.4), d.impulse(2.2, 0.55, rng, 120, 4200, 0.012, True), 0.3)


@sound("encounter_snap", 1, -12)
def encounter_snap(v: int, rng: np.random.Generator) -> np.ndarray:
    """1.1 s, cut to the picture: shutter 0.00, frozen print, burn-through 0.16-0.62, visor latches, weapon 1.02."""
    t = d.clock(0.52)
    burn = d.moving_band(d.noise(0.52, rng), [(0, 700), (0.3, 1900), (0.52, 4200)], 0.9) * np.clip(t / 0.3, 0, 1) ** 1.4 * 1.8
    sparks = np.zeros(len(t))
    for _ in range(60):
        at = 0.5 * rng.uniform(0, 1) ** 0.6
        d.place(sparks, click(rng, rng.uniform(1500, 5000), rng.uniform(0.0006, 0.002)), at, rng.uniform(0.15, 0.9))
    rise_n = 0.62
    rise = sum(d.osc(d.midi(note) * d.curve(rise_n, [(0, 0.5), (rise_n, 1.0)], True), rise_n, "saw", phase=rng.uniform(0, 6), partials=30) for note in (50, 57, 62.12))
    rise = d.shape_spectrum(rise * 0.25, lambda at, hz: 1 / (1 + (hz / (260 + 5200 * (at / rise_n).clip(0, 1) ** 2)) ** 4), 256) * d.curve(rise_n, [(0, 0), (rise_n * 0.96, 1), (rise_n, 0)])
    dry = d.layer(1.62, (shutter(rng, 1.0, 0.058, False), 0, 3), (thump(120, 44, 0.4, 0.09), 0.058, 0), (burn, 0.14, 3), (sparks, 0.16, 1), (rise, 0.4, 5),
        (servo([(0, 300), (0.12, 980), (0.2, 900), (0.24, 400)], 0.26, rng), 0.55, -3), (relay(rng, 0.6), 0.62, 7), (relay(rng, 0.72), 0.75, 7), (relay(rng, 0.85), 0.86, 8),
        (clang(rng, 480, 0.5, 0.14, 12, 0.45), 1.02, 0), (thump(180, 42, 0.55, 0.15, 0.025, 3.5), 1.02, 8), (crack(rng, 0.14, 900, 6000, 0.03), 1.02, 4))
    return d.fade(d.reverb(dry, d.impulse(0.9, 0.2, rng, 160, 6500, 0.006, True), 0.22), 0.0004, 0.2)


# --- charging ------------------------------------------------------------------

@sound("charge_loop", 1, -26)
def charge_loop(v: int, rng: np.random.Generator) -> np.ndarray:
    """Exactly one second and only whole-hertz partials, so the wrap is mathematically silent."""
    t = d.clock(1.0)
    hum = sum(a * np.sin(d.TAU * f * t + p) for f, a, p in ((55, 1.0, 0), (110, 0.8, 1), (165, 0.35, 2), (221, 0.4, 0.5), (442, 0.22, 3), (663, 0.12, 1.4), (1326, 0.06, 2.2)))
    wave_ = hum * (0.78 + 0.22 * np.sin(d.TAU * 12 * t)) + 0.16 * np.sin(d.TAU * 1760 * t + 1.8 * np.sin(d.TAU * 55 * t)) * (0.5 + 0.5 * np.sin(d.TAU * 24 * t))
    spectrum = np.zeros(len(t) // 2 + 1, complex)
    band = np.arange(1500, 6000)
    spectrum[band] = np.exp(1j * rng.uniform(0, d.TAU, len(band))) * 9 / np.sqrt(band / 1500)
    return wave_ * 0.35 + np.fft.irfft(spectrum, len(t)) * (0.6 + 0.4 * np.sin(d.TAU * 24 * t))


@sound("charge_ready", 1, -16)
def charge_ready(v: int, rng: np.random.Generator) -> np.ndarray:
    hz = d.midi(86)
    ping = d.modal(0.5, [(hz, 0.13, 1), (hz * 2.76, 0.06, 0.5), (hz * 1.5, 0.1, 0.4)], rng)
    return d.reverb(d.layer(0.5, (relay(rng, 0.9), 0, 3), (ping, 0.004, -1), (thump(210, 110, 0.12, 0.03), 0, -6)), room(rng, 0.08), 0.15)


# --- shared minigame feedback --------------------------------------------------

@sound("game_touch", 3, -27)
def game_touch(v: int, rng: np.random.Generator) -> np.ndarray:
    k = (1.0, 1.08, 0.93)[v]
    return d.layer(0.09, (d.modal(0.08, [(560 * k, 0.009, 1), (1310 * k, 0.006, 0.7), (2470 * k, 0.004, 0.4)], rng), 0, 0), (click(rng, 2200, 0.0012), 0, -5))


@sound("game_score", 3, -19)
def game_score(v: int, rng: np.random.Generator) -> np.ndarray:
    """A ticket stamp coming down, then the counter rings one step of the motif."""
    hz = d.midi(74 + (0, 3, 5)[v])
    ring = d.modal(0.5, [(hz, 0.11, 1), (hz * 2.0, 0.07, 0.35), (hz * 2.76, 0.05, 0.4), (hz * 5.4, 0.02, 0.2)], rng)
    return d.reverb(d.layer(0.5, (thump(190, 92, 0.14, 0.03), 0, 0), (crack(rng, 0.05, 700, 3400, 0.009), 0, -7), (ring, 0.012, -5), (relay(rng, 1.1), 0.05, -10)), room(rng, 0.06), 0.14)


@sound("small_win", 1, -20)
def small_win(v: int, rng: np.random.Generator) -> np.ndarray:
    """One step of something longer: the first two notes of the motif, and no more."""
    out = np.zeros(d.frames(0.8))
    for i, step in enumerate(MAJOR[:2]):
        hz = d.midi(72 + step)
        d.place(out, d.modal(0.55, [(hz, 0.16, 1), (hz * 2.0, 0.09, 0.35), (hz * 2.76, 0.05, 0.3), (hz * 5.4, 0.02, 0.15)], rng), 0.13 * i, 0.8 + 0.2 * i)
    return d.reverb(out, room(rng, 0.08), 0.16)


@sound("game_miss", 2, -20)
def game_miss(v: int, rng: np.random.Generator) -> np.ndarray:
    slack = d.osc(d.curve(0.3, [(0, 233 - 14 * v), (0.3, 139 - 9 * v)], True), 0.3, "triangle", partials=9) * d.decay(0.3, 0.08, 0.004)
    return d.reverb(d.layer(0.34, (thump(130, 70, 0.14, 0.035), 0, 0), (slack, 0.004, -3), (relay(rng, 0.5), 0, -5), (clang(rng, 210, 0.2, 0.035, 7), 0.03, -14)), room(rng, 0.05, 3000), 0.12)


# --- boots ---------------------------------------------------------------------
# Heard more than anything else in the park, so they stay short, dull and low.

def heel(rng: np.random.Generator, k: float, top: float = 150, tau: float = 0.016) -> np.ndarray:
    return d.lowpass(thump(top * k, 74 * k, 0.09, tau, 0.012, 1.4), 1900)


@sound("step_stone", 4, -30)
def step_stone(v: int, rng: np.random.Generator) -> np.ndarray:
    k = (1.0, 1.07, 0.94, 1.03)[v]
    sole = crack(rng, 0.05, 800, 3600 * k, 0.009)
    return d.layer(0.16, (heel(rng, k), 0, 0), (sole, 0.001, -7), (d.lowpass(crack(rng, 0.06, 600, 2600, 0.014), 3000), 0.034 + 0.004 * v, -12), (d.grains(0.14, 5, rng, 1800, 5200, 0.02, 0.004), 0, -17))


@sound("step_dirt", 4, -31)
def step_dirt(v: int, rng: np.random.Generator) -> np.ndarray:
    k = (1.0, 0.93, 1.06, 0.97)[v]
    crunch = d.bandpass(d.noise(0.13, rng), 700, 3400 * k) * d.decay(0.13, 0.026, 0.004) * (0.4 + 0.6 * (d.lowpass(np.abs(d.noise(0.13, rng)), 160) * 4))
    return d.layer(0.2, (heel(rng, k, 118, 0.02), 0, 0), (crunch, 0.002, -4), (d.grains(0.18, 14, rng, 900, 4200, 0.01, 0.005), 0, -9))


@sound("step_sand", 4, -33)
def step_sand(v: int, rng: np.random.Generator) -> np.ndarray:
    k = (1.0, 1.1, 0.92, 1.04)[v]
    push = d.bandpass(d.noise(0.2, rng), 380, 2300 * k) * d.decay(0.2, 0.042, 0.014)
    return d.layer(0.22, (heel(rng, k, 96, 0.024), 0, -4), (push, 0, 0), (d.highpass(push, 1500), 0.05, -9))


@sound("step_metal", 4, -29.5)
def step_metal(v: int, rng: np.random.Generator) -> np.ndarray:
    k = (1.0, 1.09, 0.93, 1.04)[v]
    ring = d.lowpass(clang(rng, 205 * k, 0.34, 0.055, 9, 0.75), 3200)
    return d.layer(0.36, (heel(rng, k, 165), 0, 0), (ring, 0.001, -6), (click(rng, 2100, 0.002), 0, -10), (clang(rng, 610 * k, 0.12, 0.018, 5), 0.04, -19))


@sound("step_wood", 4, -30)
def step_wood(v: int, rng: np.random.Generator) -> np.ndarray:
    k = (1.0, 1.08, 0.92, 1.04)[v]
    board = d.modal(0.16, [(196 * k, 0.03, 1), (412 * k, 0.019, 0.5), (873 * k, 0.01, 0.28)], rng)
    return d.layer(0.18, (heel(rng, k), 0, -2), (board, 0, 0), (crack(rng, 0.03, 900, 3000, 0.006), 0, -12))


@sound("step_wet", 4, -28.5)
def step_wet(v: int, rng: np.random.Generator) -> np.ndarray:
    k = (1.0, 1.12, 0.9, 1.05)[v]
    slap = d.moving_band(d.noise(0.26, rng), [(0, 700 * k), (0.03, 2500 * k), (0.26, 1100)], 1.3) * d.decay(0.26, 0.05, 0.003)
    drops = [(d.osc(d.curve(0.05, [(0, hz), (0.05, hz * 1.7)], True), 0.05) * d.decay(0.05, 0.012, 0.002), at, -15) for hz, at in zip(rng.uniform(620, 1500, 4), rng.uniform(0.05, 0.19, 4))]
    return d.layer(0.3, (heel(rng, k, 120), 0, -3), (slap, 0, 0), *drops)


# --- sticker machine -----------------------------------------------------------

@sound("sticker_stamp", 4, -21)
def sticker_stamp(v: int, rng: np.random.Generator) -> np.ndarray:
    """Rubber on a wooden block: it slaps the paper, the desk answers, then it peels off the ink."""
    k = (1.0, 1.09, 0.92, 1.04)[v]
    slap = d.bandpass(d.noise(0.05, rng), 650, 3000 * k) * d.decay(0.05, 0.007, 0.0006) * 3
    block = d.modal(0.12, [(265 * k, 0.022, 1), (610 * k, 0.013, 0.7), (1240 * k, 0.006, 0.35)], rng, 0.05)
    peel = d.bandpass(d.noise(0.045, rng), 1800, 5200) * d.curve(0.045, [(0, 0), (0.03, 1), (0.045, 0)])
    return d.layer(0.2, (thump(185 * k, 84 * k, 0.13, 0.026), 0, 0), (slap, 0, 3), (block, 0.001, -4), (peel, (0.085, 0.074, 0.096, 0.08)[v], -19))


@sound("sticker_print", 2, -24)
def sticker_print(v: int, rng: np.random.Generator) -> np.ndarray:
    """The head crosses the paper line by line while the roller pulls it on."""
    n = 0.6
    out = np.zeros(d.frames(n))
    line = 0.092 + 0.006 * v
    for i in range(6):
        k = 1 + 0.035 * ((i + v) % 3 - 1)
        ticks = 0.6 + 0.4 * (np.sin(d.TAU * 118 * k * d.clock(0.066)) > 0)
        buzz = d.bandpass(d.osc(236 * k, 0.066, "saw", partials=24) * 0.5 + d.noise(0.066, rng) * 1.2, 520, 4200) * ticks
        d.place(out, d.fade(buzz, 0.004, 0.012), 0.012 + i * line, 0.8)
    roller = servo([(0, 210), (0.06, 330), (0.5, 345), (n, 190)], n, rng) * 0.3
    return d.layer(n, (relay(rng, 0.7), 0, -13), (out, 0, 0), (roller, 0, -4))


@sound("sticker_drop", 2, -23)
def sticker_drop(v: int, rng: np.random.Generator) -> np.ndarray:
    """Card slides off the roller and knocks on the bottom of the tray, then once more, softer."""
    k = (1.0, 0.93)[v]
    slide = swish(rng, 0.13, [(0, 1500), (0.13, 2600)], 0.075, 0.6)
    tray = d.modal(0.16, [(390 * k, 0.026, 1), (845 * k, 0.017, 0.6), (1730 * k, 0.008, 0.3)], rng, 0.04)
    flap = d.bandpass(d.noise(0.04, rng), 900, 3800) * d.decay(0.04, 0.007) * 2.2
    return d.layer(0.36, (slide, 0, -9), (thump(165 * k, 92 * k, 0.12, 0.022), 0.1, -2), (tray, 0.1, -3), (flap, 0.1, -4), (tray, 0.1 + 0.075 * k, -13), (flap, 0.1 + 0.075 * k, -14))


@sound("pen_loop", 1, -31)
def pen_loop(v: int, rng: np.random.Generator) -> np.ndarray:
    """Felt tip on photo paper. One second of whole-hertz partials, so the wrap cannot be heard."""
    t = d.clock(1.0)
    band = np.arange(700, 6200)
    spectrum = np.zeros(len(t) // 2 + 1, complex)
    spectrum[band] = np.exp(1j * rng.uniform(0, d.TAU, len(band))) * np.exp(-0.5 * (np.log2(band / 2100) / 0.75) ** 2)
    grain = np.zeros(len(t) // 2 + 1, complex)
    slow = np.arange(9, 46)
    grain[slow] = np.exp(1j * rng.uniform(0, d.TAU, len(slow)))
    rough = np.fft.irfft(grain, len(t))
    return np.fft.irfft(spectrum, len(t)) * (1 + 0.3 * rough / np.std(rough)).clip(0.25)


@sound("record_out", 4, -30)
def record_out(v: int, rng: np.random.Generator) -> np.ndarray:
    """One small lamp behind one name goes off: a felt-covered key, the wire cooling down, nothing else."""
    k = (1.0, 0.94, 1.05, 0.9)[v]
    key = d.modal(0.07, [(300 * k, 0.012, 1), (790 * k, 0.007, 0.5), (1720 * k, 0.004, 0.2)], rng, 0.05)
    wire = d.osc(d.curve(0.2, [(0, 880 * k), (0.06, 700 * k), (0.2, 415 * k)], True), 0.2) * d.decay(0.2, 0.045, 0.004)
    return d.layer(0.22, (key, 0, 0), (click(rng, 1500, 0.001), 0, -9), (wire, 0.006, -9))


# --- terminal ------------------------------------------------------------------

@sound("ui_move", 4, -33)
def ui_move(v: int, rng: np.random.Generator) -> np.ndarray:
    k = (1.0, 1.05, 0.95, 1.02)[v]
    return d.layer(0.06, (d.modal(0.05, [(1460 * k, 0.004, 1), (2920 * k, 0.0026, 0.5), (620 * k, 0.005, 0.5)], rng), 0, 0), (click(rng, 3000, 0.0007), 0, -7))


@sound("ui_confirm", 3, -26)
def ui_confirm(v: int, rng: np.random.Generator) -> np.ndarray:
    key = d.layer(0.2, (d.modal(0.07, [(390, 0.009, 1), (1130, 0.006, 0.8), (2480, 0.004, 0.5)], rng, 0.05), 0, 0), (click(rng, 2000, 0.0012), 0, -2), (relay(rng, 1.1), 0.075, -13))
    return d.layer(0.24, (key, 0, 0), (chip([(0, 0.035, d.midi(74)), (0.038, 0.07, d.midi(81))], rng), 0.008, -8))


@sound("ui_back", 2, -27)
def ui_back(v: int, rng: np.random.Generator) -> np.ndarray:
    key = d.modal(0.08, [(310, 0.011, 1), (870, 0.008, 0.7), (1960, 0.004, 0.4)], rng, 0.05)
    return d.layer(0.22, (key, 0, 0), (click(rng, 1700, 0.0012), 0, -4), (chip([(0, 0.035, d.midi(74)), (0.038, 0.06, d.midi(67))], rng), 0.006, -9))


@sound("ui_deny", 2, -23)
def ui_deny(v: int, rng: np.random.Generator) -> np.ndarray:
    buzz = chip([(0, 0.085, 139), (0.115, 0.13, 131)], rng, rate=8000) + d.lowpass(chip([(0, 0.085, 98), (0.115, 0.13, 92)], rng), 900) * 0.8
    return d.layer(0.32, (buzz, 0.002, 0), (relay(rng, 0.55), 0, -4), (relay(rng, 0.5), 0.115, -6))


@sound("ui_open", 2, -25)
def ui_open(v: int, rng: np.random.Generator) -> np.ndarray:
    """Tube warming up: relay, a short degauss wobble, scan-line whine settling."""
    n = 0.34
    wobble = d.osc(100.0, n, "triangle", partials=7) * (1 + 0.6 * np.sin(d.TAU * 9 * d.clock(n))) * d.decay(n, 0.09, 0.004)
    whine = d.osc(d.curve(n, [(0, 1900), (0.1, 5400), (n, 6100)], True), n) * d.curve(n, [(0, 0), (0.05, 1), (n, 0)])
    return d.layer(0.38, (relay(rng, 0.65 + 0.05 * v), 0, 2), (thump(130, 62, 0.16, 0.04), 0, -3), (wobble, 0.005, -6), (whine, 0.01, -30), (chip([(0, 0.025, d.midi(69)), (0.05, 0.025, d.midi(69))], rng), 0.12, -14))


@sound("ui_unlock", 1, -20)
def ui_unlock(v: int, rng: np.random.Generator) -> np.ndarray:
    """The motif, typed out by the register."""
    out = np.zeros(d.frames(1.15))
    for i, step in enumerate(MINOR):
        at = (0, 0.12, 0.2, 0.28, 0.4)[i]
        d.place(out, chip([(0, 0.07 if i < 4 else 0.22, d.midi(69 + step))], rng), at, 0.55)
        d.place(out, relay(rng, 0.8 + 0.08 * i), at, 0.8)
    body = d.fm(d.midi(57 + MINOR[-1]), 2.0, 1.2 * np.exp(-d.clock(0.6) / 0.15), 0.6) * d.decay(0.6, 0.2, 0.005)
    d.place(out, body, 0.4, 0.4)
    d.place(out, thump(150, 55, 0.3, 0.07), 0.4, 0.6)
    return d.reverb(out, room(rng, 0.14), 0.2)


@sound("module_equip", 2, -16)
def module_equip(v: int, rng: np.random.Generator) -> np.ndarray:
    slide = d.bandpass(d.noise(0.13, rng), 900, 4600) * d.curve(0.13, [(0, 0.1), (0.1, 1), (0.13, 0)])
    power = d.osc(d.curve(0.5, [(0, 110), (0.16, 220 + 20 * v), (0.5, 220 + 20 * v)], True), 0.5, "saw", partials=14) * d.adsr(0.5, 0.05, 0.14, 0.3, 0.2)
    return d.reverb(d.layer(0.8, (slide, 0, -6), (thump(190, 74, 0.2, 0.045), 0.125, 3), (clang(rng, 520, 0.3, 0.06, 10), 0.125, -7), (crack(rng, 0.05, 1200, 5200, 0.01), 0.125, 0),
        (relay(rng, 0.8), 0.215, 0), (d.lowpass(power, 1500), 0.21, -12), (chip([(0, 0.05, d.midi(81))], rng), 0.3, -13)), room(rng, 0.07), 0.14)
