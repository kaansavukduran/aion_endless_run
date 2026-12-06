"""Register original field drawings at final atlas density without an intermediate game-size raster."""

import hashlib
import json
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets"
REGISTRATION = ASSETS / "CAMPAIGN-COLOR-PASS.json"
REGIONAL = ("water-enemies", "garden-enemies", "root-enemies", "environment")


def visible_drawing(sheet, frame):
    left, top, right, bottom = frame["bounds"]
    x, y = frame["rect"][:2]
    drawing = sheet.crop((x + left, y + top, x + right, y + bottom))
    mask = Image.new("L", drawing.size)
    pen = ImageDraw.Draw(mask)
    for row, start, length in frame["runs"]:
        pen.line((start - left, row - top, start + length - 1 - left, row - top), fill=255)
    drawing.putalpha(mask)
    return drawing


def register(drawing, size):
    # Preserve source-authored joints, casting shadows and material planes. Downsampling
    # is done only once, directly from the largest original cel. No padding is scaled.
    drawing = drawing.resize(size, Image.Resampling.LANCZOS)
    alpha = drawing.getchannel("A").point(lambda v: 255 if v >= 138 else 0)
    shaded = ImageEnhance.Contrast(drawing.convert("RGB")).enhance(1.055).convert("RGBA")
    shaded.putalpha(alpha)
    rim = ImageChops.subtract(alpha, alpha.filter(ImageFilter.MinFilter(3)))
    outline = Image.new("RGBA", size, "#342729")
    outline.putalpha(rim.point(lambda v: round(.47 * v)))
    shaded.alpha_composite(outline)
    shaded.putalpha(alpha)
    return shaded


# Directed lens and crystal registration for the four visibly exposed moving
# mechanisms. Find the colored glass in each source key; an obscured part has no mark.
GLASS = {("water-enemies",0):("gauge",.40,.69), ("water-enemies",1):("iris",.15,.57),
         ("garden-enemies",0):("lamp",.19,.53), ("root-enemies",1):("crystal",.49,.57)}


