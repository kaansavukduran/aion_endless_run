"""One-time 0.86.0 repair: the redrawn keeper walks carried a mirrored near hand.

Each walk cel (the first 12 of every 4 x 6 master) has its swinging hand
reflected across the forearm axis, which moves the thumb to the correct side
and redraws a one-pixel outline. Running it twice would undo the repair, so
it refuses masters that already carry the marker in KEEPER-HANDS.json.
usage: python3 packaging/fix_keeper_hands.py && python3 packaging/pack_keeper_gaits.py
"""
import colorsys,json,sys
from PIL import Image
import numpy as np
from scipy import ndimage
BOX={0:(126,116,154,144),1:(120,130,146,164),2:(124,124,150,152),3:(122,136,148,168),4:(126,126,156,156),5:(136,118,166,152),6:(136,112,166,140),7:(146,114,176,144)}
def hsv(c):return colorsys.rgb_to_hsv(*(c[:3]/255.))
def handmask(cel,box,k):
  x0,y0,x1,y1=box;H=np.zeros(cel.shape[:2],bool)
  for y in range(y0,y1):
    for x in range(x0,x1):
      c=cel[y,x]
      if c[3]<128:continue
      h,s,v=hsv(c);h*=360
      if k in (0,4): ok=(10<=h<=38 and .25<=s<=.75 and .25<=v<=.85)
      else: ok=(0<=h<=32 or h>=345) and .08<=s<=.6 and v>=.45
      H[y,x]=ok
  lab,n=ndimage.label(H)
  if n==0:return H
  sizes=ndimage.sum(H,lab,range(1,n+1));H=lab==(1+int(np.argmax(sizes)))
  H=ndimage.binary_closing(H,iterations=1)|H
  H=ndimage.binary_fill_holes(H)
  return H
def mirror(cel,M):
  ys,xs=np.nonzero(M);cy,cx=ys.mean(),xs.mean()
  w,v=np.linalg.eigh(np.cov(np.vstack([xs-cx,ys-cy])));d=v[:,1]
  dark=(cel[...,:3].sum(-1)<200)&(cel[...,3]>=128)
  ring=ndimage.binary_dilation(M,iterations=1)&~M
  outline=ring&dark
  ink=cel[outline].mean(0) if outline.any() else np.array([30,20,20,255])
  def refl(x,y):
    px,py=x-cx,y-cy;t=px*d[0]+py*d[1]
    return np.rint(cx+2*t*d[0]-px).astype(int),np.rint(cy+2*t*d[1]-py).astype(int)
  # New hand body: inverse-map every candidate pixel near the hand.
  cand=ndimage.binary_dilation(M,iterations=4)
  cy_,cx_=np.nonzero(cand);sx,sy=refl(cx_,cy_)
  inb=(sx>=0)&(sx<224)&(sy>=0)&(sy<224)
  N=np.zeros_like(M);src_ok=np.zeros(len(cx_),bool);src_ok[inb]=M[sy[inb],sx[inb]]
  N[cy_[src_ok],cx_[src_ok]]=True
  N=ndimage.binary_fill_holes(ndimage.binary_closing(N))
  old=M|outline
  base=cel.copy()
  # Uncover the old hand: fill from the nearest pixel that never belonged to it.
  _,(iy,ix)=ndimage.distance_transform_edt(old,return_indices=True)
  base[old]=cel[iy[old],ix[old]]
  out=base.copy()
  ny,nx=np.nonzero(N);sx,sy=refl(nx,ny);sx=np.clip(sx,0,223);sy=np.clip(sy,0,223)
  good=M[sy,sx]
  out[ny[good],nx[good]]=cel[sy[good],sx[good]]
  if (~good).any():
    _,(jy,jx)=ndimage.distance_transform_edt(~M,return_indices=True)
    out[ny[~good],nx[~good]]=cel[jy[sy[~good],sx[~good]],jx[sy[~good],sx[~good]]]
  # Fresh 1-pixel ink around the new hand, but never over the sleeve cuff
  # (pixels that were opaque non-hand body before stay as the base shows them).
  newring=ndimage.binary_dilation(N,iterations=1)&~N
  wasoutline=newring&(outline|(base[...,3]<128)|~ndimage.binary_dilation(old,iterations=2))
  paint=newring&(dark|(base[...,3]<128)|old)
  out[paint]=np.rint(ink).astype(int)
  out[paint,3]=255
  return out
