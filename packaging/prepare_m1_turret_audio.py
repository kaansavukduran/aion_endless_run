"""Generate the fixed cannon's original charge, report, hit, and breakup cues."""

from math import exp

from prepare_m1_finale_forge_audio import chirp, write_cue


def charge(t, rng):
    ratchet = rng.uniform(-1, 1) * exp(-34 * t)
    coil = chirp(t, 280, 1020) * min(1.0, t * 13.0) * exp(-4.0 * t)
    return 0.10 * ratchet + 0.23 * coil


def fire(t, rng):
    thump = chirp(t, 144, -240) * exp(-18 * t)
    piston = chirp(t, 707, -960) * exp(-31 * t)
    return 0.42 * thump + 0.14 * piston + 0.15 * rng.uniform(-1, 1) * exp(-32 * t)


def hit(t, rng):
    shell = chirp(t, 1440, -3900) + 0.55 * chirp(t, 2180, -5700)
    return 0.19 * shell * exp(-25 * t) + 0.12 * rng.uniform(-1, 1) * exp(-61 * t)


def breakup(t, rng):
    plate = max(0.0, t - 0.095)
    debris = 0.13 * chirp(plate, 713, -980) * exp(-12 * plate)
    pressure = 0.44 * chirp(t, 83, -91) * exp(-8 * t)
    return pressure + debris + 0.25 * rng.uniform(-1, 1) * exp(-13 * t)


if __name__ == "__main__":
    for name, duration, cue in [
        ("ready", 0.31, charge),
        ("fire", 0.23, fire),
        ("hit", 0.17, hit),
        ("break", 0.59, breakup),
    ]:
        write_cue(name, duration, cue, "m1-turret")
