"""Draw the Quay skimmer's six authored break-up cels on its original pixel grid."""

from pathlib import Path

from PIL import Image, ImageDraw
from inspect_visual_assets import preserve_grid_at_minimum


CELL = (144, 92)
POSES = [
    (4, 0, (-9, -24), (28, -16), (0, -30)),
    (9, 4, (-13, -31), (37, -28), (-3, -17)),
    (16, 5, (-15, -20), (44, -11), (-7, 2)),
    (20, 8, (-19, -6), (49, 0), (-10, 17)),
    (22, 6, (-22, 2), (49, 0), (-13, 26)),
    (23, 6, (-24, 4), (49, 0), (-14, 36)),
]
INK = "#20222a"
DARK = "#363635"
RUST = "#725136"
BRONZE = "#af7940"
LIGHT = "#dcaf65"
PATINA = "#42654e"
GOLD = "#f1c681"


def shape(draw, points, colour, offset=(0, 0)):
    dx, dy = offset
    draw.polygon([(x + dx, y + dy) for x, y in points], fill=colour)


def strokes(draw, paths, colour, offset=(0, 0), width=1):
    dx, dy = offset
    for points in paths:
        draw.line([(x + dx, y + dy) for x, y in points], fill=colour, width=width)


def hull(draw, collapse, twist):
    offset = (0, collapse)
    # Open seat and the narrow bronze lip open onto a dark, damaged belly.
    shape(draw, [(14, 35), (24, 27), (45, 26), (53, 30), (63, 26), (77, 32),
                 (95, 31), (109, 23 + twist), (123, 28 + twist), (133, 39 + twist),
                 (125, 48 + twist), (112, 55), (98, 63), (60, 65), (39, 60), (26, 53)], INK, offset)
    shape(draw, [(20, 35), (29, 30), (48, 29), (52, 34), (64, 31), (78, 37),
                 (94, 37), (113, 29 + twist), (127, 38 + twist), (117, 51),
                 (106, 55), (97, 59), (55, 61), (33, 53)], DARK, offset)
    shape(draw, [(26, 38), (36, 36), (57, 41), (71, 43), (84, 42), (103, 37),
                 (113, 33 + twist), (120, 39 + twist), (108, 47), (91, 50),
                 (71, 54), (47, 51), (30, 44)], RUST, offset)
    shape(draw, [(25, 37), (35, 34), (51, 37), (61, 40), (81, 43), (102, 36),
                 (116, 33 + twist), (119, 37 + twist), (106, 42), (93, 46),
                 (73, 49), (46, 45), (31, 41)], BRONZE, offset)
    shape(draw, [(39, 48), (56, 50), (67, 55), (80, 51), (94, 49), (93, 56),
                 (103, 52), (98, 57), (86, 61), (55, 60)], PATINA, offset)
    shape(draw, [(27, 33), (43, 30), (51, 33), (48, 37), (31, 37), (26, 36)], "#514436", offset)
    shape(draw, [(53, 36), (64, 32), (73, 35), (75, 39), (60, 40)], "#514436", offset)
    shape(draw, [(32, 44), (46, 47), (49, 51), (48, 53), (36, 49)], "#856246", offset)
    shape(draw, [(56, 49), (71, 52), (78, 50), (75, 54), (65, 55), (55, 52)], "#5d654e", offset)
    shape(draw, [(51, 56), (61, 55), (69, 57), (69, 60), (57, 60)], "#334a43", offset)
    shape(draw, [(76, 55), (93, 49), (94, 51), (90, 53), (88, 56), (78, 58)], "#527764", offset)
    shape(draw, [(90, 61), (101, 55), (106, 54), (104, 57), (99, 60)], "#584938", offset)
    shape(draw, [(50, 48), (57, 49), (58, 52), (53, 56), (51, 56), (51, 53)], INK, offset)
    shape(draw, [(82, 44), (86, 44), (85, 48), (91, 51), (90, 54), (83, 50)], INK, offset)
    strokes(draw, [[(31, 36), (43, 36), (48, 39)], [(73, 45), (80, 45)], [(97, 39), (106, 36)]], LIGHT, offset)
    strokes(draw, [[(35, 46), (42, 48), (47, 48)], [(56, 55), (60, 53), (66, 54)],
                   [(76, 55), (81, 54), (87, 52)], [(52, 56), (56, 54)]], "#a18052", offset)
    strokes(draw, [[(18, 36), (23, 32), (27, 31)], [(24, 47), (30, 53), (36, 55)],
                   [(70, 62), (79, 62), (85, 61)]], "#755442", offset)
    for x, y in [(34, 39), (45, 42), (69, 45), (94, 43), (107, 38)]:
        shape(draw, [(x, y), (x+2, y), (x+2, y+2), (x, y+2)], DARK, offset)
        draw.point((x, y+collapse), fill=GOLD)
    # The broken leaves of the deflated hover skirt meet the floor as the hull settles.
    shape(draw, [(22, 84), (31, 78), (49, 78), (63, 81), (84, 78),
                 (101, 83), (111, 85), (108, 89), (37, 89), (25, 87)], INK)
    shape(draw, [(30, 84), (40, 81), (46, 82), (57, 83), (50, 86),
                 (36, 87), (30, 86)], PATINA)
    shape(draw, [(76, 84), (84, 81), (93, 82), (100, 86), (94, 87), (83, 87)], RUST)
    strokes(draw, [[(32, 84), (39, 82), (45, 83), (51, 83)],
                   [(78, 85), (84, 83), (91, 83), (95, 85)]], "#8a8557")


