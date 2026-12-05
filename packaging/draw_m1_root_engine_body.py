"""Prepare the project-owned Root Engine paintover for Mission 1.

Pass the original RGBA concept PNG exported from ImageGen. This produces a
full-resolution keyed atlas. Boots and combat sockets keep their registration
in live poses. The contact sheet provides distinct actions and a broken resting silhouette.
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
# Centers measured on the contact sheet at 630×420, left socket, chest,
# right socket. The mesh preserves these physical points across body poses.
KEY_MOUNTS = [
    ((57, 98), (113, 112), (160, 96)),
    ((269, 95), (322, 108), (369, 95)),
    ((475, 113), (526, 131), (578, 105)),
    ((54, 293), (116, 308), (164, 295)),
    ((266, 304), (322, 322), (374, 303)),
]
# Per-cell centers in the new 512px pose keys. The hit locations remain the
# same when the chassis gets low for a dash or raises a foot for the roots.
PHASE_MOUNTS = [
    ((154,302),(285,353),(386,283)),
    ((111,184),(264,265),(381,229)),
    ((147,247),(294,292),(392,247)),
    ((142,208),(290,285),(394,246)),
    ((84,246),(191,275),(307,266)),
    ((108,314),(237,273),(353,229)),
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


def clean_alpha(sprite):
    sprite = sprite.convert("RGBA")
    alpha = sprite.getchannel("A").point(lambda value: 255 if value >= 150 else 0)
    sprite.putalpha(alpha.filter(ImageFilter.MedianFilter(3)))
    return sprite


def authored_pose(sheet, index, phase_key=False):
    raw_x, raw_y = index % 3 * 512, index // 3 * 512
    sprite = clean_alpha(sheet.crop((raw_x, raw_y, raw_x + 512, raw_y + 512)))
    bounds = sprite.getbbox()
    if index == 5 and not phase_key:
        art = sprite.crop(bounds)
        # The separate wreck drawing keeps its proportions and broken plates.
        art.thumbnail((306, 218), Image.Resampling.LANCZOS)
        result = Image.new("RGBA", CELL)
        result.alpha_composite(art, ((CELL[0] - art.width) // 2, PIVOT[1] - art.height))
        return clean_alpha(result)

    columns = [6, 92, 193, 265, 319]
    rows = [[9, 144, 177, 296], [9, 144, 177, 296],
            [33, 144, 177, 296], [9, 144, 177, 296], [30, 144, 177, 296]]
    if phase_key:
        crown = [28,7,19,17,36,10]
        dest_y = [crown[index],144,177,296]
        source = PHASE_MOUNTS[index]
    else:
        dest_y = rows[index]
        source = [(round(x * 1536 / 630 - raw_x), round(y * 1024 / 420 - raw_y))
                  for x, y in KEY_MOUNTS[index]]
    source_x = [bounds[0], *[x for x, _ in source], bounds[2]]
    left, core, right = [y for _, y in source]
    source_y = [[bounds[1]] * 5,
                [left, left, core - 33, right, right],
                [left + 33, left + 33, core, right + 33, right + 33],
                [bounds[3]] * 5]
    mesh = []
    for row in range(3):
        for col in range(4):
            a, b = source_x[col:col+2]
            y00, y01 = source_y[row][col:col+2]
            y10, y11 = source_y[row+1][col:col+2]
            dest = (columns[col], dest_y[row], columns[col+1], dest_y[row+1])
            mesh.append((dest, (a,y00,a,y10,b,y11,b,y01)))
    posed = clean_alpha(sprite.transform(CELL, Image.Transform.MESH, mesh, Image.Resampling.BICUBIC))
    if phase_key and posed.getbbox()[3]!=PIVOT[1]:
        # Seat the sole without moving any of the chest/port registration.
        sole = posed.crop((0,177,CELL[0],posed.getbbox()[3]))
        sole = clean_alpha(sole.resize((CELL[0],PIVOT[1]-177),Image.Resampling.BICUBIC))
        posed.paste((0,0,0,0),(0,177,CELL[0],CELL[1]))
        posed.alpha_composite(sole,(0,177))
    return posed


def stress(source, phase, intensity):
    """Trace bark splits and hot seams without displacing the sockets."""
    ink = Image.new("RGBA", CELL)
    pen = ImageDraw.Draw(ink)
    cracks = [
        [(154, 109), (162, 121), (150, 135), (156, 151), (138, 166)],
        [(211, 128), (225, 144), (216, 153), (225, 166), (214, 176)],
        [(248, 187), (237, 197), (244, 212), (231, 223), (230, 244)],
        [(166, 190), (155, 201), (164, 213), (151, 220), (145, 240)],
    ]
    for i, crack in enumerate(cracks[:phase+1]):
        pen.line(crack, fill="#392321", width=4)
        pen.line(crack[1:], fill=("#a56139" if i > intensity else "#f4a85d"), width=2)
        if phase == 3 and i <= intensity:
            pen.point(crack[2], fill="#ffedaf")
    ink.putalpha(ImageChops.multiply(ink.getchannel("A"), source.getchannel("A")))
    out = source.copy()
    out.alpha_composite(ink)
    return out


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
            if not spent:
                bolt_y = cy - ry + 4
                for bolt_x in (cx - rx + 6, cx + rx - 6):
                    draw.point((bolt_x, bolt_y), fill="#f6cc88")
                    draw.point((bolt_x + 1, bolt_y + 1), fill=shadow)
                for rib_y in range(cy + 2, cy + ry - 3, 4):
                    draw.line([(cx-rx+1,rib_y),(cx-rx+3,rib_y-1)], fill=copper)
                    draw.line([(cx+rx-3,rib_y),(cx+rx-1,rib_y+1)], fill=shadow)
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
    parser.add_argument("keys", type=Path, help="Six separately drawn production poses")
    parser.add_argument("phase_keys", type=Path, help="Six stance, windup and attack keys for phases two and three")
    args = parser.parse_args()
    source = args.reference
    base = opaque_art(Image.open(source))
    key_sheet = Image.open(args.keys)
    assert key_sheet.size == (1536, 1024)
    stride_a, stride_b, windup, release, recovery, wreck = [
        authored_pose(key_sheet, index) for index in range(6)
    ]
    neutral = live_pose(base, 0, 0, 0)
    frames = [
        neutral, live_pose(base, 1, -2, 0), stride_a, stride_b,
        windup, release, recovery, stress(recovery, 2, 1),
        stress(windup, 2, 0), stress(release, 2, 2),
        stress(windup, 3, 2), stress(stride_a, 3, 2),
        stress(recovery, 3, 3), stress(windup, 3, 1),
        stress(wreck, 2, 0), wreck,
    ]
    phase_keys = Image.open(args.phase_keys)
    assert phase_keys.size == (1536, 1024)
    phase_poses = [stress(authored_pose(phase_keys,index,phase_key=True),
                          2 if index<3 else 3,index%3)
                   for index in range(6)]
    frames[8:12] = [phase_poses[index] for index in (1,2,4,5)]
    frames.extend([phase_poses[0],phase_poses[3]])
    source_cell = (CELL[0] * 2, CELL[1] * 2)
    sheet = Image.new("RGBA", (source_cell[0] * 4, source_cell[1] * ((len(frames)+3)//4)))
    hashes = []
    for index, frame in enumerate(frames):
        cell = ImageOps.scale(frame, 2, Image.Resampling.NEAREST)
        left, top = index % 4 * source_cell[0], index // 4 * source_cell[1]
        bounds = cell.getbbox()
        assert bounds and abs(bounds[3] - PIVOT[1] * 2) <= 2, (index, bounds)
        sheet.alpha_composite(cell, (left, top))
        hashes.append(hashlib.sha256(cell.tobytes()).hexdigest())
    assert len(set(hashes)) == len(frames)
    fittings()
    target = ASSETS / "m1-root-engine-body.png"
    sheet.save(target, optimize=True)
    provenance = {
        "source": "Original Aion Endless Run Root Engine reference, re-inked with OpenAI ImageGen, selected and registered in the project pixel pipeline.",
        "reference_sha256": hashlib.sha256(source.read_bytes()).hexdigest(),
        "authored_key_sheet_sha256": hashlib.sha256(args.keys.read_bytes()).hexdigest(),
        "phase_key_sheet_sha256": hashlib.sha256(args.phase_keys.read_bytes()).hexdigest(),
        "distinct_frames": len(frames),
        "columns": 4,
        "frame_hashes": hashes,
        "sha256": hashlib.sha256(target.read_bytes()).hexdigest(),
        "source_cell": list(source_cell),
        "draw_cell": list(CELL),
        "floor_pivot": list(PIVOT),
        "ports": PORTS,
        "core": list(CORE),
        "idle": [0, 1],
        "stride": [2, 3],
        "windup": [4, 8, 10],
        "release": [5, 9, 11],
        "recover": [6, 7, 12],
        "collapse": [12, 13, 14, 15],
    }
    (ASSETS / "m1-root-engine-body-PROVENANCE.json").write_text(json.dumps(provenance, indent=2) + "\n")


if __name__ == "__main__":
    main()