def colourmask(cel,box,k):
  # Same colour rule as handmask, without picking a single component.
  import colorsys
  x0,y0,x1,y1=box;H=np.zeros(cel.shape[:2],bool)
  for y in range(max(0,y0),min(224,y1)):
    for x in range(max(0,x0),min(224,x1)):
      c=cel[y,x]
      if c[3]<128:continue
      h,s_,v=colorsys.rgb_to_hsv(*(c[:3]/255.));h*=360
      if k in (0,4): ok=(10<=h<=38 and .25<=s_<=.75 and .25<=v<=.85)
      else: ok=(0<=h<=32 or h>=345) and .08<=s_<=.6 and v>=.45
      H[y,x]=ok
  return H
def follow(cel,k,prev_c,area0,prev_m=None):
  cy,cx=prev_c
  H=colourmask(cel,(int(cx)-40,int(cy)-30,int(cx)+40,int(cy)+30),k)
  lab,n=ndimage.label(H);best=None
  for i in range(1,n+1):
    C=lab==i;a=C.sum()
    if a<area0*.45 or a>area0*1.8:continue
    ys,xs=np.nonzero(C);d=np.hypot(ys.mean()-cy,xs.mean()-cx)
    if best is None or d<best[0]:best=(d,C)
  if best is None or best[0]>22:return None
  C=ndimage.binary_fill_holes(ndimage.binary_closing(best[1])|best[1])
  if prev_m is not None and C.sum()>1.2*prev_m.sum():
    # Bled into a skin-toned sleeve: keep only what the last hand shape allows.
    ys,xs=np.nonzero(C);py,px=np.nonzero(prev_m)
    sh=ndimage.shift(prev_m.astype(float),(0,0),order=0)>0
    best_s=None
    for dy in range(-6,7):
      for dx in range(-6,7):
        S=np.roll(np.roll(prev_m,dy,0),dx,1);o=(S&C).sum()
        if best_s is None or o>best_s[0]:best_s=(o,S)
    C=C&ndimage.binary_dilation(best_s[1],iterations=1)
  return C
def repair(path,k):
  m=np.array(Image.open(path).convert('RGBA')).astype(int)
  cel0=m[0:224,0:224].copy();M0=handmask(cel0,BOX[k],k)
  res=m.copy();area0=M0.sum();ys,xs=np.nonzero(M0);prev=(ys.mean(),xs.mean());prevM=M0
  for f in range(12):
    x,y=f%4*224,f//4*224;cel=m[y:y+224,x:x+224].copy()
    M=M0 if f==0 else follow(cel,k,prev,area0,prevM)
    if M is None:raise SystemExit(f'keeper {k} frame {f}: hand not found')
    ys,xs=np.nonzero(M);prev=(ys.mean(),xs.mean());prevM=M
    res[y:y+224,x:x+224]=mirror(cel,M)
  return res

if __name__=='__main__':
  import hashlib,json
  from pathlib import Path
  root=Path(__file__).resolve().parents[1];src=root/'docs/art-source/keeper-gaits';marker=root/'assets/KEEPER-HANDS.json'
  if marker.exists():raise SystemExit('keeper hands already repaired; see assets/KEEPER-HANDS.json')
  record={'repair':'near walking hand reflected across the forearm axis','frames':12,'masters':{}}
  for k in range(8):
    p=src/f'{k:02d}.webp';before=hashlib.sha256(p.read_bytes()).hexdigest()
    Image.fromarray(repair(p,k).astype(np.uint8),'RGBA').save(p,lossless=True,quality=100,method=6)
    record['masters'][f'{k:02d}']={'before':before,'after':hashlib.sha256(p.read_bytes()).hexdigest()}
  marker.write_text(json.dumps(record,indent=1)+'\n')
