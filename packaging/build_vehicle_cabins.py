#!/usr/bin/env python3
"""Register Mission 1's enclosed vehicle drawings on fixed chassis supports.

Supply a 2 by 2 RGBA master in shell, glider, drill, skimmer order. Pixel
positions below are in a 480 by 330 registration canvas at twice game density.
The first atlas cel is the finished, independently painted, complete chassis.
"""
import argparse
import json
import math
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
CELL = (480, 330)
KINDS = ("shell", "wind", "drill", "skimmer")
REGISTRATION = json.loads((ROOT / "assets" / "M1-VEHICLE-CABINS.json").read_text())
SOCKETS = {kind: tuple(spec["pivot"]) for kind,spec in REGISTRATION["types"].items()}
CABINS = {
    "shell": [(231,93),(257,93),(301,104),(337,126),(350,151),(344,171),(321,183),(270,187),(244,177),(229,153)],
    "wind": [(248,93),(276,96),(317,110),(346,137),(335,159),(307,180),(264,180),(244,166),(236,146)],
    "drill": [(228,48),(252,47),(289,55),(314,73),(331,100),(322,118),(278,124),(245,120),(225,99),(215,78)],
    "skimmer": [(199,107),(236,101),(272,105),(309,121),(322,138),(298,155),(262,167),(208,169),(179,160),(178,142)],
}
OUTLINE = "#34232b"
BRONZE = "#9d542f"
GOLD = "#d99345"
CREAM = "#f8dc96"


def component(img, polygon):
    mask = Image.new("L", img.size)
    ImageDraw.Draw(mask).polygon(polygon, fill=255)
    part = Image.new("RGBA", img.size)
    part.paste(img, (0, 0), mask)
    return part, mask


def collar(im, kind):
    # Finish the structural socket under the rotating tool, including its
    # dark bearing and two retaining bolts even when the barrel points away.
    px, py = SOCKETS[kind]
    d = ImageDraw.Draw(im)
    def ellipse(rx, ry, color, y=0):
        d.ellipse((px-rx, py-ry+y, px+rx, py+ry+y), fill=color)
    ellipse(19, 18, OUTLINE)
    ellipse(17, 16, "#77472d")
    ellipse(16, 14, GOLD, -1)
    ellipse(14, 12, "#734631", 1)
    ellipse(10, 9, "#302f39")
    d.arc((px-16,py-15,px+16,py+13), 185,266,fill=CREAM,width=2)
    for x in [px-13,px+13]:
        d.rectangle((x-1,py-1,x+1,py+2),fill="#422939")
        d.point((x-1,py-1),fill=CREAM)


