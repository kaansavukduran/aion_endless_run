"""Draw the cliff cross-sections, relay pennant and charged shot in native atlas pixels."""
from pathlib import Path
import random
from PIL import Image, ImageDraw

CELL = 192
PALETTES = (
    ("382832", "71434c", "a56353", "ce8b69", "f3be85", "93494f"),
    ("222b40", "414767", "697899", "a1acc4", "e1e9ec", "a7d5df"),
    ("222630", "394247", "556354", "798262", "adb178", "757340"),
    ("382930", "664248", "995e52", "c3856b", "e4ac81", "bc7547"),
    ("27262e", "454340", "686750", "8a8b64", "b2af78", "809151"),
    ("29232f", "433745", "60505a", "837078", "ae8d87", "ec8a4c"),
)


def wall(kind):
    """Open centre stays empty; each drawn wedge recedes from the broken edge."""
    tile = Image.new("RGBA", (CELL, CELL))
    pen = ImageDraw.Draw(tile)
    dark, shade, mid, lit, glint, accent = ["#" + color for color in PALETTES[kind]]
    rng = random.Random(837 + kind)
    edges = [(127, 0), (141, 9), (137, 18), (111, 22), (116, 33), (99, 49),
             (112, 55), (103, 64), (84, 68), (85, 83), (73, 95), (80, 104),
             (65, 111), (66, 133), (51, 139), (40, 156), (42, 164), (20, 173), (7, 191)]
    pen.polygon([(0, 0), *edges, (0, 191)], fill=dark)
    y = 2
    while y < 178:
        width = max(7, 129 - (y * 111 // 192) + rng.randrange(-5, 6))
        height = rng.randrange(13, 24) if kind != 3 else 17
        pieces = 3 if width > 69 else 2
        left = -12 if (y // 17) % 2 else 0
        for index in range(pieces):
            right = width if index == pieces - 1 else (index + 1) * width // pieces + rng.randrange(-9, 5)
            bevel = rng.randrange(3, 8)
            bottom = y + height - rng.randrange(1, 5)
            pen.polygon([(left, y + 2), (left + bevel, y), (right - 7, y + 1),
                         (right, y + bevel), (right - 3, bottom - 4),
                         (right - bevel - 3, bottom), (left + 4, bottom - 1)], fill=shade)
            if y < 142:
                pen.polygon([(left + 2, y + 3), (left + bevel, y + 1), (right - 8, y + 2),
                             (right - bevel - 4, y + 6), (left + 6, y + 8)], fill=mid)
            if y < 70:
                pen.line([(left + bevel, y + 1), (right - 11, y + 2)], fill=lit, width=2)
            if kind == 0 and right - left > 24:
                pen.line([(left + 5, y + 10), (left + 15, y + 9), (right - 8, y + 7)], fill=mid)
            left = right + 2
        y += height
    if kind in (2, 4):
        for x, y, dx, dy in [(91, 4, -15, 46), (49, 25, -20, 47), (69, 25, 4, 28)]:
            points = [(x, y), (x + 2, y + 8), (x - 5, y + 13), (x - 3, y + 21), (x + dx, y + dy)]
            pen.line(points, shade, 6)
            pen.line(points[:-1], accent, 3)
            pen.ellipse((x - 10, y + 13, x - 3, y + 18), fill=lit)
    elif kind == 1:
        for x, y, length in [(26, 19, 25), (86, 12, 42), (93, 16, 22)]:
            pen.polygon([(x - 5, y), (x + 5, y), (x + 2, y + 7), (x - 1, y + length)], fill=mid)
            pen.line([(x - 3, y + 2), (x - 1, y + length - 6)], fill=accent, width=2)
    elif kind == 3:
        pen.line([(20, 0), (20, 31), (28, 39), (53, 39)], fill=dark, width=12)
        pen.line([(19, 0), (19, 30), (27, 37), (53, 37)], fill=accent, width=7)
        pen.line([(17, 0), (17, 28), (23, 34)], fill=glint, width=2)
        for x, y in [(17, 14), (40, 37)]:
            pen.rectangle((x - 4, y - 3, x + 5, y + 4), fill=lit, outline=dark)
    elif kind == 5:
        points = [(62, 34), (52, 50), (57, 61), (41, 73), (42, 85), (31, 101)]
        pen.line(points, "#894949", 4)
        pen.line(points[1:4], accent, 2)
    return tile


def ember(frame):
    tile = Image.new("RGBA", (CELL, CELL))
    pen = ImageDraw.Draw(tile)
    trails = [(18, 49, 25), (9, 37, 31), (20, 45, 9), (8, 42, 23)][frame]
    def shape(points, color):
        pen.polygon(points, fill="#" + color)
    # Three nested stepped flame lobes meet at an incandescent contact head.
    shape([(trails[0], 95), (48, 93), (31, 82), (72, 86), (57, 72), (105, 82),
           (133, 67), (161, 70), (178, 83), (181, 96), (169, 114), (148, 122),
           (121, 122), (104, 114), (62, 126), (76, 113), (trails[1], 117),
           (57, 102), (trails[2], 106)], "76354b")
    shape([(35, 96), (78, 95), (62, 80), (106, 90), (132, 74), (156, 74),
           (170, 84), (175, 95), (160, 111), (139, 117), (119, 113), (81, 119),
           (96, 106), (56, 109), (69, 101)], "d4494f")
    shape([(55, 98), (104, 96), (92, 86), (119, 90), (138, 79), (156, 78),
           (169, 89), (165, 101), (148, 111), (122, 106), (87, 111), (99, 102)], "ff8958")
    shape([(98, 98), (126, 93), (143, 82), (155, 82), (163, 91), (159, 98),
           (146, 105), (126, 102), (110, 104)], "ffd18a")
    shape([(137, 94), (146, 84), (154, 85), (157, 92), (149, 98), (135, 100)], "fff0bf")
    for i in range(3):
        x = 8 + (frame * 9 + i * 19) % 48
        y = 83 + (frame * 5 + i * 17) % 34
        pen.line((x, y, x + 3 + i * 2, y - 1), fill="#ef775d", width=2)
    return tile


def pennant(frame):
    tile = Image.new("RGBA", (CELL, CELL))
    pen = ImageDraw.Draw(tile)
    wave = (0, -6, 3)[frame]
    pen.polygon([(37, 184), (55, 184), (60, 191), (30, 191)], fill="#493b42")
    pen.rectangle((40, 23, 49, 184), fill="#513b42")
    pen.rectangle((42, 23, 46, 182), fill="#af7858")
    pen.line((42, 25, 42, 146), fill="#e7b976", width=2)
    pen.polygon([(44, 4), (52, 15), (51, 22), (45, 28), (37, 20), (37, 15)], fill="#593d40")
    pen.polygon([(44, 8), (48, 15), (45, 22), (40, 18)], fill="#efc582")
    outline = [(48, 29), (71, 28), (95, 33), (116, 29 + wave), (148, 32 + wave),
               (131, 51 + wave), (151, 65 + wave), (121, 64 + wave), (100, 72), (74, 66), (48, 69)]
    pen.polygon(outline, fill="#4e3442")
    pen.polygon([(50, 32), (72, 31), (95, 37), (116, 32 + wave), (141, 35 + wave),
                 (125, 51 + wave), (141, 61 + wave), (119, 60 + wave), (99, 67), (73, 62), (50, 65)], fill="#ad5953")
    pen.polygon([(52, 34), (72, 32), (88, 36), (86, 59), (73, 60), (52, 63)], fill="#d0785a")
    pen.line([(52, 34), (72, 32), (94, 38), (118, 33 + wave), (140, 36 + wave)], fill="#f2b873", width=2)
    pen.line([(60, 55), (68, 41), (77, 53)], fill="#f6d295", width=4)
    for y in (33, 60):
        pen.rectangle((43, y, 53, y + 4), fill="#d8a86a", outline="#623f43")
    return tile


def flock_badge():
    tile = Image.new("RGBA", (CELL, CELL))
    pen = ImageDraw.Draw(tile)
    # A brass halo over a wool medallion makes the little flock pickup recognisable.
    pen.ellipse((37, 12, 150, 46), fill="#50323c")
    pen.ellipse((44, 16, 144, 38), fill="#e9ad62")
    pen.ellipse((51, 20, 135, 31), fill="#503943")
    pen.line([(53, 21), (67, 16), (95, 15), (104, 16)], fill="#ffe2a3", width=3)
    tufts = [(58, 80), (82, 64), (111, 65), (133, 82), (139, 110),
             (128, 133), (100, 147), (71, 137), (52, 116)]
    for center_x, center_y in tufts:
        pen.ellipse((center_x - 23, center_y - 24, center_x + 23, center_y + 24), fill="#654650")
    for center_x, center_y in tufts:
        pen.ellipse((center_x - 17, center_y - 18, center_x + 17, center_y + 18), fill="#d7b89a")
    pen.ellipse((60, 68, 134, 139), fill="#f0d5b1")
    pen.polygon([(80, 98), (91, 97), (92, 84), (105, 84), (106, 97), (119, 97),
                 (118, 110), (105, 110), (104, 123), (91, 123), (91, 110), (80, 110)], fill="#a45658")
    return tile


if __name__ == "__main__":
    atlas = Image.new("RGBA", (CELL * 6, CELL * 3))
    for row, tiles in enumerate(([wall(n) for n in range(6)], [ember(n) for n in range(4)],
                                 [pennant(n) for n in range(3)] + [flock_badge()])):
        for column, tile in enumerate(tiles):
            atlas.paste(tile, (CELL * column, CELL * row))
    root = Path(__file__).resolve().parents[1]
    atlas.save(root / "assets/runner-field-details.png", optimize=True)
