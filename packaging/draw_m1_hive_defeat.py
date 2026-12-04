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
# Main body poses preserve the floor anchor. The rotor is registered independently.
BODY = [(0, 1.00), (0, 1.00), (-1, .99), (2, .98), (4, .98), (5, .96),
        (7, .94), (9, .92), (0, .66), (3, .58), (4, .50), (5, .48)]
ROTOR = [(0, 1, 0), (-1, 0, 6), (1, 0, -10), (3, -2, 14),
         (4, -7, 24), (6, -15, 42), (12, -21, 61), (19, -24, 84),
         (12, -8, 16), (24, -3, 29), (31, 1, 8), (34, 0, -6)]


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
    shift, compression = BODY[index]
    out = Image.new("RGBA", (body.width + 12, body.height))
    for y in range(body.height):
        sway = round(shift * (1 - y / body.height))
        out.alpha_composite(body.crop((0, y, body.width, y + 1)), (6 + sway, y))
    out = out.crop(out.getbbox())
    if compression != 1:
        out = out.resize((out.width, round(out.height * compression)), Image.Resampling.NEAREST)
        out = out.crop(out.getbbox())
    return out


def wreck_pose(body_source, index):
    """Two broken hull shells and a loose metal band share one ground pivot."""
    source = shade(body_source, index)
    split = [(58, 0), (52, 23), (58, 32), (47, 46), (51, 64), (46, source.height)]
    left_mask = Image.new("L", source.size)
    ImageDraw.Draw(left_mask).polygon([(0, 0), *split, (0, source.height)], fill=255)
    result = Image.new("RGBA", CELL)
    for side in (-1, 1):
        part = source.copy()
        mask = left_mask if side < 0 else ImageChops.invert(left_mask)
        part.putalpha(ImageChops.multiply(part.getchannel("A"), mask))
        part = part.crop(part.getbbox())
        # Rotate each broken plate independently. The resting shells are still
        # solid coils and metal, with a new angle and a visible torn join.
        angle = (index - 7) * (9 if side < 0 else -15)
        part = part.rotate(angle, Image.Resampling.NEAREST, expand=True)
        part = part.crop(part.getbbox())
        # Compact the footprint by laying the shell partly on its side.
        height = [66, 56, 48, 44][index - 8] + (4 if side < 0 else 0)
        part = part.resize((part.width, height), Image.Resampling.NEAREST)
        center = 65 if side < 0 else 103
        center += side * (index - 8) * 2
        result.alpha_composite(part, (center - part.width // 2, PIVOT[1] - height))
    draw = ImageDraw.Draw(result)
    bottom = PIVOT[1]
    gap = index - 8
    draw.polygon([(63-gap, bottom-10), (82, bottom-14), (97+gap, bottom-7),
                  (101+gap, bottom-1), (62-gap, bottom-1)], fill="#412921")
    draw.line([(63-gap, bottom-9), (82, bottom-13), (97+gap, bottom-7)], fill="#b97537", width=2)
    draw.line([(77, bottom-6), (93+gap, bottom-4)], fill="#dc963f", width=2)
    return result


def pose(rotor, body_source, index):
    out = Image.new("RGBA", CELL)
    body = body_pose(body_source, index) if index < 8 else None
    body_base = PIVOT[1]
    body_x = PIVOT[0] + 7 - body.width // 2 if body else 24
    body_y = body_base - body.height if body else body_base - 64
    dx, dy, angle = ROTOR[index]
    blades = shade(rotor, index).rotate(angle, Image.Resampling.NEAREST, expand=True)
    blades = blades.crop(blades.getbbox())
    blade_x = PIVOT[0] + 7 - blades.width // 2 + dx
    blade_y = body_y - blades.height + dy + 1 if index < 8 else body_base - blades.height + dy
    blade_x = max(3, min(CELL[0] - blades.width - 3, blade_x))
    blade_y = max(4, min(body_base - blades.height, blade_y))
    if index <= 3:
        axle = ImageDraw.Draw(out)
        joint_x = PIVOT[0] + 7 + dx
        axle.line([(joint_x, blade_y + blades.height - 5), (PIVOT[0] + 7, body_y + 6)],
                  fill="#4c3023", width=7)
        axle.line([(joint_x - 1, blade_y + blades.height - 4), (PIVOT[0] + 5, body_y + 5)],
                  fill="#ce9145", width=2)
    out.alpha_composite(blades, (blade_x, blade_y))
    if body:
        out.alpha_composite(body, (body_x, body_y))
        body_bounds = [body_x, body_y, body_x + body.width, body_base]
    else:
        wreck = wreck_pose(body_source, index)
        out.alpha_composite(wreck)
        body_bounds = list(wreck.getbbox())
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
    if index >= 8:
        for x, y, width in [(19, 170, 7), (37, 168, 5), (124, 171, 9), (137, 172, 5)]:
            drop = min(3, index - 8)
            pen.line([(x, min(174, y + drop)), (x + width, min(173, y + drop - 2))], fill="#8d532e", width=2)
            pen.point((x + 2, y + drop - 2), fill="#dd9745")
    return out, body_bounds


def main():
    live = json.loads((ASSETS / "MISSION1-HIVE-PROVENANCE.json").read_text())
    rotor, body = prepare(live)
    sheet = Image.new("RGBA", (CELL[0] * 4, CELL[1] * 3))
    frames = []
    for index, phase in enumerate(PHASES):
        cel, bounds = pose(rotor, body, index)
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
    info = {"version": 2, "path": "assets/m1-hive-defeat.png",
            "sha256": hashlib.sha256(target.read_bytes()).hexdigest(),
            "source": "packaging/draw_m1_hive_defeat.py",
            "source_status": "Twelve registered mechanical poses based on the original live hive materials, with independently moving rotor, drawn damage and floor-seated aftermath.",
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