def mechanism_detail(cel, family, kind, phase, beat):
    spec=GLASS.get((family,kind))
    if spec is None or phase>1:return
    name,rx,ry=spec
    width,height=cel.size
    x0,y0=round(width*rx),round(height*ry)
    spread=max(6, round(min(width,height)*.15))
    candidates=set()
    for y in range(max(0,y0-spread),min(height,y0+spread+1)):
        for x in range(max(0,x0-spread),min(width,x0+spread+1)):
            r,g,b,a=cel.getpixel((x,y))
            colored=(r>190 and g>125 and r-b>90) if name=="lamp" else (g-r>8 and min(g,b)>76 and abs(b-g)<85)
            if a==255 and colored:candidates.add((x,y))
    islands=[]
    while candidates:
        start=min(candidates)
        candidates.remove(start)
        group=[start];stack=[start]
        while stack:
            x,y=stack.pop()
            for adjacent in ((x-1,y),(x+1,y),(x,y-1),(x,y+1)):
                if adjacent in candidates:
                    candidates.remove(adjacent);group.append(adjacent);stack.append(adjacent)
        if len(group)<20:continue
        xx=[p[0] for p in group];yy=[p[1] for p in group]
        cx,cy=(min(xx)+max(xx))//2,(min(yy)+max(yy))//2
        radius=round(min(max(xx)-min(xx),max(yy)-min(yy))*.35)
        if radius>=2 and cel.getpixel((cx,cy))[3]==255:
            islands.append((abs(cx-x0)+abs(cy-y0),cx,cy,min(9,radius)))
    if not islands:return
    _,cx,cy,r=min(islands)
    pen=ImageDraw.Draw(cel)
    if name=="crystal":
        pen.polygon([(cx,cy-r),(cx+r//2,cy),(cx-1,cy+r),(cx-r//2,cy)],fill="#87d5a9")
        pen.line([(cx,cy-r),(cx-r//2,cy),(cx-1,cy+r)],fill="#325e64",width=1)
        pen.line([(cx,cy-r+1),(cx+1,cy-1)],fill="#dbf3c7")
    elif name=="iris":
        size=max(1,r//2 if phase==0 else r//3)
        pen.ellipse((cx-size,cy-size,cx+size,cy+size),fill="#29474a")
        pen.line((cx-r//2,cy-r//2,cx-r//2+2,cy-r//2),fill="#e2f2c0")
    elif name=="gauge":
        travel=(0,1,1,0,-1,-1)[beat%6]
        pen.line((cx,cy+1,cx+r//2+travel,cy-r+1),fill="#2c6567",width=max(1,r//3))
        pen.ellipse((cx-1,cy,cx+1,cy+2),fill="#e5ca80")
        pen.point((cx-r//2,cy-r//2),fill="#d5f0bd")
    else:
        pen.arc((cx-r,cy-r,cx+r,cy+r),10,135,fill="#b37744",width=max(1,r//3))
        pen.line((cx-r//2,cy-r//2,cx,cy-r+1),fill="#fff4b4",width=max(1,r//4))


def field_families(bank, sources):
    for name in REGIONAL:
        spec = sources[name]
        with Image.open(ROOT / spec["path"]) as source:
            for index, family in enumerate(bank[name]["families"]):
                target = ROOT / family["path"]
                with Image.open(target) as old:
                    atlas = Image.new("RGBA", old.size)
                for local_row, cells in enumerate(family["cells"]):
                    row = index * bank[name]["rows_per_atlas"] + local_row
                    scale = spec["scales"][row] * 2
                    for beat, (frame, (x, y, w, h)) in enumerate(zip(spec["frames"][row], cells, strict=True)):
                        drawing = visible_drawing(source, frame)
                        left, top, right, bottom = frame["bounds"]
                        ox, oy = frame["origin"]
                        x0, y0 = round((left - ox)*scale), round((top - oy)*scale)
                        x1, y1 = round((right - ox)*scale), round((bottom - oy)*scale)
                        offset = (x0 - family["offset"][0]*2, y0 - family["offset"][1]*2)
                        cel = register(drawing, (x1 - x0, y1 - y0))
                        mechanism_detail(cel,name,index,local_row,beat)
                        assert 0 <= offset[0] <= w-cel.width and 0 <= offset[1] <= h-cel.height
                        atlas.alpha_composite(cel, (x + offset[0], y + offset[1]))
                atlas.save(target, optimize=True)
                family["sha256"] = hashlib.sha256(target.read_bytes()).hexdigest()


def registered_pickups(entries):
    assets = json.loads((ASSETS / "FORGE-ITEMS-PROVENANCE.json").read_text())
    supply_sheet = Image.open(ROOT / "docs/art-source/m1-field-supply-keys.png").convert("RGBA")
    cuts = (0, round(supply_sheet.width*.306), round(supply_sheet.width*.68), supply_sheet.width)
    supplies = {}
    for i, name in enumerate(("heal","repair","shield")):
        crop = supply_sheet.crop((cuts[i],0,cuts[i+1],supply_sheet.height))
        crop.putalpha(crop.getchannel("A").point(lambda a: 255 if a>=190 else 0))
        supplies[name] = crop.crop(crop.getbbox())
    with Image.open(ASSETS / "forge-items.png") as source:
        atlas = Image.new("RGBA", (768, 512))
        for kind, entry in entries.items():
            drawing = supplies[kind] if kind in supplies else visible_drawing(source, assets["frames"][kind])
            field_size = tuple(round(n*2) for n in entry["display"])
            scale = min((field_size[0]-4)/drawing.width, (field_size[1]-4)/drawing.height)
            cel = register(drawing, (round(drawing.width*scale), round(drawing.height*scale)))
            x, y, w, h = entry["cell"]
            atlas.alpha_composite(cel, (x+(w-cel.width)//2, y+(h-cel.height)//2))
        atlas.save(ASSETS / "cohesion/pickups.png", optimize=True)


def apply(data, atlas_specs):
    field_families(data["atlases"], atlas_specs)
    registered_pickups(data["pickups"])
    data["style"] = ("Final-resolution regional and pickup cels registered from full original drawings. "
                     "Key-pose machine families keep their independent phase art.")


def main():
    data = json.loads(REGISTRATION.read_text())
    source = json.loads((ASSETS / "CAMPAIGN-EXPANSION-PROVENANCE.json").read_text())
    apply(data, source["atlases"])
    REGISTRATION.write_text(json.dumps(data, separators=(",", ":"))+"\n")


if __name__ == "__main__":
    main()
