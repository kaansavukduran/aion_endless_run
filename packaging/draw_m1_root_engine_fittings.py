"""Draw the new Root Engine hardware cels. The approved body atlas is untouched."""

from pathlib import Path

from PIL import Image, ImageDraw


DESTINATION = Path(__file__).resolve().parents[1] / "assets" / "m1-root-engine-fittings.png"
SIZE = 128
COLS = 5
INK = "#211d25"
WOOD = "#563932"
SHADE = "#754e41"
MIDDLE = "#a47151"
COPPER = "#c59461"
EDGE = "#e8bc84"
GLOW = "#ffe1a0"
EMBER = "#b95e45"
ASH = "#514b4a"
MOSS = "#77794e"
TEAL = "#578a83"
ICE = "#b4e4c6"


class PixelDraw:
    """Structural landmarks stay on the old 64-unit drawing grid."""

    def __init__(self, image):
        self.image = image
        self.native = ImageDraw.Draw(image)

    def polygon(self, points, fill):
        self.native.polygon([(2*x, 2*y) for x, y in points], fill=fill)

    def line(self, points, fill, width=1):
        self.native.line([(2*x, 2*y) for x, y in points], fill=fill, width=2*width)

    def rectangle(self, box, fill):
        x, y, right, bottom = box
        self.native.rectangle((2*x, 2*y, 2*right+1, 2*bottom+1), fill=fill)


