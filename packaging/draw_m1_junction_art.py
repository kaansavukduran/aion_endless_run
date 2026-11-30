#!/usr/bin/env python3
"""Draw the original Mission 1 hoist and sills at one pixel per world unit."""
from pathlib import Path

from PIL import Image, ImageDraw


INK = '#202831'
TAR = '#2b343c'
DARK = '#35464a'
SHADE = '#415a5a'
PATINA = '#53736c'
PLATE = '#658076'
LIGHT = '#91a58c'
GLOW = '#bac9a5'
WOOD_DARK = '#442f2e'
WOOD = '#6c4e40'
GRAIN = '#9e7250'
BRONZE_DARK = '#725141'
BRONZE = '#a37a50'
BRONZE_LIT = '#d5af71'
BRASS = '#eed194'


def tile(width, height):
    art = Image.new('RGBA', (width, height))
    return art, ImageDraw.Draw(art)


def rivet(draw, x, y, metal=BRONZE):
    draw.rectangle((x, y, x + 2, y + 2), fill=INK)
    draw.rectangle((x, y, x + 1, y + 1), fill=metal)
    draw.point((x, y), fill=BRONZE_LIT if metal == BRONZE else LIGHT)


def lift_roof():
    art, draw = tile(148, 40)
    draw.polygon([(0, 0), (147, 0), (147, 7), (143, 12), (102, 12), (96, 18),
                  (52, 18), (46, 12), (4, 12), (0, 8)], fill=INK)
    draw.rectangle((2, 1, 145, 2), fill=LIGHT)
    draw.rectangle((2, 3, 145, 8), fill=SHADE)
    draw.rectangle((3, 3, 144, 4), fill=PLATE)
    draw.rectangle((5, 8, 142, 9), fill=PATINA)
    for x in (9, 120):
        draw.polygon([(x, 5), (x + 18, 5), (x + 18, 11), (x + 13, 16),
                      (x + 6, 16), (x, 11)], fill=TAR)
        draw.line((x + 1, 6, x + 17, 6), fill=BRONZE, width=2)
        rivet(draw, x + 3, 9)
        rivet(draw, x + 13, 9)
    for x in (30, 37, 105, 112):
        draw.polygon([(x, 4), (x + 3, 4), (x + 1, 8), (x - 2, 8)], fill=BRONZE_LIT)
    draw.polygon([(52, 8), (95, 8), (100, 14), (100, 28), (93, 35), (53, 35),
                  (46, 29), (46, 15)], fill=INK)
    draw.polygon([(53, 10), (94, 10), (98, 15), (98, 27), (93, 32), (54, 32),
                  (48, 27), (48, 16)], fill=SHADE)
    draw.line((48, 16, 54, 10, 93, 10), fill=LIGHT, width=2)
    draw.rectangle((54, 17, 91, 27), fill=INK)
    draw.rectangle((55, 18, 91, 21), fill=BRONZE_DARK)
    for x in range(57, 91, 4):
        draw.line((x, 19, x + 1, 25), fill=BRONZE, width=2)
    draw.line((55, 25, 91, 25), fill=BRONZE_DARK)
    draw.rectangle((63, 29, 83, 34), fill=TAR)
    draw.rectangle((67, 30, 79, 32), fill=BRONZE_DARK)
    draw.line((69, 30, 77, 30), fill=BRONZE_LIT)
    for x in (50, 94):
        rivet(draw, x, 22, PATINA)
    return art


def lift_deck():
    art, draw = tile(130, 16)
    draw.polygon([(0, 0), (129, 0), (129, 12), (124, 15), (5, 15), (0, 12)], fill=INK)
    draw.rectangle((1, 0, 128, 1), fill=GLOW)
    draw.rectangle((9, 2, 120, 4), fill=PATINA)
    draw.rectangle((11, 5, 118, 12), fill=WOOD_DARK)
    for index, x in enumerate(range(12, 118, 18)):
        end = min(x + 16, 118)
        draw.rectangle((x, 5, end, 10), fill=WOOD)
        draw.line((x + 1, 5, end - 1, 5), fill=GRAIN)
        draw.line((x + 6, 7 + index % 2, end - 1, 7 + index % 2), fill=BRONZE_DARK)
        draw.point((end - 3, 9), fill=BRONZE)
    draw.line((9, 12, 120, 12), fill=SHADE, width=2)
    for x in (1, 117):
        draw.polygon([(x, 2), (x + 11, 2), (x + 11, 10), (x + 7, 13), (x + 2, 13),
                      (x, 10)], fill=SHADE)
        draw.rectangle((x + 1, 3, x + 10, 4), fill=PLATE)
        draw.rectangle((x + 3, 7, x + 8, 9), fill=BRONZE_LIT)
        draw.line((x + 3, 7, x + 8, 7), fill=BRASS)
    return art


