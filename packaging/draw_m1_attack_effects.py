"""Original Mission 1 flame, blast, muzzle and tongue pixel drawings, authored at play size."""
from math import cos, hypot, pi, sin, sqrt, tau
from pathlib import Path

from PIL import Image, ImageDraw

ASSETS = Path(__file__).resolve().parents[1] / "assets"
FLAME = ("#542a39", "#9b3f3e", "#d55b39", "#f18143", "#ffb553", "#ffdb86", "#fff3bd")
LENGTHS = (24, 64, 124, 188, 240)
TONGUE_X = (0, 32, 104, 240, 440)


def points(pairs):
    return [(round(x), round(y)) for x, y in pairs]


def stroke(draw, path, widths, color):
    """A tapered ribbon with normals along its spine rather than a scaled line."""
    top, bottom = [], []
    for i, ((x, y), width) in enumerate(zip(path, widths)):
        x0, y0 = path[max(0, i - 1)]
        x1, y1 = path[min(len(path) - 1, i + 1)]
        normalizer = max(0.01, hypot(x1 - x0, y1 - y0))
        nx, ny = -(y1 - y0) / normalizer, (x1 - x0) / normalizer
        top.append((x + nx * width, y + ny * width))
        bottom.append((x - nx * width, y - ny * width))
    draw.polygon(points(top + bottom[::-1]), fill=color)


def bezier(controls, steps=56):
    a, b, c, d = controls
    return [tuple((1-t)**3*a[k] + 3*t*(1-t)**2*b[k] + 3*t*t*(1-t)*c[k] + t**3*d[k]
                  for k in (0, 1)) for t in (i/steps for i in range(steps + 1))]


def sweep(draw, controls, amplitude, phase, thickness, far):
    path = bezier(controls)
    n = len(path)-1
    path = [(x, y + amplitude*sin(phase+3.4*pi*i/n)*sin(pi*i/n))
            for i, (x,y) in enumerate(path)]
    widths = [thickness*sin(pi*i/n)**.68*(.64+.50*i/n) for i in range(n+1)]
    for ratio, dy, ink in [(1.0,0,FLAME[0]), (.82,-.3,FLAME[1]),
                           (.61,-.7,FLAME[2]), (.39,-1.,FLAME[3 if far else 4])]:
        stroke(draw, [(x,y+dy) for x,y in path], [w*ratio for w in widths], ink)
    start, end = (17,44) if far else (21,48)
    stroke(draw, [(x,y-1.4) for x,y in path[start:end]],
           [1.6*sin(pi*i/(end-start-1)) for i in range(end-start)], FLAME[4 if far else 5])
    if not far:
        draw.line(points([(x,y-1.8) for x,y in path[31:40]]), fill=FLAME[6])


def sprint_fire_sheet():
    sheet = Image.new("RGBA", (1024,144))
    for f in range(8):
        angle=tau*f/8
        for front in (False, True):
            cell=Image.new("RGBA",(128,72))
            d=ImageDraw.Draw(cell)
            if front:
                # A low clockwise lick curves in front of the shins, clear of the face.
                sweep(d, [(4,42+3*sin(angle)),(31,47),(79,82),(119,42)],
                      4.,angle,6.,False)
                sweep(d, [(18,56+4*cos(angle)),(38,63),(71,68),(95,58)],
                      2.,angle+.5,3.7,False)
                sweep(d, [(89,57),(111,55),(121,45),(115,37+3*sin(angle))],
                      1.,angle+.2,3.1,False)
            else:
                # The far side folds into itself: a hot reverse curl plus two lifted tails.
                sweep(d, [(3,17+4*sin(angle)),(31,23),(28,44),(98,48)],
                      5.,angle+.5,10.,True)
                sweep(d, [(14,37+3*cos(angle)),(27,38),(43,21),(71,38)],
                      4.,angle-.3,4.7,True)
                sweep(d, [(61,33),(91,53),(107,42),(101,24+2*cos(angle))],
                      2.,angle,5.3,True)
            for i in range(4):
                drift=(f/8+i*.25)%1.
                x=69-58*drift
                y=(53 if front else 28)-drift*11+4*sin(angle+2*i)
                d.polygon(points([(x-3,y),(x,y-2),(x+3,y-1),(x+1,y+1)]),
                          fill=FLAME[3 if i%2 else 4])
                if i%2: d.point(points([(x+1,y-1)])[0],fill=FLAME[5])
            sheet.paste(cell,(128*f,72*int(front)))
    return sheet


