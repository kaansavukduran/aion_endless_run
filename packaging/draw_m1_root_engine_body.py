"""Prepare the project-owned Root Engine paintover for Mission 1.

Pass the original RGBA concept PNG exported from ImageGen. This produces a
full-resolution keyed atlas. Boots and combat sockets keep their registration
in live poses. Defeat uses individually posed compression, ash and exposed cuts.
"""
import argparse
import hashlib
import json
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageOps


ASSETS = Path(__file__).resolve().parents[1] / "assets"
CELL = (324, 304)
PIVOT = (165, 296)
SIZE = (310, 284)
OFFSET = (10, 12)
PORTS = [(-73, -151), (100, -152)]
CORE = (28, -119)
# Displacements are keyed above the sockets. The middle and foot bands hold.
MOVES = [
    (0, 0, 0, 1.0),
    (1, -2, 0, 1.0),
    (0, -4, 0, 1.0),
    (-1, -2, 0, 1.0),
    (-4, 0, 7, 1.0),
    (-7, 3, 12, 1.0),
    (2, -2, -5, 1.0),
    (4, -4, -7, 1.0),
    (-4, 0, 8, .82),
    (-10, 0, 0, .58),
    (-16, 0, 0, .39),
    (-19, 0, 0, .24),
]


def opaque_art(source):
    image = source.convert("RGBA")
    alpha = image.getchannel("A").point(lambda value: 255 if value >= 144 else 0)
    alpha = alpha.filter(ImageFilter.MedianFilter(3))
    image.putalpha(alpha)
    image = image.crop(alpha.getbbox())
    # Take the regular paint clusters into the game pixel grid and keep hard alpha.
    image = image.resize(SIZE, Image.Resampling.LANCZOS)
    alpha = image.getchannel("A").point(lambda value: 255 if value >= 128 else 0)
    color = ImageEnhance.Contrast(image.convert("RGB")).enhance(1.12)
    color = color.quantize(colors=128, dither=Image.Dither.NONE).convert("RGBA")
    color.putalpha(alpha)
    boundary = ImageChops.subtract(alpha, alpha.filter(ImageFilter.MinFilter(3)))
    ink = Image.new("RGBA", SIZE, "#3a2822")
    ink.putalpha(boundary.point(lambda value: round(value * .55)))
    color.alpha_composite(ink)
    color.putalpha(alpha)
    return color


def live_pose(base, crown_x, crown_y, knee):
    out = Image.new("RGBA", CELL)
    top_x, top_y = OFFSET
    for y in range(base.height):
        # Zero displacement in the socket band; the stump ends stay planted.
        crown_weight = max(0, 1 - y / 108) ** 1.4
        knee_weight = max(0, 1 - abs(y - 228) / 52)
        drift = crown_x * crown_weight + knee * knee_weight
        draw_y = top_y + y + round(crown_y * crown_weight)
        # The downward shift can leave single-row holes. Span to the next row.
        next_weight = max(0, 1 - (y + 1) / 108) ** 1.4
        end_y = top_y + y + 1 + round(crown_y * next_weight)
        line = base.crop((0, y, base.width, y + 1))
        for dest_y in range(draw_y, max(draw_y + 1, end_y)):
            out.alpha_composite(line, (top_x + round(drift), dest_y))
    return out


def defeated_pose(image, amount):
    pivot_y = PIVOT[1]
    crop = image.crop((0, 0, CELL[0], pivot_y))
    core_x = PIVOT[0] + CORE[0]
    draw = ImageDraw.Draw(crop)
    # Bark tears expose the darker wood under the dented collar.
    gash = [(core_x - 24, 103), (core_x - 16, 116), (core_x - 24, 127),
            (core_x - 11, 146), (core_x - 17, 164), (core_x - 30, 146),
            (core_x - 26, 129), (core_x - 32, 115)]
    draw.polygon(gash, fill="#291f20")
    draw.line(gash[:5], fill="#9d6038", width=2)
    if amount < .45:
        draw.line([(core_x + 35, 135), (core_x + 22, 150), (core_x + 29, 166),
                   (core_x + 12, 188)], fill="#402827", width=3)
    rgb = ImageEnhance.Color(crop.convert("RGB")).enhance(.58 + amount * .3)
    rgb = Image.blend(rgb, Image.new("RGB", crop.size, "#51403a"), (1 - amount) * .33)
    rgb.putalpha(crop.getchannel("A"))
    wreck = rgb.resize((CELL[0], round(pivot_y * amount)), Image.Resampling.NEAREST)
    final = Image.new("RGBA", CELL)
    final.alpha_composite(wreck, (0, pivot_y - wreck.height))
    return final


