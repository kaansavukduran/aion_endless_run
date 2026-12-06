"""Register the Root Engine's rigid chassis, independently drawn limbs and broken poses.

Run from any directory. Original art plates live under docs/art-sources/root-engine.
The floor, left/right sockets and core stay in the game's original world coordinates.
"""
import hashlib
import json
from math import atan2, cos, pi, sin, sqrt
from pathlib import Path

from PIL import Image, ImageDraw, ImageEnhance


ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "docs/art-sources/root-engine"
ASSETS = ROOT / "assets"
CELL = (384, 304)
DENSITY = 1.25
RASTER = (480, 380)
PIVOT = (205, 296)
PORTS = ((-73, -151), (100, -152))
CORE = (28, -119)
# Foreground hand action and far hand counterpose for each beat. Each shoulder
# attaches to the same rivet on every frame; the trunk never tilts or stretches.
ACTIONS = (
    ("stand",3,0,1), ("breathe",3,0,1),
    ("root_lift",4,3,2), ("port_draw",3,4,1), ("port_brace",3,1,1),
    ("port_fire",0,2,1), ("rest",0,3,1), ("root_release",2,3,2),
    ("root_windup",1,1,2), ("root_strike",2,0,2),
    ("charge_windup",1,4,3), ("stride_reach",5,1,3),
    ("recover",3,4,3), ("buckle",4,0,3),
    ("broken",None,None,3), ("wreck",None,None,3),
    ("root_idle",3,0,2), ("charge_idle",3,0,3),
    ("stride_contact",0,5,3), ("stride_compress",3,2,3),
    ("stride_pass",4,3,3), ("root_draw",4,1,2),
    ("charge_draw",4,4,3), ("shield_settle",0,3,2),
)
INK = "#322226"
BRASS = "#a16742"


def units(value):
    return round(value*DENSITY)


def rasterize(source, size, copy_limit=162):
    """Supersample genuine source ink and keep binary alpha at the crop edge."""
    pic = source.resize(size, Image.Resampling.LANCZOS)
    alpha = pic.getchannel("A").point(lambda a: 255 if a >= 131 else 0)
    rgb = pic.convert("RGB").quantize(colors=copy_limit, dither=Image.Dither.NONE).convert("RGBA")
    rgb.putalpha(alpha)
    out = Image.new("RGBA",size)
    out.paste(rgb, mask=alpha)
    return out


def plate(img, piece, at):
    img.alpha_composite(piece, (units(at[0]), units(at[1])))


def make_limbs():
    master = Image.open(ART/"articulated-limbs.png").convert("RGBA")
    result = {}
    for index in range(6):
        left,top = index%3*256,index//3*256
        cell = master.crop((left,top,left+256,top+256))
        for far,scale in ((False,.695),(True,.59)):
            side = units(256*scale)
            limb = rasterize(cell,(side,side))
            if far:
                shade=ImageEnhance.Brightness(limb.convert("RGB")).enhance(.84).convert("RGBA")
                shade.putalpha(limb.getchannel("A"))
                limb=shade
            # Pivots in art are on actual bolts, independent of each hand silhouette.
            joint = (140.,187.) if far else (308.,187.)
            at=(joint[0]-scale*221,joint[1]-scale*50)
            result[index,far] = limb,at
    return result


def phase_seams(chassis,phase,beat):
    # A burst boiler sheds the right mushroom cap in the final phase. Splintered
    # fibers remain on its rooted stalk; the pressure shell underneath is rigid.
    if phase==3:
        edge=[(291,67),(299,69),(304,64),(307,68),(312,62),(316,66),(320,58),(324,63)]
        cutoff=[(279,22),(354,22),(354,65),*edge[::-1],(279,67)]
        pen=ImageDraw.Draw(chassis)
        pen.polygon([(units(x),units(y)) for x,y in cutoff],fill=(0,0,0,0))
        pen.line([(units(x),units(y+1)) for x,y in edge[1:-1]],fill="#dd9a60",width=2)
    layer=Image.new("RGBA", RASTER)
    pen=ImageDraw.Draw(layer)
    if phase==2:
        cap_crack=[(308,31),(311,37),(307,42),(312,47),(311,52),(317,57)]
        pen.line([(units(x),units(y)) for x,y in cap_crack],fill="#71362e",width=3)
        pen.line([(units(x+1),units(y+1)) for x,y in cap_crack[2:5]],fill="#e3a04e",width=1)
    split=[[(172,114),(178,118),(176,126),(181,133),(177,141)],
           [(251,127),(261,134),(259,140),(264,149)],
           [(226,205),(217,216),(220,222),(216,229),(211,231)],
           [(318,109),(324,115),(322,120),(326,126)]]
    level=3 if phase==3 else 2
    for i,line in enumerate(split[:level+1]):
        points=[(units(x),units(y)) for x,y in line]
        pen.line(points, fill="#4d3132", width=units(3))
        pen.line(points[1:], fill="#e39749" if phase==3 else "#aa6941", width=units(1))
        if phase==3 and i%2==0:
            pen.line(points[1:3], fill="#faba5a", width=units(1))
    # The two exhaust slots on the right neck brighten while actually charging.
    if beat in ("charge_windup","root_windup","port_brace","stride_reach"):
        for x in (282,287,292):
            pen.line([(units(x),units(110)),(units(x+2),units(107))],fill="#ffc373",width=2)
    chassis.alpha_composite(layer)