# Placement and rotation of individual boiling pockets are held through all eight keys.
VOLUMES = ((-.79,-.25,.27),(-.52,-.66,.28),(-.18,-.88,.33),(.24,-.86,.26),
           (.58,-.62,.29),(.84,-.19,.31),(.68,.29,.29),(.3,.56,.3),
           (-.18,.53,.34),(-.65,.31,.32),(-.07,-.04,.44))
SMOKE = ("#3d3141","#5c4350","#796065","#a17b72","#c99980")
RADIUS = (10,23,39,48,54,57,57,56)
HEAT = (1.,1.,.96,.8,.55,.31,.13,0.)


def blast_cel(frame):
    image=Image.new("RGBA",(128,128))
    d=ImageDraw.Draw(image)
    radius=RADIUS[frame]
    heat=HEAT[frame]
    progress=frame/7
    if frame in (1,2,3):
        # A split, short-lived pressure rim remains open between the four limbs.
        r=radius*1.1
        box=(64-r,64-.78*r,64+r,64+.78*r)
        for a in (18,114,226,302):
            d.arc(box,a,a+35,fill=FLAME[4],width=1)
    if frame<=4:
        for k in range(9):
            a=k*tau/9+.07*sin(k*17)
            ux,uy=cos(a),sin(a)
            rr=min(61,radius*(1.3+.2*sin(k*11)))
            path=[(64+ux*radius*.50,64+uy*radius*.47),
                  (64+ux*radius*.90,64+uy*radius*.80),
                  (64+ux*rr,64+uy*rr*.89)]
            stroke(d,path,[4.,2.,0.],FLAME[2])
            d.line(points(path[1:]),fill=FLAME[5])
    # One connected rolling volume. Overlapping billows share an outside contour;
    # their creases reflect fire from below and turn violet as the hot gas cools.
    volumes=[]
    for i,(vx,vy,width) in enumerate(VOLUMES):
        if frame==7 and i in (4,8,10):continue
        drift=progress**2
        x=64+vx*radius*(.74+.18*drift)+4*drift*sin(i)
        y=64+vy*radius*(.61+.16*drift)-drift*(6+5*cos(i))
        r=radius*width*(1.58-.53*drift)
        if i==10:r*=max(.32,1.-.17*max(0,frame-3))
        volumes.append((x,y,r,r*(.87+.08*sin(i)),i))
    palette=("#392e3f","#564456","#755465","#94626b","#ad786f","#c69178",
             "#a34e43","#d5633f","#e77b49","#fa9d54","#ffbc66","#ffd888","#fff1b2")
    for y in range(128):
        for x in range(128):
            inside=-1.
            light=0.
            crease=0.
            for cx,cy,rx,ry,i in volumes:
                dx,dy=(x-cx)/rx,(y-cy)/ry
                distance=dx*dx+dy*dy
                if distance>1.35:continue
                # Two slow waves break up round edges without single-pixel noise.
                irregular=.11*sin(4*dx+2*dy+.6*i)+.055*sin(6*dy-2*dx+i)
                depth=1.-distance+irregular
                if depth<=0.:continue
                z=sqrt(depth)
                inside=max(inside,depth*min(rx,ry))
                light=max(light,z*.68-dx*.28-dy*.37)
                # Raised folds crowd toward the ignition point before the smoke vents.
                fold=z*.88+.36*dy-.13*dx+.07*sin(3.7*dx+3.2*dy+i)
                crease=max(crease,fold)
            if inside<0:continue
            if inside<1.05:
                ink=0 if heat<.7 else 6
            else:
                # A tapering fire column connects the folds around the impact;
                # progressively less flame shows as the expanding gas cools.
                dx,dy=(x-64)/max(radius,1),(y-63+3*progress)/max(radius,1)
                belly=max(0.,1.-1.2*dx*dx-1.4*dy*dy)
                plume=heat*(.51+.51*belly)+crease*.43+.08*sin(11*dx+6*dy+.4*frame)
                if plume>.80 and heat>.13:
                    ink=min(12,6+int((plume-.8)*10))
                else:
                    ink=min(5,max(0,int((light+.06)*5.4)))
            image.putpixel((x,y),tuple(bytes.fromhex(palette[ink][1:]))+(255,))
    if frame<=3:
        # Forks of incandescent gas break through the hottest part of the cloud.
        k=(.68,.94,.9,.72)[frame]*radius
        for ox,oy,reach_x,reach_y,w in ((-.05,.17,.15,-.57,.16),(-.18,.12,-.56,-.12,.13),
                                       (.07,.15,.56,-.15,.12),(-.03,.26,-.13,.59,.10)):
            path=bezier([(64+ox*k,64+oy*k),(64+ox*k*.7,64+oy*k*.7),
                         (64+(reach_x+.11)*k,64+(reach_y+.18)*k),(64+reach_x*k,64+reach_y*k)],24)
            widths=[w*k*(1-j/24)**.75 for j in range(25)]
            stroke(d,path,widths,FLAME[4])
            stroke(d,path[:-3],[q*.48 for q in widths[:-3]],FLAME[6])
    if frame>=2:
        for k in range(10):
            a=k*tau/10+.24
            rr=min(61, radius+3+k%3)
            x,y=64+cos(a)*rr,64+sin(a)*rr*.88-progress*5.
            p=[(x,y),(x+cos(a)*2,y+sin(a)*2)]
            d.line(points(p),fill=FLAME[4] if frame<6 else SMOKE[2],width=2 if k%3==0 else 1)
    return image