def guide():
    art, draw = tile(12, 42)
    draw.rectangle((0, 0, 11, 41), fill=INK)
    draw.rectangle((2, 0, 8, 41), fill=SHADE)
    draw.line((2, 0, 2, 41), fill=PLATE)
    draw.line((4, 0, 4, 41), fill=PATINA)
    draw.line((8, 0, 8, 41), fill=DARK)
    draw.rectangle((1, 12, 10, 17), fill=TAR)
    draw.line((1, 12, 10, 12), fill=BRONZE_DARK)
    rivet(draw, 4, 14)
    return art


def foot():
    art, draw = tile(22, 11)
    draw.polygon([(6, 0), (15, 0), (17, 4), (20, 4), (20, 7), (21, 7), (21, 10),
                  (0, 10), (0, 7), (1, 7), (1, 4), (4, 4)], fill=INK)
    draw.polygon([(6, 0), (14, 0), (16, 4), (19, 5), (19, 7), (2, 7), (2, 5),
                  (5, 4)], fill=SHADE)
    draw.line((3, 5, 6, 5, 7, 2), fill=PATINA)
    draw.line((2, 7, 19, 7), fill=PLATE)
    rivet(draw, 4, 6)
    rivet(draw, 14, 6)
    return art


def sill(variant):
    art, draw = tile(36, 18)
    draw.rectangle((0, 0, 35, 17), fill=INK)
    draw.line((0, 0, 35, 0), fill=GLOW)
    draw.rectangle((0, 1, 35, 4), fill=PATINA)
    draw.polygon([(0, 6), (2, 3), (33, 3), (35, 5), (35, 12), (33, 15),
                  (2, 15), (0, 13)], fill=DARK)
    draw.polygon([(1, 7), (4, 4), (32, 4), (34, 6), (34, 11), (31, 13),
                  (4, 13), (1, 11)], fill=SHADE if variant % 2 == 0 else PATINA)
    draw.line((3, 6, 5, 4, 29, 4), fill=LIGHT)
    draw.line((8, 12, 31, 12, 33, 10), fill=INK)
    draw.line((10 + variant * 2, 7, 17 + variant * 4, 7), fill=PLATE)
    draw.line((14, 10, 19 + variant * 2, 10), fill=DARK)
    draw.line((15, 16, 35, 16), fill=TAR)
    for x in (4, 28):
        rivet(draw, x, 8)
    return art


def brace():
    art, draw = tile(28, 22)
    draw.polygon([(0, 0), (27, 0), (27, 4), (9, 19), (7, 21), (0, 21)], fill=INK)
    draw.polygon([(1, 1), (26, 1), (26, 3), (8, 18), (6, 20), (1, 20)], fill=SHADE)
    draw.polygon([(3, 2), (23, 2), (6, 14), (5, 18), (3, 18)], fill=PATINA)
    draw.line((4, 17, 5, 13, 20, 2), fill=LIGHT)
    draw.line((6, 15, 18, 6), fill=BRONZE_DARK, width=2)
    rivet(draw, 3, 2)
    rivet(draw, 3, 15)
    return art


def clamp():
    art, draw = tile(15, 18)
    draw.polygon([(0, 0), (14, 0), (14, 13), (11, 17), (3, 17), (0, 13)], fill=INK)
    draw.rectangle((1, 1, 13, 12), fill=SHADE)
    draw.line((1, 1, 13, 1), fill=LIGHT)
    draw.rectangle((3, 4, 11, 10), fill=BRONZE_DARK)
    draw.line((3, 4, 11, 4), fill=BRONZE)
    rivet(draw, 4, 6)
    rivet(draw, 9, 6)
    return art


def main():
    atlas = Image.new('RGBA', (160, 128))
    diagonal = brace()
    pieces = (
        (lift_roof(), (0, 0)), (lift_deck(), (0, 42)),
        (guide(), (0, 60)), (foot(), (14, 60)), (diagonal, (38, 60)),
        (clamp(), (68, 60)), (diagonal.transpose(Image.Transpose.FLIP_LEFT_RIGHT), (86, 60)),
    )
    for art, origin in pieces:
        atlas.paste(art, origin)
    for index in range(3):
        atlas.paste(sill(index), (index * 36, 106))
    target = Path(__file__).resolve().parents[1] / 'assets/m1-junction-materials.png'
    atlas.save(target, optimize=True)


if __name__ == '__main__':
    main()
