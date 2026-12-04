"""Register the campaign material pass on one native game-pixel grid.

The source cels still own the silhouette, pose sequence and feet. An authored
colour and bevel pass is applied after registration. The new heavy-machine and
guardian paintings contribute high-frequency material detail, on a fixed local
grid shared by every pose of their family. Output is one transparent 2x atlas per
family, with a fixed foot datum and independent loading.
"""

import argparse
import hashlib
import json
import math
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageOps


ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets"
BLOCK = {"heavy-machines":4, "mini-bosses":4, "water-enemies":4,
         "garden-enemies":4, "root-enemies":4, "environment":1}
REFERENCE_ROW = {"heavy-machines":0, "mini-bosses":4}
INK = "#302329"
GLINT = "#e6ac6c"


def registered_cel(source, frame, scale):
    left, top, right, bottom = frame["bounds"]
    pos_x, pos_y = frame["rect"][:2]
    cel = source.crop((pos_x + left, pos_y + top, pos_x + right, pos_y + bottom))
    # The authored solid runs also remove neighbouring strips and edge fringe.
    alpha = Image.new("L", cel.size)
    pen = ImageDraw.Draw(alpha)
    for y, x, length in frame["runs"]:
        pen.line((x - left, y - top, x - left + length - 1, y - top), fill=255)
    cel.putalpha(alpha)
    x = round((left - frame["origin"][0]) * scale)
    y = round((top - frame["origin"][1]) * scale)
    end_x = round((right - frame["origin"][0]) * scale)
    end_y = round((bottom - frame["origin"][1]) * scale)
    cel = cel.resize((max(1, end_x - x), max(1, end_y - y)), Image.Resampling.BICUBIC)
    cel.putalpha(cel.getchannel("A").point(lambda value: 255 if value >= 110 else 0))
    return cel, x, y