def normalize(source, index):
    im = source.convert("RGBA")
    w, h = im.size
    x, y = index % 2, index // 2
    tile = im.crop((x*w//2, y*h//2, (x+1)*w//2, (y+1)*h//2))
    # Remove the nearly transparent matte and specks around each generated
    # contour. Flood the opaque silhouette to keep the vehicle only.
    alpha = tile.getchannel("A").point(lambda a: 255 if a >= 170 else 0)
    center = (alpha.width // 2, alpha.height // 2)
    if not alpha.getpixel(center):
        raise ValueError("vehicle center should be inside its contiguous drawing")
    ImageDraw.floodfill(alpha, center, 128)
    tile.putalpha(alpha.point(lambda a: 255 if a == 128 else 0))
    tile = tile.crop(tile.getbbox())
    tile = tile.resize((round(tile.width * 292 / tile.height), 292), Image.Resampling.LANCZOS)
    pigment = tile.convert("RGB").quantize(160, dither=Image.Dither.NONE).convert("RGBA")
    pigment.putalpha(tile.getchannel("A").point(lambda a: 255 if a >= 150 else 0))
    im = Image.new("RGBA", CELL)
    im.paste(pigment, (240 - pigment.width//2, 20))
    return im


def turned_part(im, polygon, pivot, degrees):
    part, mask = component(im, polygon)
    out = im.copy()
    out.paste((0,0,0,0), (0,0), mask)
    moved = part.rotate(degrees, Image.Resampling.NEAREST, center=pivot)
    out.alpha_composite(moved,(0,min(0,312-moved.getbbox()[3])))
    return out


def wheel(im, center, radius, degrees):
    cx, cy = center
    rect = (cx-radius,cy-radius,cx+radius+1,cy+radius+1)
    wheel = im.crop(rect)
    mask = Image.new("L", wheel.size)
    ImageDraw.Draw(mask).ellipse((0,0,wheel.width-1,wheel.height-1), fill=255)
    out = im.copy()
    out.paste(wheel.rotate(degrees, Image.Resampling.NEAREST), rect[:2], mask)
    return out


def drive(im, kind, frame):
    if frame == 0:
        return im
    angle = math.tau * frame / 6
    if kind == "shell":
        return wheel(im, (141,219), 39, -frame*60)
    if kind == "wind":
        return wheel(im, (162,178), 36, -frame*10)
    if kind == "skimmer":
        # Two independent tail fins stroke at their attachment, not the cabin.
        tail=[(26,287),(55,253),(100,227),(137,221),(156,226),(145,248),(98,273),(56,283)]
        top = turned_part(im, tail, (147,230), 4*math.sin(angle))
        lower = [(131,313),(145,275),(175,246),(203,243),(212,250),(199,266),(186,279),(157,302)]
        return turned_part(top, lower, (201,247), 3*math.sin(angle+.8)-3*math.sin(.8))
    # The two near feet alternate around the knee; the rear feet stay planted.
    out = im.copy()
    parts = [
      ([(75,302),(85,280),(99,264),(97,250),(109,233),(131,225),(149,236),(141,261),(126,269),(118,282),(146,304),(149,313),(74,313)], (127,240), 1),
      ([(276,309),(285,279),(277,265),(279,248),(289,235),(310,229),(327,240),(324,254),(314,271),(311,282),(337,306),(340,314),(276,314)],(308,242),-1)]
    for poly, pivot, direction in parts:
        part, mask = component(im,poly)
        out.paste((0,0,0,0),(0,0),mask)
        swing = direction*5*math.sin(angle) + (1-math.cos(angle))*2
        rotated=part.rotate(swing,Image.Resampling.NEAREST,center=pivot)
        # A supporting foot never passes through the ground.
        bottom = rotated.getbbox()[3]
        out.alpha_composite(rotated,(0,min(0,312-bottom)))
    return out


def drill_stride(body, frame):
    """Pose four separately registered legs. Local sole travel cancels chassis travel
    during stance (12 cels per 144 source pixels). The opposite diagonal swings."""
    # Far rear/front, then near rear/front. Each polygon follows the painted
    # contour down from its hip. The stationary bearing covers the upper seam.
    # Shared mask edges partition the original four pads all the way down
    # to their soles. A stray stationary edge would read like a fifth foot.
    legs = [
        ([(155,217),(205,217),(219,245),(238,294),(150,294),(153,265)], 218, 294, 6),
        ([(325,217),(418,217),(418,294),(341,294),(335,267)], 218, 294, 0),
        ([(54,217),(155,217),(153,265),(150,294),(180,295),(180,314),(54,314)], 218, 311, 0),
        ([(257,217),(325,217),(335,267),(341,294),(369,295),(369,314),(257,314)], 218, 311, 6),
    ]
    hull = body.copy()
    layers = []
    for polygon, hip, sole, offset in legs:
        part, mask = component(body, polygon)
        hull.paste((0,0,0,0),(0,0),mask)
        phase = (frame + offset) % 12
        # Six intervals of load and six of clearance. The pads stay level.
        if phase < 6:
            advance, lift = 36 - phase*12, 0
        else:
            t = (phase-6)/6
            advance = -36 + 72*(1-math.cos(math.pi*t))/2
            lift = 34*math.sin(math.pi*t)
        posed = Image.new("RGBA", CELL)
        # Bend the shin towards the bearing as the pad lifts. Inverse mapping
        # is continuous at the knee and the full foot keeps its original size.
        for y in range(hip-12,sole+1):
            ratio = max(0,min(1,(y-hip)/(sole-hip-20)))
            dx = round(advance*ratio + lift*.34*math.sin(math.pi*ratio))
            dy = round(lift*ratio)
            strip = part.crop((0,y,CELL[0],y+1))
            posed.alpha_composite(strip,(dx,y-dy))
        layers.append(posed)
    out = Image.new("RGBA", CELL)
    for layer in layers[:2]:
        out.alpha_composite(layer)
    out.alpha_composite(hull)
    for layer in layers[2:]:
        out.alpha_composite(layer)
    return out


def drill_flutes(body):
    # Move the helix along the axis of the cutter. The conical silhouette,
    # bearing and outer rim stay registered in all six overlays.
    origin = (339, 139)
    density = 2
    cell = (92*density, 77*density)
    sheet = Image.new("RGBA", (cell[0]*6, cell[1]))
    for frame in range(6):
        tile = Image.new("RGBA", cell)
        for x in range(cell[0]):
            u = (x/density-5)/79
            if not 0 < u < 1:
                continue
            radius = (1-u)*32
            center = 42 - 4*u
            for y in range(cell[1]):
                v = (y/density-center)/radius
                if abs(v) >= .90:
                    continue
                # A rifled ridge recedes to the tip and wraps once per beat.
                phase = 6*math.log1p(1.5*u) + math.asin(v)/math.tau - frame/6
                ridge = math.cos(phase*math.tau)
                r,g,b,alpha = body.getpixel((origin[0]+x//density, origin[1]+y//density))
                amount = (1-abs(v)**4)*min(1,u*18,(1-u)*15)
                light = round((16*ridge-26*max(0,ridge)**3)*amount)
                tile.putpixel((x,y),tuple(max(0,min(255,n+light)) for n in (r,g,b))+(alpha,))
        sheet.paste(tile,(frame*cell[0],0))
    return sheet


def hatch(im, kind, amount):
    panel, mask = component(im,CABINS[kind])
    interior = Image.new("RGBA", CELL, "#392a30")
    d=ImageDraw.Draw(interior);left,top,right,bottom=mask.getbbox()
    d.ellipse((left+8,top+5,right+8,bottom+35),fill="#241e2a")
    d.line((left+6,bottom-8,right-7,bottom-13),fill="#9b643e",width=3)
    d.line((left+6,bottom-5,right-7,bottom-10),fill="#5e4842",width=2)
    d.rounded_rectangle((left+18,bottom-20,left+35,bottom+15),radius=4,fill="#604134")
    d.line((left+18,bottom-19,left+32,bottom-21),fill="#b77a46",width=3)
    out=im.copy();out.paste(interior,(0,0),mask)
    # A hinged panel lifts toward the rear on every vehicle.
    pivot=(left+8,bottom-6)
    panel=panel.rotate(amount,Image.Resampling.NEAREST,center=pivot)
    out.alpha_composite(panel)
    return out


def wreck(im, kind, frame):
    if frame == 0: return im
    # Joints, panels and the heavy underside fall on separate arcs, with a
    # persistent foot plane. Their native texture is never scaled or squashed.
    split = {
      "shell":((205,167),(265,189),(351,196)),
      "wind":((187,124),(239,166),(331,170)),
      "drill":((175,151),(226,180),(323,175)),
      "skimmer":((155,169),(237,182),(327,166))
    }[kind]
    (x1,y1),(x2,y2),(x3,y3)=split
    seam=[(0,y1+29),(x1-14,y1+5),(x1,y1-6),(x1+11,y1+3),(x2-9,y2-5),(x2,y2+5),(x2+13,y2-3),(x3,y3+6),(480,y3-9)]
    cuts=[
        [(0,0),(x1-25,0),(x1+8,y1)]+list(reversed(seam[:3]))+[(0,0)],
        [(x1-25,0),(x3+30,0),(x3,y3+6)]+list(reversed(seam[2:-1]))+[(x1+8,y1)],
        [(x3+30,0),(480,0),seam[-1]]+list(reversed(seam[-2:-1])),
        seam+[(480,330),(0,330)]]
    out=Image.new("RGBA",CELL)
    t=frame/5
    for n in [3,2,0,1]:
        chunk,_=component(im,cuts[n])
        bb=chunk.getbbox()
        if not bb:continue
        pivot=((bb[0]+bb[2])//2,(bb[1]+bb[3])//2)
        moved=chunk.crop(bb).rotate([-30,18,34,-3][n]*t,Image.Resampling.NEAREST,expand=True)
        ink=moved.getbbox()
        sx=round(pivot[0]-moved.width/2+[-40,11,29,0][n]*t)
        top=round(pivot[1]-moved.height/2)
        low=top+ink[3]
        dy=round((312-low)*t*t - math.sin(math.pi*t)*[31,46,25,2][n])
        sx=max(3-ink[0],min(sx,CELL[0]-3-ink[2]))
        sy=max(3-ink[1],min(top+dy,312-ink[3]))
        out.alpha_composite(moved,(sx,sy))
    # A single spark family at freshly broken seams dies out before the last cel.
    d=ImageDraw.Draw(out)
    if frame < 4:
        for i in range(8):
            x=round(226+math.cos(i*2.37)*frame*18);y=round(166-math.sin(i*.39+0.25)*frame*19)
            d.line((x,y,x+round(math.cos(i*2.37)*4),y+3),fill="#ffc36b",width=2)
    return out


def damaged_master(master, kind, row, final, neutral):
    # The individually drawn damaged and settled poses have separate silhouettes.
    # These gutters lie between rows in the original four-by-two delivery.
    boundaries=[0,360,732,1095,1448]
    width,height=master.size
    left=width//2 if final else 0
    crop=master.crop((left,round(boundaries[row]*height/1448),left+width//2,round(boundaries[row+1]*height/1448))).convert("RGBA")
    crop.putalpha(crop.getchannel("A").point(lambda pixel:255 if pixel>=170 else 0))
    crop=crop.crop(crop.getbbox())
    world_width=neutral.getbbox()[2]-neutral.getbbox()[0]
    target_width=round(world_width*(1.03 if final else 1.0))
    target_height=min(292,round(target_width*crop.height/crop.width))
    crop=crop.resize((target_width,target_height),Image.Resampling.LANCZOS)
    crop.putalpha(crop.getchannel("A").point(lambda pixel:255 if pixel>=160 else 0))
    frame=Image.new("RGBA",CELL)
    frame.paste(crop,(240-target_width//2,312-target_height))
    return frame


def settling(final, kind, frame):
    # Loose hardware falls independently of the already crumpled lower chassis.
    # Native cracked glass, torn leaves, dented panels and the buried support
    # all belong to the model-specific final artwork.
    if frame==5: return final
    im=final.copy()
    x,y={"shell":(175,280),"wind":(140,276),"drill":(115,279),"skimmer":(314,280)}[kind]
    height=19 if frame==3 else 7
    d=ImageDraw.Draw(im)
    for i in range(4):
        px=x+i*15+((frame+i)%2)*3;py=y-height-(i%3)*6
        d.polygon([(px-3,py),(px-1,py-3),(px+4,py-2),(px+5,py+2),(px,py+4)],fill=OUTLINE)
        d.line((px-1,py,px+3,py-1),fill=GOLD,width=2)
        d.point((px-1,py-1),fill=CREAM)
    return im


def barrel_sheet():
    # Canonical horizontal tubes. The physical muzzle sits on opaque metal at
    # x=106; width is independently calibrated per machine in game units.
    atlas=Image.new("RGBA",(512,128))
    pal=[("#397273","#8bd5cb"),("#827341","#d3d77e"),("#80587c","#d6a2c8"),("#95613c","#e5ac68")]
    for i,(accent,glint) in enumerate(pal):
        im=Image.new("RGBA",(128,128));d=ImageDraw.Draw(im);y=64
        def poly(points,fill):d.polygon([(x,y+v) for x,v in points],fill=fill)
        poly([(8,-9),(15,-16),(31,-16),(39,-11),(75,-10),(88,-13),(103,-12),(108,-6),(108,7),(102,12),(89,13),(75,10),(38,10),(29,16),(16,15),(8,8)],OUTLINE)
        poly([(11,-8),(17,-13),(29,-13),(40,-8),(77,-8),(89,-11),(101,-10),(105,-5),(105,7),(99,10),(88,10),(76,7),(39,8),(27,13),(16,11),(11,7)],"#85532d")
        poly([(17,-11),(29,-10),(38,-6),(79,-6),(92,-9),(99,-8),(101,-4),(87,-3),(79,-1),(31,0),(18,2)],GOLD)
        poly([(31,0),(79,-2),(89,-4),(89,5),(76,7),(35,7)],accent)
        poly([(39,-6),(72,-6),(71,-3),(42,-2)],"#eac183")
        for band in ([24,31,74,89,97],[24,44,71,93],[23,32,49,64,80,93],[22,27,62,76,95])[i]:
            d.line((band,y-7,band-1,y+8),fill="#4d3030",width=3)
            d.line((band+1,y-6,band,y+6),fill=GOLD,width=2)
            d.point((band,y-6),fill=CREAM)
        d.ellipse((98,y-9,108,y+10),fill=OUTLINE)
        d.ellipse((100,y-7,107,y+8),fill=GOLD)
        d.ellipse((103,y-5,107,y+6),fill="#2f2d35")
        d.point((106,y),fill=glint)
        d.line((39,y+1,57,y),fill=glint,width=2)
        d.ellipse((9,y-9,27,y+9),fill=OUTLINE)
        d.ellipse((11,y-7,25,y+7),fill="#b8793f")
        d.ellipse((14,y-5,22,y+4),fill=accent);d.point((16,y-4),fill=glint)
        atlas.alpha_composite(im,(i*128,0))
    return atlas


def quantized_rgba(im):
    # Preserve the real alpha plane when limiting pigments. The engine's PNG
    # audit and the transparent gutters both require an RGBA8 export.
    result=im.convert("RGB").quantize(223,dither=Image.Dither.NONE).convert("RGBA")
    result.putalpha(im.getchannel("A"))
    return result


def save_png(im, path):
    temporary=path.with_suffix(".tmp")
    im.save(temporary,format="PNG",optimize=True)
    temporary.replace(path)


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--masters", nargs=2, type=Path, metavar=("INTACT", "WRECK"),
                        help="Refresh the registered source drawings from the two original sheets")
    parser.add_argument("--output",type=Path,default=ROOT/"assets")
    args=parser.parse_args()
    source_file=Path(__file__).parent/".vehicle-art"/"registered.png"
    if args.masters:
        intact,damaged=map(Image.open,args.masters)
        source=Image.new("RGBA",(3*CELL[0],4*CELL[1]))
        for i,kind in enumerate(KINDS):
            original=normalize(intact,i)
            for j,cell in enumerate([original,damaged_master(damaged,kind,i,False,original),
                                     damaged_master(damaged,kind,i,True,original)]):
                source.paste(cell,(j*CELL[0],i*CELL[1]))
        source_file.parent.mkdir(exist_ok=True)
        source.save(source_file,optimize=True)
    source=Image.open(source_file).convert("RGBA")
    for i,kind in enumerate(KINDS):
        body,damaged,final=[source.crop((j*CELL[0],i*CELL[1],(j+1)*CELL[0],(i+1)*CELL[1])) for j in range(3)]
        collar(body,kind)
        cells=[drive(body,kind,f) for f in range(6)]
        cells.extend([damaged,wreck(damaged,kind,1),wreck(damaged,kind,2)])
        cells.extend(settling(final,kind,f) for f in [3,4,5])
        cells.extend(hatch(body,kind,a) for a in (15,31,48,62))
        if kind == "drill":
            cells.extend(drill_stride(body, frame) for frame in range(12))
            save_png(drill_flutes(body),args.output/"m1-drill-flutes.png")
        atlas=Image.new("RGBA",(CELL[0]*4,CELL[1]*math.ceil(len(cells)/4)))
        for j,cell in enumerate(cells):
            atlas.paste(cell,(j%4*CELL[0],j//4*CELL[1]))
        save_png(quantized_rgba(atlas),args.output/f"m1-vehicle-{kind}.png")
    save_png(quantized_rgba(barrel_sheet()),args.output/"m1-vehicle-barrels.png")


if __name__=="__main__":
    main()
