"""Move each keeper's painted wrist, sleeve and attached satchel on the presentation key."""

import json
from pathlib import Path

from PIL import Image


ROOT=Path(__file__).resolve().parents[1]
CELL=(176,184)
# Coordinates in original frame-local source pixels. The bag is held with the
# left arm on all eight authored variations. The head, coat, hips and feet stay rigid.
SOCKETS=((28,99),(30,87),(28,80),(32,82),(29,85),(30,79),(28,76),(32,87))
OFFSETS=((12,5),(7,3),(0,0),(2,-3),(4,-1))


def smooth(t):
    t=max(0.,min(1.,t))
    return t*t*(3.-2.*t)


def gesture(source,hand,delta):
    # Invert a local articulated displacement. The bag itself is translated as
    # a solid object; motion tapers out from the wrist to the upper sleeve.
    x0,y0=hand
    px=source.load()
    out=Image.new("RGBA",source.size)
    put=out.load()
    def weight(x,y):
        sleeve=smooth((x0+49-x)/37.)
        band=smooth((y-y0+20)/13.)*smooth((y0+44-y)/16.)
        return sleeve*band
    for y in range(source.height):
        for x in range(source.width):
            u,v=x,y
            for _ in range(3):
                w=weight(u,v)
                u=x-delta[0]*w
                v=y-delta[1]*w
            a,b=round(u),round(v)
            if 0<=a<source.width and 0<=b<source.height:
                put[x,y]=px[a,b]
    return out


def main():
    registration=json.loads((ROOT/"assets/CAMPAIGN-EXPANSION-PROVENANCE.json").read_text())["atlases"]["rescue-npcs"]
    sheet=Image.open(ROOT/registration["path"])
    atlas=Image.new("RGBA",(CELL[0]*len(OFFSETS),CELL[1]*len(SOCKETS)))
    for row,(sx,sy) in enumerate(SOCKETS):
        f=registration["frames"][row][5]
        # Copy the original RGBA rows verbatim. In particular the softly inked
        # outlines must keep their authored alpha when switching out of the salute.
        left,top,right,bottom=f["bounds"]
        fx,fy=f["rect"][:2]
        base=Image.new("RGBA",(right-left+4,bottom-top+4))
        for y,x,length in f["runs"]:
            row_pixels=sheet.crop((fx+x,fy+y,fx+x+length,fy+y+1))
            base.paste(row_pixels,(x-left+2,y-top+2))
        hand=(sx-f["bounds"][0]+2,sy-f["bounds"][1]+2)
        for i,delta in enumerate(OFFSETS):
            cel=gesture(base,hand,delta) if delta!=(0,0) else base
            assert cel.crop((0,cel.height-12,cel.width,cel.height)).tobytes()==base.crop((0,cel.height-12,cel.width,cel.height)).tobytes()
            atlas.paste(cel,(i*CELL[0],row*CELL[1]))
    atlas.save(ROOT/"assets/cohesion/keeper-gifts.png",optimize=True)


if __name__=="__main__":
    main()
