"""Bake the eight captive, release, salute and satchel performances at walk density."""
import json
from pathlib import Path

from PIL import Image, ImageDraw

from draw_m1_keeper_gifts import SOCKETS, gesture

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets"
TILE = 256
# Hinge height relative to the hand/item socket. Each original satchel has its own cut.
HINGES = (-2, 0, 4, 1, 0, -4, 3, 0)
# Wrist travel in the source painting and lid opening in source pixels.
BEATS = ((10, 4, 0), (5, 2, 5), (0, 0, 13), (1, -2, 12),
         (6, 0, 0), (9, 3, 2), (3, 1, 10), (4, -1, 5))


def original(sheet, frame):
    left, top, right, bottom = frame["bounds"]
    cel = Image.new("RGBA", (right-left, bottom-top))
    fx, fy = frame["rect"][:2]
    for y, x, length in frame["runs"]:
        stripe = sheet.crop((fx+x, fy+y, fx+x+length, fy+y+1))
        cel.paste(stripe, (x-left, y-top))
    return cel


def open_satchel(cel, socket, row, lift):
    if lift == 0:
        return cel
    x, y = socket
    y += HINGES[row]
    out = cel.copy()
    ink = ImageDraw.Draw(out)
    # The opening follows the rear seam; the wrist and front brass clasp stay visible.
    ink.polygon([(x-13,y+2),(x+10,y+3),(x+8,y+11),(x-13,y+10)],
                fill=(60,32,32,255))
    ink.line([(x-12,y+10),(x+7,y+11),(x+10,y+6)], fill=(195,131,65,255),width=1)
    lid = [(x-14,y+2),(x-11,y+1-lift),(x+10,y+2-lift),
           (x+12,y+3),(x+8,y+5),(x-12,y+4)]
    ink.polygon(lid, fill=(121,72,49,255), outline=(52,32,33,255))
    ink.line([lid[1],lid[2]],fill=(212,153,85,255),width=1)
    ink.line([(x-10,y+2-lift//2),(x+7,y+3-lift//2)], fill=(161,99,59,255))
    ink.point((x,y+2-lift),fill=(232,189,92,255))
    return out


def main():
    spec = json.loads((ASSETS/"CAMPAIGN-EXPANSION-PROVENANCE.json").read_text())["atlases"]["rescue-npcs"]
    gaits = json.loads((ASSETS/"KEEPER-GAITS.json").read_text())
    sheet = Image.open(ROOT/spec["path"]).convert("RGBA")
    records = []
    for row, variant in enumerate(gaits["variants"]):
        scale = variant["scale"]
        ratio = spec["scales"][row]/scale
        atlas = Image.new("RGBA", (4*TILE, 4*TILE))
        poses = []
        for index in range(6+len(BEATS)):
            f = spec["frames"][row][min(index,5)]
            b, origin = f["bounds"], f["origin"]
            cel = original(sheet, f)
            if index >= 6:
                hand = (SOCKETS[row][0]-b[0], SOCKETS[row][1]-b[1])
                dx, dy, lift = BEATS[index-6]
                cel = gesture(open_satchel(cel,hand,row,lift), hand, (dx,dy))
            size = tuple(round(v*ratio) for v in cel.size)
            painted = cel.resize(size,Image.Resampling.LANCZOS)
            # Quantize jointly across the source and gestures by reusing the walking inks.
            if index == 0:
                palette_sample = Image.open(ROOT/variant["walk"]["path"]).convert("RGB")
                palette = palette_sample.quantize(colors=192, dither=Image.Dither.NONE)
            color = painted.convert("RGB").quantize(palette=palette,dither=Image.Dither.NONE).convert("RGBA")
            color.putalpha(painted.getchannel("A").point(lambda a: 255 if a>=112 else 0))
            xx, yy = index%4*TILE+2,index//4*TILE+2
            assert max(size)+4 <= TILE
            atlas.paste(color,(xx,yy))
            # Keep a two-texel transparent gutter and the original planted baseline.
            l,t,r,d = color.getbbox()
            if index == 5:
                satchel_extent = (l,t,r,d)
            elif index >= 6:
                # A fixed crop keeps both planted boots on identical screen texels.
                l,t,r,d = satchel_extent
            poses.append({"rect":[xx+l-2,yy+t-2,r-l+4,d-t+4],
                          "offset":[(b[0]-origin[0])*spec["scales"][row]+(l-2)*scale,
                                    (b[3]-origin[1])*spec["scales"][row]-(d-t+2)*scale]})
        name=f"assets/keeper-gaits/{row:02}-interaction.png"
        atlas.save(ROOT/name,optimize=True)
        records.append({"path":name,"scale":scale,"poses":poses})
    (ASSETS/"KEEPER-INTERACTIONS.json").write_text(json.dumps(records,indent=2)+"\n")


if __name__=="__main__":
    main()