def fittings():
    """Draw mounted optics and the service crate on a shared brass ramp."""
    ink, shadow, bronze, copper, rim = "#2d2023", "#493029", "#895039", "#c0814a", "#efbd72"
    sheet = Image.new("RGBA", (128 * 4, 128 * 4))
    for index in range(15):
        icon = Image.new("RGBA", (64, 64))
        draw = ImageDraw.Draw(icon)
        if index == 14:
            outline = [(13, 24), (44, 24), (51, 30), (51, 42), (45, 48), (13, 48),
                       (8, 43), (8, 30)]
            draw.polygon(outline, fill=ink)
            draw.polygon([(13, 26), (43, 26), (49, 31), (49, 41), (44, 45), (14, 45),
                          (10, 41), (10, 31)], fill=bronze)
            draw.line([(12, 30), (16, 27), (43, 27), (48, 31)], fill=rim, width=2)
            draw.rectangle((16, 29, 40, 42), fill=shadow)
            draw.rectangle((20, 31, 36, 40), fill="#51847b")
            draw.line([(21, 36), (25, 36), (29, 33), (35, 33)], fill="#cfebbc", width=2)
            for x in range(16, 43, 5):
                draw.rectangle((x, 43, x + 2, 47), fill=copper)
                draw.point((x, 43), fill=rim)
        elif index >= 12:
            lit = index == 13
            draw.polygon([(12, 62), (17, 57), (30, 57), (30, 9), (36, 5), (41, 8),
                          (41, 12), (36, 12), (36, 57), (44, 57), (48, 62)],
                         fill=ink)
            draw.line([(17, 60), (34, 60), (34, 11), (38, 8)], fill=copper, width=2)
            draw.line([(32, 15), (32, 52)], fill=bronze, width=1)
            draw.polygon([(41, 10), (49, 10), (56, 15), (56, 30), (49, 35), (41, 35),
                          (37, 30), (37, 15)], fill=ink)
            draw.polygon([(42, 12), (49, 12), (53, 16), (53, 29), (49, 32), (42, 32),
                          (39, 28), (39, 16)], fill=copper)
            draw.rectangle((40, 17, 52, 27), fill="#f1a847" if lit else "#52484b")
            draw.rectangle((44, 17, 49, 27), fill="#fff0a9" if lit else "#6e5850")
            draw.line([(42, 16), (42, 28), (45, 31), (50, 28), (50, 16)], fill=bronze)
            draw.line([(40, 15), (43, 12), (48, 12)], fill=rim)
        elif index >= 10:
            ready = index == 10
            draw.polygon([(5, 30), (14, 17), (49, 17), (59, 30), (59, 55),
                          (51, 62), (10, 62), (5, 55)], fill=ink)
            draw.polygon([(8, 31), (16, 20), (48, 20), (56, 31), (56, 54),
                          (49, 59), (12, 59), (8, 54)], fill=shadow)
            draw.polygon([(10, 31), (17, 22), (47, 22), (54, 31), (50, 36), (14, 36)],
                         fill=bronze if ready else shadow)
            draw.line([(10, 31), (17, 22), (47, 22), (54, 31)], fill=rim if ready else copper, width=2)
            draw.line([(11, 49), (53, 49)], fill=bronze, width=10)
            for x in (14, 47):
                draw.rectangle((x, 30, x + 3, 56), fill=copper)
                draw.point((x + 1, 33), fill=rim)
            draw.rectangle((23, 37, 40, 54), fill=ink)
            draw.rectangle((25, 39, 38, 52), fill="#46746a" if ready else shadow)
            if ready:
                draw.line([(31, 41), (31, 50)], fill="#ccedb8", width=2)
                draw.line([(27, 45), (36, 45)], fill="#ccedb8", width=2)
        else:
            open_core = index in (4, 5)
            shut_core = index in (3, 6, 7)
            spent = index in (2, 8, 9)
            armed = index == 1
            rx, ry = (17, 20) if open_core or shut_core else (12, 12)
            cx, cy = 32, 32
            ring = [(cx-rx, cy-ry+7), (cx-rx+7, cy-ry), (cx+rx-7, cy-ry),
                    (cx+rx, cy-ry+7), (cx+rx, cy+ry-7), (cx+rx-7, cy+ry),
                    (cx-rx+7, cy+ry), (cx-rx, cy+ry-7)]
            draw.polygon(ring, fill=ink)
            draw.line(ring + [ring[0]], fill=shadow, width=2)
            draw.line(ring[:4], fill=rim if open_core or armed else copper, width=2)
            draw.line(ring[4:8], fill=bronze, width=2)
            if open_core or armed or index == 0:
                hot = open_core or armed
                glass = "#df7b37" if hot else "#356b6c"
                hi = "#fff0a9" if hot else "#97cbc2"
                lx, ly = rx-5, ry-5
                draw.ellipse((cx-lx, cy-ly, cx+lx, cy+ly), fill=glass)
                draw.ellipse((cx-lx+4, cy-ly+4, cx+lx-4, cy+ly-4), fill=hi)
                draw.line([(cx-lx, cy+4), (cx-4, cy+ly), (cx+5, cy+ly)], fill=shadow, width=2)
                draw.line([(cx, cy-ly), (cx, cy+ly)], fill=copper, width=1)
                if index == 5:
                    draw.line([(cx-4, cy-8), (cx+2, cy-2), (cx-2, cy+4), (cx+4, cy+9)],
                              fill="#fff9d5", width=2)
            elif shut_core:
                draw.polygon([(20, 25), (23, 18), (41, 18), (44, 25), (41, 43), (23, 43)], fill=bronze)
                draw.line([(22, 27), (32, 35), (42, 27)], fill=copper, width=2)
                draw.line([(22, 22), (31, 28), (42, 22)], fill=rim, width=1)
                if index == 7:draw.line([(30, 32), (33, 38), (30, 44)], fill=ink, width=2)
            if spent:
                draw.line([(cx-7, cy-7), (cx+2, cy-3), (cx-2, cy+4), (cx+6, cy+8)],
                          fill=bronze, width=2)
                draw.line([(cx+1, cy+7), (cx+7, cy+9)], fill="#bf6239", width=2)
        sheet.alpha_composite(ImageOps.scale(icon, 2, Image.Resampling.NEAREST),
                             (index % 4 * 128, index // 4 * 128))
    sheet.save(ASSETS / "m1-root-engine-hardware.png", optimize=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("reference", type=Path)
    source = parser.parse_args().reference
    base = opaque_art(Image.open(source))
    source_cell = (CELL[0] * 2, CELL[1] * 2)
    sheet = Image.new("RGBA", (source_cell[0] * 4, source_cell[1] * 3))
    for index, (x, y, knee, amount) in enumerate(MOVES):
        frame = live_pose(base, x, y, knee)
        if amount < 1:
            frame = defeated_pose(frame, amount)
        cell = ImageOps.scale(frame, 2, Image.Resampling.NEAREST)
        left, top = index % 4 * source_cell[0], index // 4 * source_cell[1]
        assert cell.getbbox() and cell.getbbox()[3] == PIVOT[1] * 2
        sheet.alpha_composite(cell, (left, top))
    fittings()
    target = ASSETS / "m1-root-engine-body.png"
    sheet.save(target, optimize=True)
    provenance = {
        "source": "Original Aion Endless Run Root Engine reference, re-inked with OpenAI ImageGen, selected and registered in the project pixel pipeline.",
        "reference_sha256": hashlib.sha256(source.read_bytes()).hexdigest(),
        "sha256": hashlib.sha256(target.read_bytes()).hexdigest(),
        "source_cell": list(source_cell),
        "draw_cell": list(CELL),
        "floor_pivot": list(PIVOT),
        "ports": PORTS,
        "core": list(CORE),
        "idle": [0, 1, 2, 3],
        "windup": [4, 5],
        "recover": [6, 7],
        "collapse": [8, 9, 10, 11],
    }
    (ASSETS / "m1-root-engine-body-PROVENANCE.json").write_text(json.dumps(provenance, indent=2) + "\n")


if __name__ == "__main__":
    main()