MUZZLES = ("pistol","heavy","scatter","arc","beam","disc","harpoon","seeker","spore",
           "rocket","nova","skimmer","shell","wind","drill")
# Curved darts for propellant, forked discharges for electrical ammo, stepped rings for pressure.
PLUMES = {
    "pistol": [(21,0,3),(10,-5,1)], "heavy":[(30,-1,5),(17,-7,2),(19,6,2)],
    "scatter":[(19,-10,3),(24,0,3),(18,9,3)], "arc":[(27,-6,2),(19,5,2)],
    "beam":[(36,0,2)], "disc":[(24,-6,2),(24,6,2)],
    "harpoon":[(23,0,2),(10,6,2)], "seeker":[(25,0,3),(16,-7,2),(16,7,2)],
    "spore":[(17,-4,3),(20,4,3)], "rocket":[(31,-3,6),(18,9,3),(14,-9,2)],
    "nova":[(20,-6,3),(21,5,3)], "skimmer":[(26,0,4),(14,6,2)],
    "shell":[(27,-4,5),(20,7,3)], "wind":[(27,-4,2),(23,4,2)],
    "drill":[(30,0,4),(20,-7,2),(15,8,2)]}
ENERGY = {
    "arc":("#34465b","#4e8395","#8cbdc3","#e6fcdf"),"beam":("#534257","#b59666","#ead596","#fffada"),
    "disc":("#644548","#b27566","#e2ad83","#ffeec2"),"harpoon":("#344e52","#619080","#a4ceb1","#f1f3be"),
    "seeker":("#32494d","#57998c","#abe7be","#efffd1"),"spore":("#4c374d","#956689","#db9dbd","#ffeecc"),
    "nova":("#553649","#aa617b","#ee9d99","#fff1c4"),
    "skimmer":("#314554","#54838b","#a2d3cb","#edf8d2"),"shell":("#364551","#548e90","#ade6d5","#efffd8"),
    "wind":("#304b51","#6ea39e","#b1decb","#f3ffdc"),"drill":("#4d3d52","#9c7897","#dcc2d6","#fff3ca")}


