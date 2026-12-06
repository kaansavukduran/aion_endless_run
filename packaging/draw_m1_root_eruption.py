"""Draw the Root Engine's branching, resin-lit floor roots at their actual play scale."""
from math import hypot, sin
from pathlib import Path

from PIL import Image, ImageDraw


CELL = (60, 128)
FLOOR = 119
STATES = ("crack", "split", "bud", "rise", "pierce", "branch", "withdraw", "settle")
# Four profiles keep their own twist, shoulder and reach between all eight states.
PROFILES = (
    ((29, 119), (11, 89), (47, 64), (30, 13)),
    ((31, 119), (44, 98), (9, 75), (14, 26)),
    ((31, 119), (14, 84), (50, 66), (46, 19)),
    ((29, 119), (45, 92), (15, 47), (28, 21)),
)
INK = "#30232d"
DARK = "#57373b"
BARK = "#88503f"
CEDAR = "#bd7950"
GOLD = "#e8a65d"
CREAM = "#ffdda0"
RESIN = "#ffb842"
EARTH = "#51413f"
MOSS = "#626937"
LEAF = "#a49c4a"


def xy(coords):
    return [(round(x), round(y)) for x, y in coords]


def trace(curve, t):
    return tuple((1-t)**3*a + 3*(1-t)**2*t*b + 3*(1-t)*t*t*c + t**3*d
                 for a, b, c, d in zip(*curve))


def stem(draw, curve, radius, key, amber):
    """Continuous bark-volume facets taper around each branching spline."""
    centers = [trace(curve, i / 25) for i in range(26)]
    left, right, light, seam = [], [], [], []
    for i, (x, y) in enumerate(centers):
        t = i / 25
        prev, nxt = centers[max(0, i-1)], centers[min(25, i+1)]
        dx, dy = nxt[0]-prev[0], nxt[1]-prev[1]
        length = max(1, hypot(dx, dy))
        nx, ny = -dy/length, dx/length
        width = radius*(1-t)**.68*(1+.08*sin(i*.87+key))+.32*(1-t)
        ridge = (-.29+.19*sin(t*6+key)) * width
        left.append((x-nx*width, y-ny*width))
        right.append((x+nx*width, y+ny*width))
        light.append((x+nx*ridge, y+ny*ridge))
        seam.append((x+nx*(ridge+width*.46), y+ny*(ridge+width*.46)))
    draw.polygon(xy(left+right[::-1]), INK)
    draw.polygon(xy(left[:-1]+seam[:-1][::-1]), BARK)
    draw.polygon(xy(left[1:23]+light[1:23][::-1]), CEDAR)
    draw.line(xy(left), INK, width=1)
    draw.line(xy(right), INK, width=1)
    for start in (2, 9, 16):
        draw.line(xy(light[start:start+4]), GOLD, width=1)
        draw.line(xy(seam[start:start+5]), DARK, width=1)
    if amber:
        draw.line(xy(seam[6:10]+light[10:13]+seam[13:17]), RESIN, width=2)
        draw.line(xy(light[10:13]), CREAM, width=1)


def leaf(draw, x, y, dx, dy):
    mid = (x+dx*.53,y+dy*.32)
    draw.polygon(xy([(x,y),(mid[0]-2,mid[1]-2),(x+dx,y+dy),
                     (mid[0]+2,mid[1]+2)]), INK)
    draw.line(xy([(x,y),(mid[0],mid[1]-1),(x+dx-1,y+dy)]), LEAF, width=1)


def debris(draw, variant, beat):
    for i in range(5):
        direction = 1 if i % 2 else -1
        dx = direction*(7+i*3+beat*2)
        x = 29+dx
        y = FLOOR-3-(i%3)*5-(3+beat*(4-i%3))
        if beat == 2:
            y += 10+i
        draw.polygon([(x-2,y),(x,y-2-i%2),(x+3,y-1),(x+2,y+1),(x-1,y+2)], DARK)
        draw.line([(x-1,y),(x,y-1),(x+1,y-1)], CEDAR if (i+variant)%2 else "#a39871")


