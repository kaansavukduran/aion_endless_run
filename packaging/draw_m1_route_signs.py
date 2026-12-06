"""Register the Mission 1 wood-and-brass wayfinding family and paint its inlays."""

from math import cos, radians, sin
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "docs/art-source/route-sign-blank.png"
CELL = (192, 128)
INK = "#302426"
BRASS = ("#73502e", "#e6ad64", "#ffe2a6")
GLASS = ("#326469", "#74c4b4", "#c3f0d4")


def cutout(image, size):
    """Place sharp alpha edges on the final pixel grid, including downsampling."""
    art = image.resize(size, Image.Resampling.LANCZOS)
    art.putalpha(art.getchannel("A").point(lambda a: 255 if a >= 112 else 0))
    bounds = art.getbbox()
    if bounds != (0, 0, *size):
        art = art.crop(bounds).resize(size, Image.Resampling.NEAREST)
    return art


def stroke(draw, path, width, metals):
    shade, mid, light = metals
    for offset, color, weight in [(2, INK, width + 3), (1, shade, width + 1),
                                  (0, mid, width), (-1, light, max(1, width // 3))]:
        draw.line([(x, y + offset) for x, y in path], fill=color, width=weight, joint="curve")


def arrow(draw, x, y, angle, metals):
    theta = radians(angle)
    outline = [(-17,-4),(2,-4),(2,-12),(6,-12),(19,0),(6,12),(2,12),(2,5),(-17,5)]
    def rotate(points):
        return [(x + round(px*cos(theta)-py*sin(theta)), y + round(px*sin(theta)+py*cos(theta))) for px,py in points]
    profile = rotate(outline)
    draw.polygon([(a,b+2) for a,b in profile], fill=INK, outline=INK, width=2)
    draw.polygon(profile, fill=metals[1], outline=metals[0])
    draw.line(rotate([(-15,-3),(3,-3),(3,-10),(6,-10),(16,-1)]), fill=metals[2], width=2)
    draw.line(rotate([(5,8),(14,1)]), fill=metals[0], width=2)


def emblem(draw, kind, metals):
    paths = {
        "water":[[(46,63),(52,59),(57,59),(66,64),(72,64),(80,58),(85,58),(94,62)],
                 [(46,74),(52,70),(57,70),(66,75),(72,75),(80,69),(85,69),(94,73)]],
        "terrace":[[(45,78),(56,78),(56,69),(68,69),(68,61),(81,61),(81,53),(96,53)]],
        "roots":[[(70,49),(69,61),(73,65),(88,72),(95,80)],[(69,61),(56,68),(45,78)],
                 [(57,68),(57,78)],[(85,71),(94,69)]],
        "secret":[[(50,54),(78,54),(87,61),(87,77),(50,77),(50,54)],[(77,55),(77,63),(85,63)],
                  [(57,69),(76,69)]],
    }
    for path in paths[kind]:
        stroke(draw, path, 5, metals)


def panel(master, size):
    """Keep end straps square and stretch only the unlettered oak between them."""
    face = master.crop((0,0,640,155))
    w,h = size
    cap = min(round(h*.48), w//5)
    art = Image.new("RGBA", size)
    for box, x, width in [((0,0,95,155),0,cap),((95,0,545,155),cap,w-2*cap),
                          ((545,0,640,155),w-cap,cap)]:
        art.paste(cutout(face.crop(box),(width,h)), (x,0))
    return art


def plate(master, kind, read):
    tile=Image.new("RGBA",CELL)
    tile.paste(cutout(master,(176,76)),(8,36))
    draw=ImageDraw.Draw(tile)
    metal=GLASS if read else BRASS
    emblem(draw,kind,metal)
    arrow(draw,137,66,0,metal)
    assert tile.getbbox()==(8,36,184,112)
    return tile


def atlas():
    master=Image.open(SOURCE).convert("RGBA")
    out=Image.new("RGBA",(768,768))
    for row,kind in enumerate(("water","terrace","roots","secret")):
        for state in range(2):
            out.paste(plate(master,kind,bool(state)),(state*192,row*128))
    for col,angle in enumerate((0,-90,90,-34)):
        tile=Image.new("RGBA",CELL)
        tile.paste(cutout(master,(138,79)),(27,33))
        arrow(ImageDraw.Draw(tile),96,65,angle,GLASS if angle else BRASS)
        out.paste(tile,(col*192,512))
    for origin,size in [((400,12),(328,62)),((0,652),(576,68))]:
        out.paste(panel(master,size),origin)
    # Upright sawn from the same timber. End grain and outer shadow share
    # the light direction of the panel on top of it.
    post=cutout(master.crop((113,155,137,179)),(15,124))
    d=ImageDraw.Draw(post)
    d.line((0,0,0,123),fill=INK,width=2)
    d.line((3,1,3,120),fill="#a26743",width=1)
    d.line((13,2,13,122),fill="#48312e",width=2)
    out.paste(post,(416,130))
    d=ImageDraw.Draw(out)
    for i,angle in enumerate((0,-90,90)):
        arrow(d,480+i*96,163,angle,("#625c61","#fff9de","#ffffff"))
    return out


if __name__=="__main__":
    sheet = atlas().quantize(colors=192, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE)
    sheet.convert("RGBA").save(ROOT / "assets/m1-route-signs.png", optimize=True)