def muzzle(kind,phase):
    im=Image.new("RGBA",(48,32))
    d=ImageDraw.Draw(im)
    ink,shade,light,core=ENERGY.get(kind,(FLAME[0],FLAME[2],FLAME[4],FLAME[6]))
    extent=(.58,1.,.73)[phase]
    for i,(length,rise,width) in enumerate(PLUMES[kind]):
        ex,ey=3+length*extent,16+rise*(.8+.2*phase)
        path=bezier([(2,16),(8,16-rise*.14),(ex*.67,ey+(-2 if i%2 else 2)),(ex,ey)],22)
        if kind=="arc":
            path=[(x,y+((j//4)%2)*3*sin(j*pi/22)) for j,(x,y) in enumerate(path)]
        if phase==2 and i!=0:path=path[8:]
        widths=[width*(1-j/(len(path)-1))**.46+.42 for j in range(len(path))]
        stroke(d,path,widths,ink)
        stroke(d,path,[max(.18,w-.85) for w in widths],shade)
        stroke(d,path[:-2],[w*.43 for w in widths[:-2]],light)
        if phase!=2:d.line(points(path[1:9]),fill=core,width=2)
    if kind in ("beam","disc","nova","shell","drill","wind"):
        x=round(7+phase*4);r=4 if kind=="beam" else 5+phase
        d.arc((x-r*.5,16-r,x+r*.5,16+r),48,312,fill=light,width=1)
    if kind in ("spore","seeker","rocket","nova"):
        for i in range(3):
            x,y=round(12+phase*4+i*3),round(16+(-1)**i*(6+phase+i))
            d.ellipse((x-1,y-1,x+2,y+1),fill=shade);d.point((x,y-1),fill=light)
    return im


def tongue(length,retract):
    im=Image.new("RGBA",(length,32))
    d=ImageDraw.Draw(im)
    ramp=("#592c40","#9a465c","#bf5a70","#df7787","#f5a39d","#ffd7b3")
    last=length-1
    def cross(x):
        t=x/last
        # Both endpoints stay on the horizontal socket line. A returning cast relaxes.
        envelope=min(1.,length/108)
        y=14+envelope*sin(pi*t)*(5.3+3.2*sin(t*tau+(.4 if retract else -.25)))
        if retract:y+=envelope*2.1*sin(tau*t)*sin(pi*t)
        pad=max(0.,1-abs(x-(last-min(7.,last*.1)))/min(17.,last*.19))
        h=(4.4*(1-t)+1.9*t+4.1*pad)*min(1,length/40+.35)
        if x>last-4:h*=max(.14,(last-x)/4)
        return y,h
    for x in range(length):
        y,h=cross(x)
        lo,hi=round(y-h),round(y+h)
        d.line((x,lo,x,hi),fill=ramp[0])
        if hi-lo<2:continue
        d.line((x,lo+1,x,hi-1),fill=ramp[2])
        d.line((x,lo+1,x,round(y+.25*h)),fill=ramp[3])
        if hi-lo>=5:
            d.point((x,lo+1),fill=ramp[4])
            d.point((x,hi-1),fill=ramp[1])
    for start,end in ((.03,.17),(.28,.35),(.54,.62),(.83,.88),(.91,.96)):
        p=[]
        for x in range(round(last*start),round(last*end)+1):
            y,h=cross(x);p.append((x,round(y-h*.48)))
        if len(p)>1:d.line(p,fill=ramp[5])
    if length>=64:
        # The paler lip and three dark cup marks turn the blunt pad toward the player.
        pad=last-8
        for offset,level in ((-3,-.08),(0,-.18),(3,.06)):
            x=pad+offset
            y,h=cross(x)
            d.line((x,round(y+h*level),x+1,round(y+h*level)),fill=ramp[2])
            d.point((x,round(y+h*level)+1),fill=ramp[4])
    return im


def export(out):
    sprint_fire_sheet().save(out/"m1-sprint-fire.png",optimize=True)
    sheet=Image.new("RGBA",(1024,288))
    for frame in range(8):
        sheet.paste(blast_cel(frame),(frame*128,0))
    for index,kind in enumerate(MUZZLES):
        for frame in range(3):
            sheet.paste(muzzle(kind,frame),(index*48,128+frame*32))
    for row in range(2):
        for x,length in zip(TONGUE_X,LENGTHS):
            sheet.paste(tongue(length,bool(row)),(x,224+row*32))
    sheet.save(out/"m1-action-effects.png",optimize=True)


if __name__=="__main__":
    export(ASSETS)