def root_cell(variant, frame):
    im = Image.new("RGBA", CELL)
    draw = ImageDraw.Draw(im)
    off = variant%3-1
    outline = [(3,119),(9,116),(15,117),(22+off,113),(30,115),(38,113),
               (44,116),(50,115),(56,119),(48,121),(36,121),(27,123),(17,121),(9,121)]
    if frame in (0,7):
        draw.line([(4,119),(14,117),(23,119),(29,116),(35,118),(43,116),(53,118)], DARK, width=2)
        draw.line([(14,117),(23,119),(29,116)], CEDAR, width=1)
        if frame == 7:
            for x, y in [(8,118),(37,117),(49,118)]:
                draw.polygon([(x,y),(x+2,y-2),(x+5,y),(x+2,y+1)], EARTH)
        return im
    draw.polygon(outline, INK)
    draw.line(outline[:9], CEDAR, width=2)
    draw.line([(11,119),(18,118),(23,120),(30,116),(38,118),(45,116),(52,117)],
              RESIN if frame<6 else BARK, width=2)
    if frame == 1:
        return im
    curve = PROFILES[variant]
    reach = (0,0,.15,.43,1.,1.,.38)[frame]
    dx = (0,0,-3,1,0,2,-3)[frame]
    rise_curve = [(x+dx*i/3, FLOOR+(y-FLOOR)*reach) for i,(x,y) in enumerate(curve)]
    split = trace(rise_curve, .48)
    side = -1 if variant%2 else 1
    branch_scale = (0,0,.18,.50,.83,1.,.33)[frame]
    end = (split[0]+side*(18+variant%2)*branch_scale, split[1]-31*branch_scale)
    fork = [split,(split[0]+side*11,split[1]+1),
            (end[0]-side*6,end[1]+17*branch_scale),end]
    stem(draw, fork, 4.8*branch_scale+1., variant+1, frame==5)
    stem(draw, rise_curve, 8+variant%2, variant, frame in (4,5))
    if frame in (3,4,5,6):
        x,y = trace(rise_curve,.40)
        leaf(draw,x,y,-side*10,-5)
        leaf(draw,x-2*side,y+4,-side*7,-2)
        draw.point(xy([(x,y-1)])[0],MOSS)
    for x, y in [(9,119),(18,118),(40,117),(48,119)]:
        draw.polygon([(x-3,y+1),(x-1,y-3),(x+1,y-2),(x+3,y),(x+2,y+1)], EARTH)
        draw.line([(x-2,y-1),(x-1,y-2),(x,y-2)], CEDAR)
    if frame in (3,4,5,6):
        debris(draw,variant,frame-3)
    return im


def heel(height):
    """Root toes with real tread, gripping the downhill face below a planted boot."""
    im=Image.new("RGBA", CELL)
    draw=ImageDraw.Draw(im)
    y=FLOOR-height
    for dx,width in ((-10,5),(1,8),(10,5)):
        foot_x=30+dx
        curve=[(foot_x,y),(foot_x+4,y+height*.38),(foot_x-5,FLOOR-5),(foot_x-8+dx*.2,FLOOR)]
        stem(draw,curve,width,dx*.1,False)
        toe=round(foot_x-8+dx*.2)
        draw.polygon([(toe-6,FLOOR),(toe-4,FLOOR-3),(toe,FLOOR-4),(toe+3,FLOOR-2),(toe+3,FLOOR)],DARK)
        draw.line([(toe-4,FLOOR-1),(toe-1,FLOOR-3),(toe+1,FLOOR-3)],CEDAR,width=1)
    return im


def boundary(beat):
    """Amber seed motes mark the true unsafe edge even before the ground splits."""
    im=Image.new("RGBA",CELL)
    draw=ImageDraw.Draw(im)
    core=CREAM if beat==2 else GOLD
    draw.polygon([(18,119),(23,116),(27,118),(29,112),(32,113),
                  (34,118),(39,117),(43,120),(35,122),(25,121)],INK)
    draw.line([(22,118),(27,119),(30,114),(33,118),(39,118)],CEDAR,width=2)
    for i,y in enumerate((16,42,68,94)):
        x=30 if i==0 else 30+(i%2)*2
        if i==0:
            draw.polygon([(30,13),(33,16),(33,19),(30,23),(27,20),(27,17)],INK)
            draw.line([(30,15),(30,19),(29,20)],core,width=2)
        else:
            draw.polygon([(x-1,y-2),(x+2,y-4),(x+3,y-3),(x+2,y+1),(x-1,y+3)],INK)
            draw.line([(x+1,y-2),(x,y)],core if beat in (1,2) else CEDAR,width=1)
    draw.polygon([(28,114),(25,109),(23,101),(28,104),(31,110),
                  (34,103),(39,101),(37,109),(33,113)],INK)
    draw.line([(25,104),(28,108),(29,111)],GOLD,width=2)
    draw.line([(35,106),(33,111)],core,width=2)
    return im


def main():
    sheet = Image.new("RGBA",(CELL[0]*len(STATES),CELL[1]*(len(PROFILES)+2)))
    for variant in range(len(PROFILES)):
        for frame in range(len(STATES)):
            sheet.alpha_composite(root_cell(variant,frame),(frame*CELL[0],variant*CELL[1]))
    for index in range(8):
        sheet.alpha_composite(heel(8+index*6),(index*CELL[0],len(PROFILES)*CELL[1]))
    for beat in range(3):
        sheet.alpha_composite(boundary(beat),(beat*CELL[0],(len(PROFILES)+1)*CELL[1]))
    sheet.save(Path(__file__).resolve().parents[1]/"assets/m1-root-eruption.png",optimize=True)


if __name__ == "__main__":
    main()