def leaf(draw, offset):
    shape(draw, [(75, 42), (82, 35), (91, 30), (105, 30), (117, 34), (126, 43),
                 (125, 50), (110, 47), (101, 43), (93, 42), (84, 44), (76, 46)], INK, offset)
    shape(draw, [(79, 42), (84, 37), (95, 33), (107, 33), (118, 38), (123, 45),
                 (111, 43), (101, 40), (92, 40), (82, 44)], "#607746", offset)
    shape(draw, [(85, 37), (96, 34), (106, 34), (111, 37), (102, 37), (91, 39)], "#9a9857", offset)
    shape(draw, [(82, 43), (91, 40), (103, 40), (112, 43), (111, 45), (103, 43), (92, 42)], "#415845", offset)
    strokes(draw, [[(81, 42), (96, 38), (105, 38), (122, 47)],
                   [(107, 39), (109, 43), (116, 44)]], "#3f533a", offset)
    strokes(draw, [[(104, 36), (105, 39), (113, 42)], [(97, 35), (97, 38), (92, 41)],
                   [(87, 37), (90, 37)]], "#b4ab6a", offset)


def lantern(draw, frame, offset):
    shape(draw, [(48, 63), (56, 60), (71, 62), (78, 69), (75, 77),
                 (70, 86), (57, 89), (49, 85), (45, 77), (46, 69)], INK, offset)
    shape(draw, [(49, 68), (57, 64), (69, 66), (75, 71), (69, 83),
                 (59, 86), (52, 82), (48, 76)], RUST, offset)
    glow = ["#f0be64", "#d0a262", "#9d703f", "#4a4237", "#353b35", "#333934"][frame]
    shape(draw, [(53, 70), (59, 68), (69, 72), (66, 80), (61, 84), (55, 81)], glow, offset)
    strokes(draw, [[(53, 68), (57, 72), (58, 83)], [(64, 69), (63, 75), (61, 78)],
                   [(72, 71), (69, 80), (63, 85)]], DARK, offset, 2)
    strokes(draw, [[(53, 67), (58, 65), (69, 67)], [(50, 75), (54, 81)]], LIGHT, offset)
    strokes(draw, [[(74, 71), (71, 78), (67, 82)], [(56, 85), (62, 87), (67, 85)]], BRONZE, offset)


def cannon_shard(draw, offset, spent):
    shape(draw, [(41, 65), (49, 61), (59, 66), (60, 73), (52, 79), (45, 76), (38, 71)], INK, offset)
    shape(draw, [(42, 65), (49, 63), (58, 68), (56, 73), (46, 74), (40, 69)], RUST, offset)
    strokes(draw, [[(45, 65), (48, 66), (50, 72)], [(50, 64), (53, 67), (55, 71)]], BRONZE if spent else LIGHT, offset)


def make_cel(frame, pose):
    collapse, twist, shard, lamp, visor = pose
    cel = Image.new("RGBA", CELL)
    draw = ImageDraw.Draw(cel)
    hull(draw, collapse, twist)
    leaf(draw, visor)
    cannon_shard(draw, shard, frame > 2)
    lantern(draw, frame, lamp)
    for x, y in [(82, 23), (18, 31), (113, 40)][:max(0, 3-frame)]:
        shape(draw, [(x-frame*2, y+frame*5), (x+2, y+frame*5-1),
                     (x+3, y+frame*5+2), (x, y+frame*5+3)], GOLD)
    return cel


def main():
    atlas = Image.new("RGBA", (CELL[0] * len(POSES), CELL[1]))
    for frame, pose in enumerate(POSES):
        atlas.paste(make_cel(frame, pose), (CELL[0] * frame, 0))
    preserve_grid_at_minimum(atlas).save(Path(__file__).resolve().parents[1] / "assets/m1-skimmer-wreck.png", optimize=True)


if __name__ == "__main__":
    main()
