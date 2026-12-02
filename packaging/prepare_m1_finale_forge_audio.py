"""Render the original Mission 1 boss and impact cues."""

import math
from pathlib import Path
import random
import struct
import wave


OUTPUT = Path(__file__).resolve().parents[1] / "assets" / "audio"
RATE = 22_050
TAU = math.tau


def chirp(t, pitch, slide=0.0):
    return math.sin(TAU * t * (pitch + slide * t / 2))


def write_cue(name, duration, sound, prefix="m1-finale-forge"):
    rng = random.Random(1587)
    count = round(RATE * duration)
    samples = bytearray(count * 2)
    for i in range(count):
        t = i / RATE
        taper = min(1, t / 0.005, (duration - t) / 0.028)
        struct.pack_into("<h", samples, i * 2, round(32767 * taper * sound(t, rng)))
    with wave.open(str(OUTPUT / f"{prefix}-{name}.wav"), "wb") as target:
        target.setparams((1, 2, RATE, count, "NONE", "not compressed"))
        target.writeframes(samples)


def ground_wave(t, rng):
    dirt = rng.uniform(-1, 1) * math.exp(-22 * t)
    return 0.42 * chirp(t, 99, -136) * math.exp(-6 * t) + 0.14 * dirt


def wave_echo(t, rng):
    low = 0.31 * chirp(t, 137, -195) * math.exp(-10 * t)
    high = 0.16 * chirp(t, 560, 510) * math.exp(-17 * t)
    second = max(0, t - 0.075)
    reply = 0.18 * chirp(second, 780, -1450) * math.exp(-19 * second)
    return low + high + reply + 0.07 * rng.uniform(-1, 1) * math.exp(-25 * t)


def eruption(t, rng):
    dirt = rng.uniform(-1, 1) * (0.16 + 0.1 * chirp(t, 58)) * math.exp(-12 * t)
    crack = 0.19 * chirp(t, 1700, -2300) * math.exp(-37 * t)
    roots = 0.38 * chirp(t, 117, -310) * math.exp(-7 * t)
    return dirt + crack + roots


def core_release(t, _rng):
    latch = 0.18 * chirp(t, 380, -190) * math.exp(-25 * t)
    spark = 0.23 * chirp(t, 1090, 640) * math.exp(-11 * t)
    glass = 0.1 * chirp(t, 1635, 540) * math.exp(-9 * t)
    return latch + spark + glass


def lantern(t, _rng):
    second = max(0, t - 0.044)
    lower = 0.23 * chirp(t, 679) * math.exp(-10 * t)
    higher = 0.18 * chirp(second, 1019) * math.exp(-11 * second)
    return lower + higher + 0.065 * chirp(second, 1528) * math.exp(-22 * second)


def hive_impact(t, rng):
    thud = 0.43 * chirp(t, 94, -117) * math.exp(-12 * t)
    rim = 0.13 * chirp(t, 1580, -2400) * math.exp(-42 * t)
    rattle = 0.11 * rng.uniform(-1, 1) * math.exp(-23 * t)
    syrup = max(0, t - 0.066)
    return thud + rim + rattle + 0.19 * chirp(syrup, 347, -895) * math.exp(-12 * syrup)


def hive_ready(t, _rng):
    rotor = 0.27 * chirp(t, 102, 168) * (0.62 + 0.38 * chirp(t, 21))
    coil = 0.12 * chirp(t, 490, 730) * math.exp(-3.9 * t)
    return min(1, t / 0.045) * (rotor + coil) * math.exp(-1.8 * t)


def hive_drop(t, rng):
    hinge = 0.10 * rng.uniform(-1, 1) * math.exp(-37 * t)
    return hinge + 0.33 * chirp(t, 412, -1280) * math.exp(-16 * t)


def hive_splash(t, rng):
    lobes = chirp(t, 164, -330) + 0.4 * chirp(t, 315, -820)
    pop = 0.16 * rng.uniform(-1, 1) * math.exp(-29 * t)
    return 0.32 * lobes * math.exp(-8.4 * t) + pop


def assist_stone(t, rng):
    feathers = 0.10 * rng.uniform(-1, 1) * math.exp(-14 * t)
    return feathers + 0.21 * chirp(t, 515, -1560) * math.exp(-12 * t)


def assist_bite(t, rng):
    claws = 0.16 * rng.uniform(-1, 1) * math.exp(-24 * t)
    return claws + 0.26 * chirp(t, 250, -820) * math.exp(-15 * t)


def landing(t, rng):
    foot = 0.24 * chirp(t, 127, -85) * math.exp(-23 * t)
    grit = 0.08 * rng.uniform(-1, 1) * math.exp(-29 * t)
    return foot + grit


if __name__ == "__main__":
    for cue in [
        ("wave", 0.42, ground_wave),
        ("echo", 0.33, wave_echo),
        ("eruption", 0.40, eruption),
        ("core", 0.28, core_release),
        ("lantern", 0.34, lantern),
    ]:
        write_cue(*cue)
    write_cue("hive-impact", 0.42, hive_impact, "m1")
    write_cue("hive-ready", 0.43, hive_ready, "m1")
    write_cue("hive-drop", 0.18, hive_drop, "m1")
    write_cue("hive-splash", 0.37, hive_splash, "m1")
    write_cue("assist-stone", 0.20, assist_stone, "m1")
    write_cue("assist-bite", 0.19, assist_bite, "m1")
    write_cue("defeat-landing", 0.16, landing, "m1")