def material_detail(cel, index):
    """Add native single-pixel bevels, casting, oxide and bark clusters."""
    texture = cel.image.load()
    pigments = {
        (86, 57, 50, 255): ("#47312d", "#6f4c36"),
        (117, 78, 65, 255): ("#5b4037", "#8d6046"),
        (164, 113, 81, 255): ("#8c5c45", "#bc8b5e"),
        (197, 148, 97, 255): ("#a87652", "#dab17a"),
        (119, 121, 78, 255): ("#56553d", "#9d9d5c"),
        (87, 138, 131, 255): ("#446a58", "#8ca986"),
        (185, 94, 69, 255): ("#8f503b", "#d78154"),
    }
    marks = cel.native
    # Shape the darkest outline against the illuminated wood of the body.
    for y in range(2, SIZE-2):
        for x in range(2, SIZE-2):
            current = texture[x, y]
            if current == (33, 29, 37, 255) and texture[x-1, y][3] == 0:
                marks.point((x, y), fill="#4b382e")
                continue
            colors = pigments.get(current)
            if colors is None or texture[x, y-1][3] == 0:
                continue
            band = (x*23 + y*17 + x*y + (x//9 + y//6)*13) % 53
            if band == 6 and texture[x+1, y] == current:
                marks.line((x, y, x+1, y), fill=colors[0])
            elif band == 21 and texture[x-1, y] == current:
                marks.point((x, y), fill=colors[1])
    if index in (10, 11, 12, 13, 14):
        # The moss sits on a bevel, with root veins growing over the bronze.
        points = [(36, 61), (44, 56), (52, 55), (62, 49)] if index < 13 else [(32, 99), (43, 91), (53, 88), (64, 81)]
        marks.line(points, fill="#524e37", width=3)
        marks.line(points, fill="#898652")
        for x, y in points[1:-1]:
            marks.line((x, y, x+3, y-3), fill="#acac6d")
    if index in (3, 4, 8):
        for x, y in ((32, 54), (45, 38), (79, 38), (92, 54), (46, 86), (80, 90)):
            marks.rectangle((x-1, y, x+2, y+2), fill="#624435")
            marks.point((x, y), fill="#edbb82")
    elif index in (5, 9):
        for x, y in ((45, 46), (44, 77), (82, 46), (83, 77)):
            marks.line((x, y, x+2, y+1), fill="#f5e1a1" if index == 5 else "#d5f1cc")


def socket(draw, warning=False, broken=False):
    draw.polygon([(13, 24), (18, 24), (18, 19), (25, 19), (25, 16), (40, 16),
                  (40, 19), (47, 19), (47, 25), (51, 25), (51, 39), (45, 39),
                  (45, 45), (38, 45), (38, 48), (25, 48), (25, 45), (18, 45),
                  (18, 40), (13, 40)], fill=INK)
    draw.polygon([(17, 26), (22, 26), (22, 21), (29, 21), (29, 18), (38, 18),
                  (38, 21), (44, 21), (44, 26), (48, 26), (48, 37), (43, 37),
                  (43, 43), (36, 43), (36, 45), (27, 45), (27, 42), (21, 42),
                  (21, 37), (17, 37)], fill=WOOD if broken else SHADE)
    draw.line([(21, 26), (21, 22), (27, 22), (27, 20), (39, 20), (39, 22), (44, 22)],
              fill=MIDDLE if broken else EDGE, width=2)
    draw.polygon([(24, 25), (41, 25), (44, 29), (44, 36), (40, 40), (25, 40),
                  (21, 36), (21, 29)], fill=INK)
    draw.rectangle((18, 30, 20, 33), fill=MOSS if broken else COPPER)
    draw.rectangle((45, 31, 47, 34), fill=ASH if broken else COPPER)
    if broken:
        draw.line([(27, 25), (27, 30), (32, 33), (31, 38), (35, 41)], fill=ASH, width=3)
        draw.line([(36, 26), (34, 30), (39, 34), (41, 34)], fill=WOOD, width=2)
        return
    draw.polygon([(25, 27), (39, 27), (42, 31), (42, 35), (38, 38), (26, 38),
                  (23, 35), (23, 30)], fill=EMBER if warning else MIDDLE)
    draw.rectangle((27, 30, 38, 35), fill=GLOW if warning else WOOD)
    if warning:
        draw.rectangle((29, 31, 37, 33), fill="#fff4cb")
        draw.line([(16, 23), (16, 18), (21, 18), (21, 14), (27, 14)], fill=GLOW, width=2)
        draw.line([(47, 42), (49, 42), (49, 46), (43, 46)], fill=EMBER, width=2)


def shutters(draw, stage):
    draw.polygon([(5, 23), (11, 23), (11, 15), (20, 15), (20, 10), (44, 10),
                  (44, 15), (53, 15), (53, 23), (59, 23), (59, 42), (52, 42),
                  (52, 50), (44, 50), (44, 54), (20, 54), (20, 50), (12, 50),
                  (12, 42), (5, 42)], fill=INK)
    front = {1: MIDDLE, 2: COPPER, 3: SHADE}[stage]
    trim = {1: COPPER, 2: EDGE, 3: EMBER}[stage]
    for side in range(2):
        flip = (lambda p: p) if side == 0 else (lambda p: (64 - p[0], p[1]))

        def facet(points, fill):
            draw.polygon([flip(p) for p in points], fill=fill)

        facet([(8, 25), (14, 19), (21, 19), (21, 13), (29, 13), (29, 50), (22, 50),
               (22, 46), (15, 46), (15, 39), (8, 39)], SHADE)
        facet([(13, 27), (19, 23), (22, 23), (23, 17), (28, 17), (28, 46), (25, 46),
               (22, 42), (18, 42), (18, 37), (13, 36)], front)
        facet([(12, 25), (16, 20), (23, 20), (23, 16), (28, 16), (28, 19), (25, 19),
               (25, 23), (19, 23), (17, 27), (12, 27)], trim)
        facet([(17, 35), (22, 34), (22, 29), (27, 29), (27, 32), (25, 32),
               (25, 37), (23, 39), (20, 38), (20, 40), (17, 37)], WOOD)
        facet([(12, 31), (15, 31), (15, 34), (12, 34)], EDGE)
        facet([(22, 46), (25, 46), (25, 49), (22, 49)], COPPER)
    draw.rectangle((31, 23, 33, 40), fill=TEAL if stage == 2 else EMBER)
    if stage == 3:
        draw.line([(22, 13), (25, 20), (21, 26), (25, 32), (23, 42)], fill=INK, width=2)
        draw.line([(44, 27), (39, 33), (44, 42), (43, 48)], fill=EMBER, width=2)


def collar(draw, late=False):
    cooler = ICE if late else GLOW
    trim = TEAL if late else COPPER
    for side in range(2):
        flip = (lambda p: p) if side == 0 else (lambda p: (64 - p[0], p[1]))
        draw.polygon([flip(p) for p in [(11, 26), (16, 26), (16, 20), (22, 20), (22, 15),
                     (29, 15), (29, 17), (24, 19), (22, 24), (20, 24), (20, 41), (23, 41),
                     (23, 46), (28, 46), (28, 49), (20, 49), (20, 45), (15, 45), (15, 39),
                     (11, 39)]], fill=INK)
        draw.line([flip(p) for p in [(16, 40), (17, 27), (22, 23), (24, 18), (28, 18)]], fill=trim, width=2)
        draw.line([flip(p) for p in [(19, 34), (19, 27), (23, 24)]], fill=cooler, width=2)
        draw.line([flip(p) for p in [(22, 43), (26, 46), (29, 46)]], fill=cooler, width=2)
    draw.rectangle((28, 16, 36, 17), fill=trim)
    draw.rectangle((28, 48, 36, 49), fill=trim)


def debris(draw):
    draw.polygon([(7, 38), (12, 35), (16, 26), (27, 26), (33, 22), (42, 23), (48, 27),
                  (54, 30), (55, 39), (49, 42), (16, 42), (7, 40)], fill=INK)
    draw.polygon([(11, 37), (16, 33), (18, 27), (28, 27), (35, 24), (42, 25), (50, 28),
                  (52, 34), (46, 39), (16, 39)], fill=SHADE)
    draw.polygon([(17, 33), (18, 28), (27, 28), (35, 25), (42, 25), (47, 28), (42, 30),
                  (35, 29), (28, 33)], fill=MIDDLE)
    draw.line([(24, 31), (30, 31), (35, 28), (39, 28)], fill=EDGE, width=2)
    draw.line([(35, 30), (32, 33), (34, 37), (30, 40)], fill=INK, width=2)
    draw.polygon([(40, 38), (43, 34), (46, 34), (46, 31), (49, 30), (50, 34), (46, 37)], fill=MOSS)


def core_fragment(draw):
    draw.polygon([(18, 35), (21, 28), (25, 26), (25, 20), (33, 17), (43, 22), (43, 29),
                  (47, 33), (43, 40), (22, 39)], fill=INK)
    draw.polygon([(23, 35), (25, 29), (29, 27), (29, 21), (34, 19), (40, 24), (40, 30),
                  (44, 34), (40, 38), (27, 38)], fill=MIDDLE)
    draw.polygon([(28, 34), (30, 27), (34, 24), (39, 26), (39, 34), (34, 36)], fill=EMBER)
    draw.line([(31, 31), (34, 27), (38, 27)], fill=GLOW, width=2)
    draw.rectangle((32, 30, 34, 32), fill=EDGE)


def shoulder(draw, stage):
    plate = {1: MIDDLE, 2: TEAL, 3: EMBER}[stage]
    seam = {1: EDGE, 2: ICE, 3: GLOW}[stage]
    draw.polygon([(7, 33), (11, 29), (11, 24), (17, 24), (17, 18), (24, 18),
                  (24, 15), (40, 15), (40, 19), (49, 19), (49, 23), (53, 23),
                  (53, 34), (48, 34), (48, 41), (40, 41), (40, 47), (24, 47),
                  (24, 43), (16, 43), (16, 39), (7, 39)], fill=INK)
    draw.polygon([(10, 33), (16, 27), (19, 24), (20, 21), (27, 21), (27, 17),
                  (37, 17), (37, 21), (48, 21), (50, 25), (49, 31), (44, 34),
                  (44, 41), (38, 41), (38, 45), (27, 45), (27, 40), (20, 40),
                  (20, 36), (10, 36)], fill=WOOD)
    draw.polygon([(14, 32), (18, 27), (22, 26), (22, 23), (30, 23), (30, 20),
                  (39, 20), (39, 23), (47, 23), (47, 28), (42, 28), (42, 32),
                  (37, 33), (37, 37), (31, 38), (25, 36), (23, 38), (17, 35)], fill=plate)
    draw.line([(13, 32), (18, 28), (22, 28), (22, 24), (29, 24), (29, 21),
               (35, 21)], fill=MOSS if stage == 1 else seam, width=2)
    draw.line([(17, 35), (23, 33), (28, 31), (30, 27), (39, 27), (41, 25)], fill=SHADE, width=2)
    draw.rectangle((31, 37, 36, 43), fill=COPPER)
    draw.rectangle((32, 37, 34, 40), fill=seam)
    if stage > 1:
        draw.line([(29, 20), (31, 24), (28, 27), (29, 31), (25, 35)], fill=INK, width=2)
        draw.rectangle((40, 25, 43, 27), fill=seam)


def tread(draw, exposed=False):
    draw.polygon([(24, 13), (39, 13), (39, 18), (44, 18), (44, 34), (49, 34),
                  (49, 43), (54, 43), (57, 49), (57, 55), (8, 55), (8, 49),
                  (14, 47), (14, 42), (20, 38), (20, 19), (24, 19)], fill=INK)
    draw.rectangle((25, 16, 38, 37), fill=WOOD)
    draw.rectangle((30, 19, 36, 36), fill=TEAL if exposed else MIDDLE)
    draw.rectangle((30, 20, 32, 28), fill=ICE if exposed else COPPER)
    draw.polygon([(12, 50), (18, 48), (18, 43), (24, 40), (24, 35), (39, 35),
                  (39, 39), (46, 39), (46, 46), (52, 46), (54, 51), (53, 53),
                  (12, 53)], fill=SHADE)
    draw.line([(14, 49), (20, 47), (23, 42), (30, 41), (34, 39), (41, 41),
               (46, 48)], fill=MOSS, width=3)
    draw.line([(27, 51), (32, 48), (31, 45), (37, 44)], fill=COPPER, width=2)
    draw.line([(12, 53), (25, 53), (25, 50), (32, 50), (32, 53), (52, 53)], fill=WOOD, width=2)


CELS = (
    socket, lambda d: socket(d, warning=True), lambda d: socket(d, broken=True),
    lambda d: shutters(d, 1), lambda d: shutters(d, 2), collar, debris, core_fragment,
    lambda d: shutters(d, 3), lambda d: collar(d, late=True),
    lambda d: shoulder(d, 1), lambda d: shoulder(d, 2), lambda d: shoulder(d, 3),
    tread, lambda d: tread(d, exposed=True),
)

if __name__ == "__main__":
    atlas = Image.new("RGBA", (SIZE * COLS, SIZE * ((len(CELS) + COLS - 1) // COLS)))
    for index, cel in enumerate(CELS):
        tile = Image.new("RGBA", (SIZE, SIZE))
        pen = PixelDraw(tile)
        cel(pen)
        material_detail(pen, index)
        atlas.paste(tile, (SIZE * (index % COLS), SIZE * (index // COLS)))
    atlas.save(DESTINATION)