def compose():
    src=Image.open(ART/"chassis.png").convert("RGBA")
    body=rasterize(src,(units(302),units(302*src.height/src.width)))
    limbs=make_limbs()
    ruins=Image.open(ART/"collapse.png").convert("RGBA")
    result=[]
    for index,(name,near,far,phase) in enumerate(ACTIONS):
        canvas=Image.new("RGBA",RASTER)
        if name in ("buckle","broken","wreck"):
            stage=("buckle","broken","wreck").index(name)
            art=ruins.crop((480*stage,0,480*(stage+1),420))
            art=art.crop(art.getbbox())
            width=units((295,315,326)[stage])
            art=rasterize(art,(width,round(width*art.height/art.width)))
            canvas.alpha_composite(art,(units(PIVOT[0])-width//2,units(PIVOT[1])-art.height))
        else:
            canvas.alpha_composite(body,(units(58),units(PIVOT[1])-body.height))
            if phase>1:phase_seams(canvas,phase,name)
            for far_side,kind in ((True,far),(False,near)):
                part,at=limbs[kind,far_side]
                plate(canvas,part,at)
            if name=="breathe":
                # Only the two copper vent slits catch a little light. The planted
                # boots, shoulder bolts, crown and rigid shell do not move at rest.
                pen=ImageDraw.Draw(canvas)
                for x,y in [(274,123),(278,121),(282,120)]:
                    pen.line([(units(x),units(y)),(units(x+2),units(y-2))],fill="#d09a58",width=1)
        result.append(canvas)
    return result


def ellipse(draw,cx,cy,rx,ry,colour):
    draw.ellipse((cx-rx,cy-ry,cx+rx,cy+ry),fill=colour)


def fitting(index):
    """A turned bronze flange, three-bore nozzle or iris and torn metal."""
    im=Image.new("RGBA",(128,128))
    pen=ImageDraw.Draw(im)
    cx,cy=64,64
    core = index in (3,4,5,6,7)
    rx,ry=(38,43) if core else (32,30)
    if index==9:rx,ry=31,24
    metal=["#493137","#694336","#925d41","#b9794a","#d39657","#f4bb6d","#ffe0a0"]
    for y in range(cy-ry-2,cy+ry+3):
        for x in range(cx-rx-2,cx+rx+3):
            u,v=(x-cx)/rx,(y-cy)/ry
            r=sqrt(u*u+v*v)
            if r>1:continue
            a=atan2(v,u)
            if r>.95: colour=INK
            elif r<.72: colour="#38272b"
            else:
                light=(1+cos(a+2.45))*.5
                bevel=1 if .81<r<.88 else (-2 if r<.76 or r>.91 else 0)
                colour=metal[max(0,min(6,round(1+light*3.8)+bevel))]
            im.putpixel((x,y),tuple(bytes.fromhex(colour[1:]))+(255,))
    for i in range(8):
        a=pi*(i*2+1)/8
        x,y=round(cx+cos(a)*rx*.835),round(cy+sin(a)*ry*.835)
        ellipse(pen,x,y,3,3,INK);ellipse(pen,x-1,y-1,2,2,BRASS)
        pen.point((x-1,y-2),fill="#f5c677")
        pen.point((x,y+1),fill="#48332c")
    if index in (0,1):
        hot=index==1
        for dx,dy in [(-8,-5),(8,-5),(0,9)]:
            ellipse(pen,cx+dx,cy+dy,7,8,"#b47544")
            ellipse(pen,cx+dx,cy+dy,6,7,"#301f2b")
            ellipse(pen,cx+dx-1,cy+dy+2,4,4,"#ef8d43" if hot else "#446265")
            if hot:pen.line([(cx+dx-2,cy+dy+1),(cx+dx,cy+dy-2)],"#ffe6a0",width=2)
    elif index in (2,8,9):
        star=[(cx-15,cy-6),(cx-8,cy-14),(cx-4,cy-9),(cx+6,cy-14),
              (cx+7,cy-5),(cx+15,cy+1),(cx+5,cy+3),(cx+4,cy+13),(cx-3,cy+6),(cx-13,cy+10)]
        pen.polygon(star,fill="#241d25")
        pen.line(star[3:6],fill="#cb8650",width=2)
        pen.line([(cx+9,cy+5),(cx+19,cy+11),(cx+22,cy+22)],fill="#4c302e",width=3)
    elif index in (4,5):
        ellipse(pen,cx,cy,24,28,"#9a5a37")
        pen.polygon([(cx,cy-25),(cx+12,cy-13),(cx+18,cy+10),(cx+1,cy+24),(cx-16,cy+11),(cx-14,cy-10)],fill="#cc732f")
        pen.polygon([(cx,cy-24),(cx+7,cy-4),(cx+1,cy+22),(cx-11,cy+6)],fill="#f1a442")
        pen.polygon([(cx,cy-19),(cx+3,cy-5),(cx-3,cy+5),(cx-6,cy+4)],fill="#ffe6a3")
        if index==5:pen.line([(61,46),(66,58),(61,68),(67,78)],fill="#fff2be",width=2)
    else:
        for i in range(5):
            a=i*2*pi/5-.65
            points=[(cx+round(cos(a+t)*r),cy+round(sin(a+t)*r*1.12)) for t,r in [(0,24),(.69,23),(.92,6),(.7,0)]]
            pen.polygon(points,fill=metal[2+(i%2)])
            pen.line(points[:2],fill=metal[5],width=2);pen.line(points[2:],fill=INK,width=2)
        if index in (6,7):
            pen.line([(61,47),(64,56),(60,61),(67,72),(66,78)],fill="#3d2830",width=3)
            pen.line([(64,57),(61,62),(67,70)],fill="#e88e48" if index==7 else BRASS,width=1)
    return im


def main():
    frames=compose()
    sheet=Image.new("RGBA",(4*RASTER[0],((len(frames)+3)//4)*RASTER[1]))
    for n,frame in enumerate(frames):
        sheet.alpha_composite(frame,(n%4*RASTER[0],n//4*RASTER[1]))
    path=ASSETS/"m1-root-engine-body.png"
    sheet.save(path,optimize=True)
    damage=Image.open(ART/"service-fittings.png").convert("RGBA")
    parts=Image.new("RGBA",(512,512))
    for i in range(15):
        cel=fitting(i) if i<10 else damage.crop(((i-10)*128,0,(i-9)*128,128))
        parts.alpha_composite(cel,(i%4*128,i//4*128))
    parts.save(ASSETS/"m1-root-engine-hardware.png",optimize=True)
    source = (
        "Original OpenAI ImageGen production illustrations based on the project-owned "
        "Root Engine reference: one rigid chassis, six separately drawn limbs and three wrecks. "
        "Original art plates are under docs/art-sources/root-engine. Rigid alignment at the two "
        "shoulders. Branching floor roots are separately drawn at their world height."
    )
    info={"source":source,
          "columns":4,"source_cell":RASTER,"draw_cell":CELL,"floor_pivot":PIVOT,
          "ports":PORTS,"core":CORE,"distinct_frames":len(frames),
          "poses":[p[0] for p in ACTIONS],"idle":[0,1],"stride":[11,18,19,20],
          "windup":[4,8,10],"release":[5,9,11],"recover":[6,23,12],
          "collapse":[12,13,14,15],"sha256":hashlib.sha256(path.read_bytes()).hexdigest(),
          "frame_hashes":[hashlib.sha256(f.tobytes()).hexdigest() for f in frames]}
    (ASSETS/"m1-root-engine-body-PROVENANCE.json").write_text(json.dumps(info,indent=2)+"\n")


if __name__=="__main__":
    main()
