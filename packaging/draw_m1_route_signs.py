"""Draw the original Mission 1 wayfinding artwork directly on its final pixel grid."""

from pathlib import Path

from PIL import Image, ImageDraw


ASSETS = Path(__file__).resolve().parents[1] / "assets"
CELL = (192, 128)
INK = "#282332"
SHADOW = "#402b32"
WOOD = "#573729"
GRAIN = "#714935"
COPPER = "#88563b"
EDGE = "#bc865b"
LIGHT = "#e8b97e"
TEAL = "#8dd9cc"


def bevel(draw, box, cut, color):
    x, y, right, bottom = box
    draw.polygon([(x + cut, y), (right - cut, y), (right, y + cut),
                  (right, bottom - cut), (right - cut, bottom), (x + cut, bottom),
                  (x, bottom - cut), (x, y + cut)], fill=color)


def bolt(draw, x, y):
    bevel(draw, (x - 5, y - 5, x + 5, y + 5), 2, INK)
    bevel(draw, (x - 3, y - 3, x + 3, y + 3), 1, COPPER)
    draw.line([(x - 2, y - 2), (x + 1, y - 2)], fill=LIGHT, width=2)
    draw.point((x + 2, y + 1), fill=SHADOW)


def panel(draw, left, top, width, height):
    right, bottom = left + width - 1, top + height - 1
    bevel(draw, (left, top, right, bottom), 12, INK)
    bevel(draw, (left + 3, top + 3, right - 3, bottom - 3), 10, SHADOW)
    bevel(draw, (left + 5, top + 5, right - 5, bottom - 5), 8, COPPER)
    bevel(draw, (left + 9, top + 11, right - 9, bottom - 10), 7, WOOD)
    draw.line([(left + 11, top + 5), (right - 11, top + 5)], fill=EDGE, width=2)
    draw.line([(left + 16, top + 6), (right - 31, top + 6)], fill=LIGHT)
    draw.line([(left + 11, bottom - 5), (right - 11, bottom - 5)], fill=SHADOW, width=2)
    for x in range(left + 23, right - 28, 37):
        draw.line([(x, top + 12), (x + 11, top + 12), (x + 14, top + 14),
                   (x + 21, top + 14)], fill=GRAIN)
        draw.line([(x + 1, bottom - 12), (x + 16, bottom - 12),
                   (x + 19, bottom - 14), (x + 25, bottom - 14)], fill=GRAIN)
    for x in (left + 12, right - 12):
        bolt(draw, x, (top + bottom) // 2)


def post(draw, x, top, bottom):
    bevel(draw, (x - 7, top, x + 7, bottom), 3, INK)
    draw.rectangle((x - 4, top + 1, x + 4, bottom - 3), fill=WOOD)
    draw.line([(x - 3, top + 1), (x - 3, bottom - 4)], fill=EDGE, width=2)
    draw.line([(x + 2, top + 5), (x + 2, bottom - 3)], fill=GRAIN)
    draw.rectangle((x - 5, bottom - 6, x + 5, bottom - 3), fill=COPPER)


def arrow(draw, x, y, angle, color):
    from math import cos, radians, sin

    theta = radians(angle)
    # Wide shaft and stepped edges keep the direction legible in gameplay.
    shape = [(-17, -4), (3, -4), (3, -10), (7, -10), (17, 0),
             (7, 10), (3, 10), (3, 4), (-17, 4)]
    points = [(x + round(px * cos(theta) - py * sin(theta)),
               y + round(px * sin(theta) + py * cos(theta))) for px, py in shape]
    draw.polygon([(px, py + 3) for px, py in points], fill=INK)
    draw.polygon(points, fill=color)


def emblem(draw, kind, color):
    path = {
        "water": [(35, 65), (47, 57), (54, 57), (67, 65), (73, 65), (86, 57), (97, 57)],
        "terrace": [(34, 77), (52, 77), (52, 68), (70, 68), (70, 59), (88, 59), (88, 50), (105, 50)],
        "roots": [(67, 49), (67, 63), (54, 70), (44, 82)],
        "secret": [(43, 53), (77, 53), (87, 62), (87, 77), (43, 77), (43, 53)],
    }[kind]
    draw.line([(x, y + 2) for x, y in path], fill=INK, width=6)
    draw.line(path, fill=color, width=5)
    if kind == "water":
        draw.line([(x, y + 13) for x, y in path], fill=color, width=4)
    elif kind == "roots":
        draw.line([(67, 62), (81, 70), (90, 81)], fill=color, width=5)
        draw.line([(54, 70), (54, 79)], fill=color, width=3)
        draw.line([(81, 70), (92, 71)], fill=color, width=3)
    elif kind == "secret":
        draw.line([(51, 62), (74, 62)], fill=color, width=3)
        draw.line([(51, 69), (76, 69)], fill=color, width=3)


def plate(kind, read):
    image = Image.new("RGBA", CELL)
    draw = ImageDraw.Draw(image)
    for x in (66, 124):
        post(draw, x, 76, 111)
    panel(draw, 8, 36, 176, 59)
    draw.line([(119, 52), (119, 78)], fill=COPPER, width=2)
    color = TEAL if read else LIGHT
    emblem(draw, kind, color)
    arrow(draw, 145, 64, 0, color)
    if read:
        for x in (29, 162):
            draw.line([(x - 2, 44), (x + 2, 44)], fill="#ffe6ab", width=2)
    assert image.getbbox() == (8, 36, 184, 112)
    return image


def atlas():
    image = Image.new("RGBA", (768, 768))
    for row, kind in enumerate(("water", "terrace", "roots", "secret")):
        for state in range(2):
            image.paste(plate(kind, bool(state)), (state * CELL[0], row * CELL[1]))
    for column, angle in enumerate((0, -90, 90, -34)):
        cel = Image.new("RGBA", CELL)
        draw = ImageDraw.Draw(cel)
        post(draw, 96, 76, 111)
        panel(draw, 27, 33, 138, 62)
        arrow(draw, 96, 62, angle, TEAL if angle else LIGHT)
        image.paste(cel, (column * CELL[0], 512))
    draw = ImageDraw.Draw(image)
    panel(draw, 400, 12, 328, 62)
    panel(draw, 0, 652, 576, 68)
    # Crop a continuous timber upright for the height of the actual platform.
    post(draw, 423, 130, 253)
    for index, angle in enumerate((0, -90, 90)):
        arrow(draw, 480 + index * 96, 163, angle, "#ffffff")
    return image


if __name__ == "__main__":
    atlas().save(ASSETS / "m1-route-signs.png", optimize=True)
