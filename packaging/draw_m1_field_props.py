"""Register the newly drawn Mission 1 gate, field supplies and signal art."""
import argparse
import hashlib
from pathlib import Path

from PIL import Image, ImageChops, ImageEnhance, ImageFilter


ASSETS = Path(__file__).resolve().parents[1] / "assets" / "cohesion"
SCALE = 3
PROP_SIZE = (128, 96)
PROP_ORIGIN = (64, 88)


def source_cels(path):
    sheet = Image.open(path).convert("RGBA")
    width, height = sheet.size
    cels = []
    for index in range(6):
        x, y = index % 3, index // 3
        cel = sheet.crop((x * width // 3, y * height // 2,
                          (x + 1) * width // 3, (y + 1) * height // 2))
        alpha = cel.getchannel("A").point(lambda value: 255 if value >= 150 else 0)
        alpha = alpha.filter(ImageFilter.MedianFilter(3))
        if not alpha.getbbox():
            raise ValueError(f"Missing transparent prop cel {index}")
        cel.putalpha(alpha)
        cels.append(cel.crop(alpha.getbbox()))
    return cels


def pixel_size(art, width, height, scale):
    return art.resize((width * scale, height * scale), Image.Resampling.LANCZOS)


def ink(art):
    alpha = art.getchannel("A").point(lambda value: 255 if value >= 134 else 0)
    source = ImageEnhance.Contrast(art.convert("RGB")).enhance(1.06)
    rgb = source.quantize(colors=140, dither=Image.Dither.NONE).convert("RGBA")
    rgb.putalpha(alpha)
    edge = ImageChops.subtract(alpha, alpha.filter(ImageFilter.MinFilter(3)))
    outline = Image.new("RGBA", art.size, "#2e2027")
    outline.putalpha(edge.point(lambda value: round(value * .54)))
    rgb.alpha_composite(outline)
    rgb.putalpha(alpha)
    return rgb


def at_base(cel, art, center, foot):
    cel.alpha_composite(art, (center - art.width // 2, foot - art.height))


def compose_gate(frame_art, door_art):
    frame = ink(pixel_size(frame_art, 118, 180, 2))
    door = ink(pixel_size(door_art, 72, 134, 2))
    canvas = Image.new("RGBA", (1536, 1152))
    for material, tint in enumerate(("#bd966e", "#8ba6a0", "#aea17b")):
        base = Image.blend(frame, Image.new("RGBA", frame.size, tint), .13)
        base.putalpha(frame.getchannel("A"))
        aperture = Image.new("RGBA", (256, 384))
        at_base(aperture, base, 128, 384)
        for frame_number, lifted in enumerate((0, 19, 47, 77, 108, 134)):
            cel = Image.new("RGBA", (256, 384))
            # Physically raise the new slab behind the fixed head and jambs.
            # Skin and feet stay in exactly the same position on all six cels.
            crop = door.crop((0, lifted * 2, door.width, door.height))
            if crop.height:
                cel.alpha_composite(crop, (128 - door.width // 2, 378 - lifted * 2 - crop.height))
            cel.alpha_composite(aperture)
            canvas.alpha_composite(cel, (frame_number * 256, material * 384))
    return canvas


def light_beacon(cel, center, foot, frame):
    # Light the painted glass in place, including its fixed pixel silhouette.
    power = (.54, .82, 1.02, 1.21)[frame]
    for y in range(foot - 76 * SCALE, foot - 67 * SCALE):
        for x in range(center - 10 * SCALE, center + 10 * SCALE):
            red, green, blue, alpha = cel.getpixel((x, y))
            if alpha and red > 115 and red > green * 1.12:
                cel.putpixel((x, y), tuple(min(255, round(value * power))
                                           for value in (red, green, blue)) + (alpha,))


def compose_props(art):
    width, height = (value * SCALE for value in PROP_SIZE)
    center, foot = (value * SCALE for value in PROP_ORIGIN)
    sheet = Image.new("RGBA", (width * 4, height * 3))
    ammo = ink(pixel_size(art[2], 77, 49, SCALE))
    cabinet = ink(pixel_size(art[3], 50, 76, SCALE))
    crate = ink(pixel_size(art[4], 52, 44, SCALE))
    roof = ink(pixel_size(art[5], 120, 34, SCALE))
    for frame in range(4):
        cel = Image.new("RGBA", (width, height))
        at_base(cel, cabinet, center, foot)
        light_beacon(cel, center, foot, frame)
        sheet.alpha_composite(cel, (frame * width, height))
    for index, prop in enumerate((ammo, crate, roof)):
        cel = Image.new("RGBA", (width, height))
        at_base(cel, prop, center, foot)
        sheet.alpha_composite(cel, (index * width, 0))
    return sheet.crop((0, 0, width * 4, height * 2))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    args = parser.parse_args()
    art = source_cels(args.source)
    compose_gate(art[0], art[1]).save(ASSETS / "gates.png", optimize=True)
    compose_props(art).save(ASSETS / "field-props.png", optimize=True)
    print("Field prop key sheet", hashlib.sha256(args.source.read_bytes()).hexdigest())


if __name__ == "__main__":
    main()
