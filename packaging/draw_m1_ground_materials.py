"""Build wrapping near-ground and recessed bank strips from two original material studies."""

from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance

ROOT=Path(__file__).resolve().parents[1]
KEYS=ROOT/"docs/art-source"
OVERLAP=64
CAPS=("a7b987","d2ae80","a5ad9a","b3c386","a0bcb0","acaa8b","cab08e","b1a088")
BASES=("272a2d","2a2b2e","292e34","29292d","253438","2a2830","282930","29282e")
NAMES=("shore","quay","service","garden","canal","roots","relay","arena")


def join(a,b):
    """Cut along matching painted cracks instead of blurring mismatched stones."""
    cost=np.abs(a.astype(np.int32)-b.astype(np.int32)).sum(axis=2)
    cost[:,0]+=600
    cost[:,-1]+=600
    totals=cost[0].copy()
    back=np.zeros_like(cost,dtype=np.int8)
    for y in range(1,cost.shape[0]):
        options=np.stack((np.r_[10**8,totals[:-1]],totals,np.r_[totals[1:],10**8]))
        step=options.argmin(axis=0)
        back[y]=step-1
        totals=cost[y]+np.min(options,axis=0)
    path=np.empty(cost.shape[0],dtype=int)
    path[-1]=int(totals.argmin())
    for y in range(cost.shape[0]-1,0,-1):
        path[y-1]=path[y]+back[y,path[y]]
    return np.where((np.arange(OVERLAP)[None,:]<path[:,None])[:,:,None],a,b)


def art(sheet,material):
    col,row=material%2,material//2
    w,h=sheet.width//2,sheet.height//4
    # One horizontal texel per source texel. Discard partial neighbor rows.
    return np.asarray(sheet.crop((col*w,row*h+2,(col+1)*w,(row+1)*h-2))
                       .resize((768,256), Image.Resampling.LANCZOS))


def main():
    a,b=[Image.open(KEYS/("m1-field-terrain-"+suffix+".png")).convert("RGB") for suffix in ("a","b")]
    for i in range(8):
        first,second=art(a,i),art(b,i)
        together=np.concatenate((join(second[:,-OVERLAP:],first[:,:OVERLAP]),
                                 first[:,OVERLAP:-OVERLAP],join(first[:,-OVERLAP:],second[:,:OVERLAP]),
                                 second[:,OVERLAP:-OVERLAP]),axis=1)
        drawn=ImageEnhance.Color(Image.fromarray(together)).enhance(.82)
        # Darker value grouping prevents foreground enemies and items from vanishing on the ground.
        drawn=ImageEnhance.Brightness(drawn).enhance(.83)
        drawn=drawn.quantize(96,dither=Image.Dither.NONE).convert("RGBA")
        base=Image.new("RGBA",drawn.size,"#"+BASES[i])
        mask=Image.new("L",drawn.size)
        d=ImageDraw.Draw(mask)
        for y in range(190,256):
            t=(y-190)/65
            d.line((0,y,drawn.width-1,y),fill=round(255*t*t*(3-2*t)))
        floor=Image.composite(base,drawn,mask)
        ImageDraw.Draw(floor).line((0,0,floor.width-1,0),fill="#"+CAPS[i])
        # The bank is visually recessed and has no duplicate bright landing lip.
        bank=drawn.crop((0,52,1408,180)).convert("RGBA")
        bank=Image.blend(bank,Image.new("RGBA",bank.size,"#"+BASES[i]),.28)
        alpha=Image.new("L",bank.size,255)
        ink=ImageDraw.Draw(alpha)
        for y in range(16):
            t=y/15
            ink.line((0,y,bank.width-1,y),fill=round(255*t*t*(3-2*t)))
        bank.putalpha(alpha)
        output=Image.new("RGBA",(1408,384))
        output.paste(floor,(0,0))
        output.paste(bank,(0,256))
        output.save(ROOT/("assets/cohesion/ground-"+NAMES[i]+".png"),optimize=True)


if __name__=="__main__":
    main()
