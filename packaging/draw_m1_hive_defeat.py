"""Register the live hive's own coils, rotor and hatch into twelve defeat cels."""

import hashlib
import json
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageEnhance

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets"
CELL = (160, 192)
PIVOT = (80, 176)
DURATION = [.07, .07, .09, .09, .075, .075, .075, .075, .07, .08, .09, .14]
PHASES = ["fault", "surge", "stall", "rotor_slip", "fracture", "split",
          "tumble", "fall", "impact", "secondary_collapse", "settle", "wreck"]
# The failing bearing tilts while the brass band and rigid hive retain their volume.
BODY_ANGLE = [0, 0, -2, 3, 5, 7, 10, 12]
ROTOR_ANGLE = [0, 6, -9, 11, 18, 23, 27, 32]
GROUND_KEYS = ROOT / "docs/art-source/m1-hive-ground-impact.png"


def prepare(meta):
    # The closed, empty live wind-up frame has no baked-in bees.
    source = Image.open(ROOT / meta["path"]).convert("RGBA")
    x, y, width, height = meta["frames"][3]["rect"]
    sprite = source.crop((x, y, x + width, y + height))
    size = tuple(round(n * meta["scale"]) for n in sprite.size)
    sprite = sprite.resize(size, Image.Resampling.LANCZOS)
    sprite.putalpha(sprite.getchannel("A").point(lambda value: 255 if value >= 128 else 0))
    sprite = sprite.crop(sprite.getbbox())
    split = 32
    rotor = sprite.crop((0, 0, sprite.width, split))
    body = sprite.crop((0, split, sprite.width, sprite.height))
    return rotor, body


def shade(image, index):
    rgb = ImageEnhance.Brightness(image.convert("RGB")).enhance(1.11 if index == 1 else 1 - max(0, index - 3) * .037)
    rgb.putalpha(image.getchannel("A"))
    return rgb


def body_pose(body, index):
    body = shade(body, index)
    if index >= 2:
        crack = Image.new("RGBA", body.size)
        pen = ImageDraw.Draw(crack)
        x = round(body.width * .64)
        y = round(body.height * .23)
        breaks = [(x + 6, y - 10), (x - 1, y), (x + 4, y + 11),
                  (x - 10, y + 22), (x - 4, y + 31), (x - 15, y + 41)]
        pen.line(breaks[: min(index + 1, len(breaks))], fill="#342922", width=3)
        pen.line([(px + 2, py) for px, py in breaks[: min(index + 1, len(breaks))]],
                 fill="#df9348" if index < 8 else "#a16e41", width=1)
        if index >= 5:
            pen.line([(x - 25, y + 44), (x - 10, y + 53), (x + 8, y + 54)],
                     fill="#4a3225", width=3)
        crack.putalpha(ImageChops.multiply(crack.getchannel("A"), body.getchannel("A")))
        body.alpha_composite(crack)
    tilted = body.rotate(BODY_ANGLE[index], Image.Resampling.NEAREST, expand=True)
    return tilted.crop(tilted.getbbox())


