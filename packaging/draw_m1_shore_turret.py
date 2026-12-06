"""Register the Shore cannon paintings to the gameplay foot and bore.

The two plates were drawn for this project using its adventure gnome as the
lighting, outline and colour reference. Their registered RGBA parts live
beside this compositor and are not loaded by the game.
"""
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
PARTS = Path(__file__).with_name(".shore-turret")
CELL = (336, 228)
FOOT = (168, 198)
BORE = (246, 78)
HEAD = (90, 19)
PLINTH = (76, 111)
DESTINATION = ROOT / "assets/m1-shore-turret.png"


def painted(name):
    return Image.open(PARTS / (name + ".png")).convert("RGBA")


def resize(part, size):
    return part.resize(size, Image.Resampling.LANCZOS)


def blank():
    return Image.new("RGBA", CELL)


def split_head(damaged):
    head = painted("head")
    if damaged:
        # The fractured body still carries an intact barrel until the fatal hit.
        rear = resize(painted("fractured"), (157, 104))
        head.paste((0, 0, 0, 0), (0, 0, 110, 104))
        head.alpha_composite(rear.crop((0, 0, 110, 104)))
    return head.crop((0, 0, 119, 104)), head.crop((119, 0, 168, 104))


def arm_lens(rear, phase):
    if not phase:
        return
    # Keep the painted bezel and reflectivity. Only light the ruby glass.
    strength = [0, .36, .70, .94][phase]
    pix = rear.load()
    for y in range(52, 78):
        for x in range(30, 60):
            r, g, b, a = pix[x, y]
            if a and r > g * 1.55 and b > g and r > 55:
                level = min(1., r / 190.)
                lit = (255, 110 + 130 * level, 49 + 145 * level)
                pix[x, y] = tuple(round(v + (t-v)*strength) for v, t in zip((r,g,b),lit)) + (a,)


def live(frame, damaged):
    cel = blank()
    cel.alpha_composite(painted("plinth"), PLINTH)
    rear, barrel = split_head(damaged)
    phase = [0, 1, 2, 3, 3, 1][frame]
    arm_lens(rear, phase)
    if phase:
        # A crescent of heat builds inside the bore, visible from either side.
        bore = ImageDraw.Draw(barrel)
        bore.ellipse((33, 46, 43, 71), fill=["", "#813434", "#da6132", "#ffbb59"][phase])
        bore.ellipse((36, 48, 42, 66), fill=["", "#401f2c", "#ae4328", "#fff0a9"][phase])
    kick = [0, 0, 0, 0, -4, -2][frame]
    cel.alpha_composite(rear, (HEAD[0] + kick, HEAD[1]))
    shift = [0, 0, 1, 2, -8, -3][frame]
    cel.alpha_composite(barrel, (HEAD[0] + 119 + shift, HEAD[1]))
    if frame in (4, 5):
        flash = resize(painted("flash"), (79, 32) if frame == 4 else (39, 16))
        cel.alpha_composite(flash, (BORE[0]-2, BORE[1]-flash.height//2))
    return cel


def impact(second):
    cel = blank()
    sparks = resize(painted("flash"), (37, 17) if second else (54, 24))
    sparks = sparks.rotate(19 if second else 8, Image.Resampling.BICUBIC, expand=True)
    cel.alpha_composite(sparks, (FOOT[0]-21, FOOT[1]-sparks.height//2))
    return cel


def collapse(frame):
    cel = blank()
    cel.alpha_composite(painted("plinth"), PLINTH)
    if frame == 0:
        cel.alpha_composite(painted("fractured"), (91, 20))
    else:
        cel.alpha_composite(painted("wreck"), (71, 69))
    if frame < 6:
        # Blow off parts along two short arcs; both land beside the footing.
        crown = painted("fractured").crop((21, 0, 77, 24))
        collar = painted("head").crop((139, 40, 168, 79))
        for piece, xs, ys, turns in [
            (crown, [126,115,96,79,62,56], [19,8,12,31,73,159], [0,16,40,75,118,153]),
            (collar, [210,217,228,236,243,246], [72,49,38,49,78,151], [0,-18,-52,-83,-115,-146]),
        ]:
            piece = piece.rotate(turns[frame], Image.Resampling.BICUBIC, expand=True)
            cel.alpha_composite(piece, (xs[frame], ys[frame]))
        plume = painted("blast")
        if frame >= 3:
            # Embers die out at the torn seam while the cloud rises independently.
            plume = plume.crop((0, 0, plume.width, 76))
        sides = [(46,45), (104,98), (117,110), (96,64), (63,41), (37,23)]
        plume = resize(plume, sides[frame])
        if frame >= 3:
            strength = [0,0,0,.7,.5,.28][frame]
            smoke = Image.new("RGBA", plume.size, (69,56,65,255))
            smoke = Image.blend(plume,smoke,.55)
            smoke.putalpha(plume.getchannel("A").point(lambda a:round(a*strength)))
            plume = smoke
        center = [(171,75), (173,76), (174,71), (173,52), (169,35), (161,22)][frame]
        cel.alpha_composite(plume, (center[0]-plume.width//2, center[1]-plume.height//2))
    if frame == 6:
        crown = painted("fractured").crop((21,0,77,24)).rotate(157, Image.Resampling.BICUBIC, expand=True)
        collar = painted("head").crop((139,40,168,79)).rotate(-151, Image.Resampling.BICUBIC, expand=True)
        for part, x in [(crown, 51),(collar, 238)]:
            cel.alpha_composite(part, (x,FOOT[1]-part.height))
    return cel


def main():
    sheet = Image.new("RGBA", (CELL[0]*7, CELL[1]*3))
    for row in range(3):
        for frame in range(7):
            if row == 2:
                cel = collapse(frame)
            elif frame == 6:
                cel = impact(bool(row))
            else:
                cel = live(frame, bool(row))
            sheet.alpha_composite(cel, (frame*CELL[0],row*CELL[1]))
    sheet.save(DESTINATION, optimize=True)


if __name__ == "__main__":
    main()