def material_guide(reference, index, size):
    tile = (reference.width // 4, reference.height // 2)
    x, y = index % 4 * tile[0], index // 4 * tile[1]
    sprite = reference.crop((x, y, x + tile[0], y + tile[1])).convert("RGBA")
    sprite = sprite.crop(sprite.getbbox()).resize(size, Image.Resampling.LANCZOS)
    light = sprite.convert("L")
    detail = ImageChops.subtract(light, light.filter(ImageFilter.GaussianBlur(2)), offset=128)
    # Accept the guide only where it has actual opaque paint.
    return Image.composite(detail, Image.new("L", size, 128), sprite.getchannel("A"))


def coat(sprite, guide):
    alpha = sprite.getchannel("A")
    if guide is not None:
        scale = guide.point(lambda value: min(255, max(0, (value - 128) * 2 + 128)))
        red, green, blue = sprite.convert("RGB").split()
        rgb = Image.merge("RGB", tuple(ImageChops.add(channel, scale, offset=-128)
                                      for channel in (red, green, blue)))
    else:
        rgb = sprite.convert("RGB")
    rgb = ImageEnhance.Contrast(rgb).enhance(1.12)
    src = rgb.quantize(colors=88, dither=Image.Dither.NONE).convert("RGBA")
    src.putalpha(alpha)
    shell = ImageChops.subtract(alpha, alpha.filter(ImageFilter.MinFilter(3)))
    ink = Image.new("RGBA", sprite.size, INK)
    ink.putalpha(shell.point(lambda amount: round(amount * .58)))
    src.alpha_composite(ink)
    # One restrained upper-left bevel. The shadow side stays warm and dark.
    mirror = Image.new("L", sprite.size)
    mirror.paste(alpha, (1, 1))
    bevel = ImageChops.subtract(alpha, mirror)
    bright = sprite.convert("L").point(lambda value: 144 if value > 116 else 0)
    gold = Image.new("RGBA", sprite.size, GLINT)
    gold.putalpha(ImageChops.multiply(bevel, bright))
    src.alpha_composite(gold)
    src.putalpha(alpha)
    return src


def family(reference, source, key, group, spec):
    span = BLOCK[key]
    row_start = group * span
    frames = [spec["frames"][row] for row in range(row_start, row_start + span)]
    cells = [[registered_cel(source, f, spec["scales"][row_start + offset])
              for f in row] for offset, row in enumerate(frames)]
    flat = [cel for row in cells for cel in row]
    left = min(x for _, x, _ in flat) - 4
    top = min(y for _, _, y in flat) - 4
    right = max(x + art.width for art, x, _ in flat) + 4
    bottom = max(y + art.height for art, _, y in flat) + 4
    width, height = max(64, right - left), max(64, bottom - top)
    cell = (width * 2, height * 2)
    count = sum(map(len, cells))
    columns = min(max(map(len, cells)), 4096 // cell[0])
    sheet = Image.new("RGBA", (cell[0] * columns, cell[1] * math.ceil(count / columns)))
    guide = None
    if key in REFERENCE_ROW:
        guide = material_guide(reference, group + REFERENCE_ROW[key], (width, height))
    placements = []
    index = 0
    for row_data in cells:
        places = []
        for art, x, y in row_data:
            placement = (x-left, y-top)
            local_guide = guide.crop((*placement, placement[0]+art.width, placement[1]+art.height)) if guide is not None else None
            painted = coat(art, local_guide)
            cell_art = Image.new("RGBA", (width, height))
            cell_art.alpha_composite(painted, placement)
            atlas_position = (index % columns * cell[0], index // columns * cell[1])
            sheet.alpha_composite(ImageOps.scale(cell_art, 2, Image.Resampling.NEAREST), atlas_position)
            places.append([*atlas_position, *cell])
            index += 1
        placements.append(places)
    assert max(sheet.size) <= 4096, (key, group, sheet.size)
    path = ASSETS / "cohesion" / f"{key}-{group}.png"
    sheet.save(path, optimize=True)
    return {"path":str(path.relative_to(ROOT)), "cells":placements, "offset":[left,top],
            "display":[width,height], "bytes":sheet.width*sheet.height*4,
            "sha256":hashlib.sha256(path.read_bytes()).hexdigest()}


def pickups():
    data = json.loads((ASSETS / "FORGE-ITEMS-PROVENANCE.json").read_text())["frames"]
    source = Image.open(ASSETS / "forge-items.png").convert("RGBA")
    supplies = Image.open(ASSETS / "campaign-field-supplies.png").convert("RGBA")
    legacy_grids = json.loads((ASSETS / "SOURCE-PIXEL-GRIDS.json").read_text())
    if "campaign-field-supplies.png" in legacy_grids:
        supplies = supplies.resize(tuple(legacy_grids["campaign-field-supplies.png"]), Image.Resampling.NEAREST)
    names = sorted(set(data) | {"heal", "repair", "shield"})
    sheet = Image.new("RGBA", (128 * 6, 128 * math.ceil(len(names) / 6)))
    result = {}
    for i, kind in enumerate(names):
        if kind in ("heal", "repair", "shield"):
            position = ("heal", "repair", "shield").index(kind) * 32
            sprite = supplies.crop((position, 0, position + 32, 32))
            display = [48., 48.]
            art_size = (48, 48)
        else:
            frame = dict(data[kind], origin=(0, 0))
            sprite, _, _ = registered_cel(source, frame, 1.)
            scale = frame["scale"]
            display = [(sprite.width + 4) * scale, (sprite.height + 4) * scale]
            art_size = (max(1, round(sprite.width*scale)), max(1, round(sprite.height*scale)))
        sprite = sprite.resize(art_size, Image.Resampling.BICUBIC)
        sprite.putalpha(sprite.getchannel("A").point(lambda value: 255 if value >= 125 else 0))
        color = coat(sprite, None)
        cel = Image.new("RGBA", (64, 64))
        pad = ((64-color.width)//2, (64-color.height)//2)
        cel.alpha_composite(color, pad)
        x, y = i % 6 * 128, i // 6 * 128
        sheet.alpha_composite(ImageOps.scale(cel, 2, Image.Resampling.NEAREST), (x, y))
        result[kind] = {"cell":[x,y,128,128],"display":display}
    sheet.save(ASSETS / "cohesion" / "pickups.png", optimize=True)
    return result


def gate_faces():
    source = Image.open(ASSETS / "m1-locks-and-traps.png").convert("RGBA")
    result = Image.new("RGBA", (256 * 6, 384 * 3))
    for material in range(3):
        for frame in range(6):
            cel = source.crop((frame * 64, material * 96, (frame + 1) * 64, (material + 1) * 96))
            cel = cel.resize((128, 192), Image.Resampling.NEAREST)
            paint = Image.new("RGBA", cel.size)
            pen = ImageDraw.Draw(paint)
            # Small staggered chamfers and copper inlays stay aligned with
            # the fixed jamb, while the gates' animated leaf keeps its mask.
            for x in (23, 102):
                for y in range(42, 171, 19):
                    pen.line([(x-3,y+2),(x,y),(x+4,y-1)], fill="#865940", width=1)
                    pen.point((x,y), fill="#d7a36b")
                pen.line([(x-3,31),(x-3,165)], fill="#a67852", width=1)
            paint.putalpha(ImageChops.multiply(paint.getchannel("A"),cel.getchannel("A")))
            cel = coat(cel, None)
            cel.alpha_composite(paint)
            result.alpha_composite(ImageOps.scale(cel, 2, Image.Resampling.NEAREST),
                                   (frame * 256, material * 384))
    result.save(ASSETS / "cohesion" / "gates.png", optimize=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("keys", type=Path)
    args = parser.parse_args()
    reference = Image.open(args.keys)
    atlas = json.loads((ASSETS / "CAMPAIGN-EXPANSION-PROVENANCE.json").read_text())["atlases"]
    report = {}
    (ASSETS / "cohesion").mkdir(exist_ok=True)
    for key, span in BLOCK.items():
        spec = atlas[key]
        source = Image.open(ROOT / spec["path"]).convert("RGBA")
        report[key] = {"rows_per_atlas":span, "families":[family(reference, source, key, n, spec)
                       for n in range(len(spec["frames"]) // span)]}
    pickup_cells = pickups()
    gate_faces()
    result = {"pickups": pickup_cells, "style":"Registered at one game pixel, baked material paint and two source texels per pixel.",
              "reference_sha256":hashlib.sha256(args.keys.read_bytes()).hexdigest(),
              "atlases":report}
    (ASSETS / "CAMPAIGN-COLOR-PASS.json").write_text(json.dumps(result, separators=(",", ":"))+"\n")
    print(sum(len(item["families"]) for item in report.values()), "atlas families registered")


if __name__ == "__main__":
    main()