def ground_pose(keys, index):
    col, row = index % 2, index // 2
    source = keys.crop((col*320, row*224, (col+1)*320, (row+1)*224))
    source = source.crop(source.getbbox())
    width = [116, 129, 140, 150][index]
    source = source.resize((width, round(source.height * width / source.width)), Image.Resampling.LANCZOS)
    source.putalpha(source.getchannel("A").point(lambda alpha: 255 if alpha >= 135 else 0))
    source = source.crop(source.getbbox())
    result = Image.new("RGBA", CELL)
    result.alpha_composite(source, (PIVOT[0] - source.width // 2, PIVOT[1] - source.height))
    return result, list(result.getbbox())


def pose(rotor, body_source, index, keys):
    if index >= 8:
        return ground_pose(keys, index - 8)
    out = Image.new("RGBA", CELL)
    body = body_pose(body_source, index)
    body_x = PIVOT[0] + 7 - body.width // 2
    body_y = PIVOT[1] - body.height
    blades = shade(rotor, index).rotate(ROTOR_ANGLE[index], Image.Resampling.NEAREST, expand=True)
    blades = blades.crop(blades.getbbox())
    # The rotor used to rise for the entire fall and then disappear on landing.
    # Hold the shaft on the top coil until the impact breaks a blade.
    hub_x = PIVOT[0] + 7 - round(BODY_ANGLE[index] * .65)
    blade_x = hub_x - blades.width // 2
    blade_y = body_y - blades.height + 5
    axle = ImageDraw.Draw(out)
    axle.line([(hub_x, blade_y + blades.height // 2), (hub_x, body_y + 8)], fill="#483326", width=5)
    axle.line([(hub_x - 1, blade_y + blades.height // 2), (hub_x - 1, body_y + 6)], fill="#c69148", width=2)
    out.alpha_composite(blades, (blade_x, blade_y))
    out.alpha_composite(body, (body_x, body_y))
    body_bounds = [body_x, body_y, body_x + body.width, PIVOT[1]]
    pen = ImageDraw.Draw(out)
    if 1 <= index <= 8:
        # A small electrical arc walks down the failing rotor, followed by
        # brass flecks. All particles stay above the real floor pivot.
        x = PIVOT[0] + [7, 12, -13, 19, -22, 29, -29, 37][index - 1]
        y = body_y + 8 + index * 3
        pen.line([(x - 4, y + 1), (x, y - 4), (x + 2, y), (x + 7, y - 4)],
                 fill="#ffda82", width=1)
        pen.point((x + 9, y - 6), fill="#ffedb0")
        pen.line([(x - 12, y + 11), (x - 10, y + 8)], fill="#be7638", width=1)
    return out, body_bounds


def main():
    live = json.loads((ASSETS / "MISSION1-HIVE-PROVENANCE.json").read_text())
    rotor, body = prepare(live)
    sheet = Image.new("RGBA", (CELL[0] * 4, CELL[1] * 3))
    frames = []
    keys = Image.open(GROUND_KEYS).convert("RGBA")
    for index, phase in enumerate(PHASES):
        cel, bounds = pose(rotor, body, index, keys)
        left, top = index % 4 * CELL[0], index // 4 * CELL[1]
        actual = cel.getbbox()
        assert 0 < actual[0] < actual[2] < CELL[0] and 0 < actual[1] < actual[3] == PIVOT[1]
        sheet.alpha_composite(cel, (left, top))
        frames.append({"index": index, "rect": [left, top, *CELL], "bounds": list(actual),
                       "body_bounds": bounds, "support_local": 0, "pivot": list(PIVOT),
                       "duration": DURATION[index], "phase": phase, "loop": False,
                       "ground_contact": index >= 8, "sha256_rgba": hashlib.sha256(cel.tobytes()).hexdigest()})
    assert len({frame["sha256_rgba"] for frame in frames}) == 12
    target = ASSETS / "m1-hive-defeat.png"
    sheet.save(target, optimize=True)
    info = {"version": 3, "path": "assets/m1-hive-defeat.png",
            "sha256": hashlib.sha256(target.read_bytes()).hexdigest(),
            "source": "packaging/draw_m1_hive_defeat.py",
            "ground_keys": str(GROUND_KEYS.relative_to(ROOT)),
            "source_status": "Eight airborne mechanical poses based on the live hive, followed by four original grounded key drawings of the split bronze housing and wax comb.",
            "canonical_reference": {"path": live["path"], "sha256": live["sha256"],
               "first_visible_height_world": live["frames"][0]["rect"][3] * live["scale"],
               "first_foot_below_actor_world": (live["frames"][0]["rect"][3] - live["frames"][0]["pivot"][1]) * live["scale"]},
            "grid": [4, 3], "cell": list(CELL), "pivot": list(PIVOT), "scale": 1.,
            "frames": frames, "distinct_cels": 12,
            "playback": {"stutter": [0, 1, 2, 3], "fall": [4, 5, 6, 7],
               "contact": [8, 9, 10, 11], "terminal_hold": 11,
               "reduced_motion_air": 4, "reduced_motion_ground": 11},
            "hitbox": "Visual clips only. Existing swept world contact, events and damage own the outcome."}
    (ASSETS / "m1-hive-defeat-PROVENANCE.json").write_text(json.dumps(info, indent=2) + "\n")


if __name__ == "__main__":
    main()
