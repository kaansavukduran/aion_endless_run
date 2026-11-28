"""Twelve original, individually posed Mission 1 hive defeat pixel-art cels.

Only project-owned design reference/colors are used. No bitmap warping, copied
animation cells, whole-sprite rotation, blur, external assets or random noise.
The hive's gold rope coils, steel belts, cyan optic, honeycomb hatch, copper side
cages and three wooden rotor blades are retained through a mechanical collapse.
"""
from pathlib import Path
from math import sqrt
import json,hashlib
from PIL import Image,ImageDraw
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'assets';REVIEW=ROOT/'build/m1-hive-defeat-review'
CELL=(160,192);PIVOT=(80,176)
P={
 'ink':'#241c1d','deep':'#493021','brown_d':'#5b351d','brown':'#8a5123','wood':'#b67835','wood_l':'#d99c4a','wood_h':'#f0bd70',
 'gold_d':'#8c4b0d','gold':'#bf7418','gold_m':'#df9725','gold_l':'#f4bd43','gold_h':'#ffe18a',
 'metal_d':'#302e32','metal':'#514b48','metal_l':'#797166','metal_h':'#a49b82',
 'copper_d':'#68452b','copper':'#a2763b','copper_l':'#d9ad58','copper_h':'#f7d98b',
 'glass_d':'#174c50','glass':'#2c9290','glass_l':'#75cdbb','glass_h':'#c7f1d9','honey':'#d37d0c','honey_l':'#f6bb22','crack':'#4b2a17'
}
def c(name):return P.get(name,name)
def rect(d,b,col):d.rectangle(tuple(round(x) for x in b),fill=c(col))
def line(d,p,col,w=1):d.line([tuple(round(x) for x in q) for q in p],fill=c(col),width=w)
def poly(d,p,col):d.polygon([tuple(round(x) for x in q) for q in p],fill=c(col))
def ellipse(d,b,col,outline=None,w=1):d.ellipse(tuple(round(x) for x in b),fill=c(col),outline=c(outline) if outline else None,width=w)
def point(d,x,y,col):rect(d,(x,y,x,y),col)
def bolt(d,x,y,small=False):
 if small:rect(d,(x,y,x+1,y+1),'metal_d');point(d,x,y,'copper_l');return
 rect(d,(x-1,y-1,x+2,y+2),'metal_d');rect(d,(x-1,y-1,x+1,y+1),'copper');point(d,x-1,y-1,'copper_h');point(d,x+1,y+1,'copper_d')

def rope_coil(d,cx,y,rx,ry,phase,layer):
 ellipse(d,(cx-rx,y-ry,cx+rx,y+ry),'ink')
 for dy in range(-ry+1,ry):
  span=max(0,round((rx-1)*sqrt(max(0.,1.-(dy/max(1,ry-1))**2))))
  shade='gold_l' if dy<-ry*.45 else ('gold_m' if dy<0 else ('gold' if dy<ry*.55 else 'gold_d'))
  rect(d,(cx-span,y+dy,cx+span,y+dy),shade)
 # Deliberately placed rope ribs: repeated strands, not image noise.
 for x in range(cx-rx+5,cx+rx-3,5):
  curvature=sqrt(max(0.,1.-((x-cx)/max(1,rx))**2))
  low=y+round(ry*curvature*.65);high=y-round(ry*curvature*.6)
  line(d,[(x,high),(x-1,high+2),(x,low)],'gold_d')
  line(d,[(x+1,high+1),(x+2,high+3),(x+1,low-1)],'gold_h' if x<cx else 'gold_l')
  if low-high>6:point(d,x+1,high+4,'gold_m')
 line(d,[(cx-rx+5,y-ry+3),(cx-rx//3,y-ry+1),(cx+rx//3,y-ry+2)],'gold_h')
 if phase>=4 and layer in [1,2,3]:
  x=cx+7+(layer%2)*2
  line(d,[(x,y-ry+1),(x-3,y-2),(x+1,y+2),(x-2,y+ry-1)],'crack',2)
  if phase>=6:line(d,[(x+1,y-2),(x+4,y),(x+1,y+3)],'gold_h')

def band(d,cx,y,rx,ry,cracked=False,lean=0):
 pts=[(cx-rx,y-ry),(cx-rx+4,y-ry-2),(cx+rx-4,y-ry+lean-2),(cx+rx,y-ry+lean),(cx+rx,y+ry+lean),(cx+rx-4,y+ry+lean+2),(cx-rx+4,y+ry+2),(cx-rx,y+ry)]
 poly(d,pts,'ink');poly(d,[(x+(-1 if x>cx else 1),yy+(-1 if yy>y else 1)) for x,yy in pts],'metal')
 line(d,[(cx-rx+4,y-ry),(cx+rx-4,y-ry+lean)],'metal_l')
 line(d,[(cx-rx+3,y+ry),(cx+rx-3,y+ry+lean)],'metal_d')
 for x in [cx-rx+6,cx-rx//2,cx+rx//2,cx+rx-6]:bolt(d,x,y+(lean if x>cx else 0),True)
 if cracked:
  line(d,[(cx+5,y-ry-1),(cx+1,y),(cx+5,y+ry+1)],'ink',2);point(d,cx+5,y-ry,'metal_h')

def basket(d,cx,cy,phase,side):
 ry=10 if phase<6 else 9
 ellipse(d,(cx-9,cy-ry,cx+9,cy+ry),'ink');ellipse(d,(cx-7,cy-ry+2,cx+7,cy+ry-2),'gold_d')
 ellipse(d,(cx-6,cy-ry+3,cx+6,cy+ry-3),'brown_d');line(d,[(cx-7,cy),(cx+7,cy)],'copper_l',2)
 line(d,[(cx,cy-ry+2),(cx,cy+ry-2)],'copper_l',2);line(d,[(cx-5,cy-7),(cx-3,cy-2),(cx-3,cy+5)],'copper')
 if phase>=5 and side==1:line(d,[(cx+4,cy-8),(cx+6,cy-2),(cx+4,cy+7)],'ink',2)
 bolt(d,cx,cy,True)

def optic(d,cx,cy,phase,flatten=False):
 rx,ry=(10,7) if flatten else (10,11)
 ellipse(d,(cx-rx-2,cy-ry-2,cx+rx+2,cy+ry+2),'ink')
 ellipse(d,(cx-rx-1,cy-ry-1,cx+rx+1,cy+ry+1),'copper_l')
 ellipse(d,(cx-rx,cy-ry,cx+rx,cy+ry),'copper_d')
 ellipse(d,(cx-rx+2,cy-ry+2,cx+rx-2,cy+ry-2),'glass_d')
 if phase<10:
  ellipse(d,(cx-rx+4,cy-ry+3,cx+rx-3,cy+ry-3),'glass' if phase<7 else 'glass_d')
  line(d,[(cx-4,cy-ry+4),(cx-5,cy-2),(cx-4,cy+3)],'glass_l' if phase<6 else 'glass')
  rect(d,(cx-3,cy-ry+4,cx-1,cy-ry+6),'glass_h' if phase<4 else 'glass_l')
 else:line(d,[(cx-5,cy-2),(cx-3,cy-3),(cx-1,cy-2)],'glass');point(d,cx-4,cy-2,'glass_l')
 if phase>=5:line(d,[(cx+3,cy-ry+2),(cx,cy),(cx+4,cy+ry-2)],'metal_d')
 bolt(d,cx-rx-1,cy,True);bolt(d,cx+rx-1,cy,True)

def hexcell(d,cx,cy,size,lit=True):
 pts=[(cx-size,cy),(cx-size//2,cy-size),(cx+size//2,cy-size),(cx+size,cy),(cx+size//2,cy+size),(cx-size//2,cy+size)]
 poly(d,pts,'honey' if lit else 'gold_d');line(d,pts+[pts[0]],'honey_l' if lit else 'brown',1)

def hatch(d,cx,cy,phase,flat=False):
 if flat:
  pts=[(cx-16,cy-5),(cx-10,cy-9),(cx+12,cy-6),(cx+17,cy+1),(cx+9,cy+5),(cx-11,cy+4)]
 else:pts=[(cx-15,cy-6),(cx-9,cy-14),(cx+10,cy-14),(cx+16,cy-6),(cx+13,cy+8),(cx+7,cy+13),(cx-10,cy+10),(cx-17,cy+1)]
 poly(d,pts,'ink');inner=[(cx+(x-cx)*.86,cy+(y-cy)*.83) for x,y in pts];poly(d,inner,'metal');line(d,[(pts[0][0]+2,pts[0][1]),(pts[1][0]+2,pts[1][1]+2),(pts[2][0]-2,pts[2][1]+2)],'copper_l')
 if flat:
  for x,y,s in [(cx-7,cy-1,3),(cx,cy-3,3),(cx+7,cy,3)]:hexcell(d,x,y,s,phase<9)
 else:
  for x,y in [(cx-6,cy-4),(cx+3,cy-4),(cx-11,cy+4),(cx-2,cy+4),(cx+7,cy+4)]:hexcell(d,x,y,4,phase<6)
 if phase>=5:line(d,[(cx+5,cy-10 if not flat else cy-5),(cx+1,cy-2),(cx+8,cy+6 if not flat else cy+2)],'ink',2)
 if phase>=7:
  poly(d,[(cx-12,cy+1),(cx-7,cy),(cx-4,cy+3),(cx-9,cy+4)] if flat else [(cx-12,cy+4),(cx-7,cy+2),(cx-4,cy+7),(cx-9,cy+9)],'deep')

BLADES=[
 [[(74,73),(29,70),(22,77),(27,82),(73,80)],[(85,73),(130,72),(138,77),(133,83),(84,80)],[(82,72),(89,52),(104,45),(110,50),(92,76)]],
 [[(74,74),(26,73),(20,80),(29,85),(75,81)],[(85,75),(129,76),(137,82),(130,86),(84,81)],[(81,73),(90,53),(105,47),(112,53),(92,78)]],
 [[(75,77),(29,80),(21,87),(32,90),(76,82)],[(84,76),(127,72),(138,78),(134,84),(86,82)],[(80,73),(88,57),(102,52),(110,58),(91,79)]],
 [[(75,79),(32,85),(23,93),(34,96),(77,84)],[(85,77),(125,77),(136,83),(130,88),(85,84)],[(81,77),(88,61),(101,56),(109,63),(91,82)]],
 [[(75,79),(34,88),(27,96),(36,99),(77,85)],[(86,79),(116,80),(123,88),(118,92),(85,86)],[(82,78),(89,62),(103,60),(107,67),(92,85)]],
 [[(75,82),(43,93),(35,100),(47,103),(78,88)],[(87,82),(105,84),(112,92),(107,96),(85,89)],[(82,82),(86,68),(98,65),(103,72),(92,89)]],
 [[(75,87),(50,97),(42,105),(54,108),(78,94)],[(85,87),(100,89),(107,96),(102,100),(85,94)],[(82,87),(85,76),(94,72),(99,78),(91,94)]],
 [[(75,92),(57,101),(50,110),(62,112),(78,99)],[(85,92),(98,95),(103,103),(96,106),(84,100)],[(82,92),(85,82),(93,80),(96,86),(90,99)]]
]
def wood_blade(d,pts,broken=False):
 poly(d,pts,'ink');cx=sum(x for x,y in pts)/len(pts);cy=sum(y for x,y in pts)/len(pts)
 inner=[(x+(1 if x<cx else -1),y+(1 if y<cy else -1)) for x,y in pts];poly(d,inner,'wood')
 line(d,[inner[1],inner[2],inner[3]],'wood_l');line(d,[inner[0],inner[1]],'brown_d')
 # Grain grooves follow the particular authored blade, not a rotated bitmap.
 line(d,[(inner[0][0]+(cx-inner[0][0])*.2,inner[0][1]+(cy-inner[0][1])*.4),(cx,cy),(inner[2][0]+(cx-inner[2][0])*.15,inner[2][1])],'brown')
 for x,y in [inner[1],inner[2]]:bolt(d,round(x+(cx-x)*.16),round(y+(cy-y)*.2),True)
 if broken:line(d,[(inner[-1][0],inner[-1][1]),(cx+2,cy+1),(cx-1,cy+3)],'deep')

def rotor(d,phase):
 if phase<8:
  dy=[0,1,2,3,4,6,8,10][phase]
  rect(d,(75,75+dy,85,96+dy),'ink');rect(d,(77,77+dy,83,95+dy),'copper');line(d,[(78,78+dy),(78,92+dy)],'copper_h');ellipse(d,(69,89+dy,91,99+dy),'metal_d');line(d,[(72,91+dy),(89,91+dy)],'metal_h')
  for n,pts in enumerate(BLADES[phase]):wood_blade(d,pts,phase>=4 and n==1)
  ellipse(d,(70,67+dy,90,84+dy),'ink');ellipse(d,(72,68+dy,88,81+dy),'copper');ellipse(d,(74,68+dy,86,76+dy),'gold_l');line(d,[(75,70+dy),(79,68+dy),(83,69+dy)],'gold_h');rect(d,(75,80+dy,85,84+dy),'copper_d')
  if phase in [2,3]:line(d,[(88,88+dy),(91,92+dy)],'metal_h');point(d,90,91+dy,'gold_l')
  if phase>=5:
   shard=[(124,96+phase),(139,103+phase),(135,109+phase),(123,105+phase)];wood_blade(d,shard,True)
  if phase>=6:wood_blade(d,[(22,108+phase),(41,111+phase),(43,117+phase),(21,114+phase)],True)

def airborne(phase):
 im=Image.new('RGBA',CELL);d=ImageDraw.Draw(im);dy=[0,0,1,2,3,5,7,9][phase]
 basket(d,34,137+dy,phase,-1);basket(d,126,137+dy,phase,1)
 for layer,(y,rx,ry) in enumerate([(97,27,7),(108,35,8),(120,41,9),(136,43,10),(151,37,10),(164,28,9)]):
  cx=80+([0,0,0,0,0,1,-1,1][phase] if layer>2 else 0)
  rope_coil(d,cx,y+dy,rx+(2 if phase>=6 and layer==3 else 0),ry,phase,layer)
 band(d,80,126+dy,43,4,phase>=4,1 if phase>=6 else 0);band(d,80,158+dy,34,4,phase>=5,-1 if phase>=6 else 0)
 optic(d,80,135+dy,phase);hatch(d,80+max(0,phase-5),161+dy,phase)
 rotor(d,phase)
 if phase>=4:
  # Separate golden coil and metal fragments are actual broken material.
  poly(d,[(50,165+dy),(55,168+dy),(53,174+dy),(49,170+dy)],'gold_d');line(d,[(50,166+dy),(53,168+dy)],'gold_h')
 if phase>=6:poly(d,[(110,171+dy),(114,169+dy),(117,174+dy),(113,177+dy)],'metal');point(d,113,171+dy,'metal_h')
 return im,{'optic':[80,135+dy],'phase':'stutter' if phase<4 else 'fractured_fall','ground_contact':False}

def floor_fragment(d,pts,col='wood'):
 poly(d,pts,'ink');inner=[(x,y-1 if y>=175 else y+1) for x,y in pts];poly(d,inner,col);line(d,[pts[0],pts[1]],'wood_l' if col=='wood' else 'metal_l')

def grounded(phase):
 im=Image.new('RGBA',CELL);d=ImageDraw.Draw(im);k=phase-8
 # No explosion, fire or honey attack. Fractured materials stop on y=176.
 floor_fragment(d,[(17,172),(36,166),(55,171),(60,175),(19,175)],'wood')
 floor_fragment(d,[(99,170),(126,165),(143,171),(141,175),(103,175)],'wood')
 poly(d,[(43,168),(51,164),(69,165),(82,169),(99,165),(116,169),(119,175),(42,175)],'deep')
 if phase==8:
  for layer,(cy,rx,ry) in enumerate([(118,26,6),(127,36,7),(138,44,8),(150,49,9),(164,43,10)]):rope_coil(d,80,cy,rx,ry,phase,layer)
  band(d,80,141,47,4,True);band(d,80,166,42,4,True)
  basket(d,29,159,phase,-1);basket(d,131,159,phase,1)
  wood_blade(d,[(67,112),(38,117),(30,123),(39,128),(74,121)],True);wood_blade(d,[(86,113),(118,116),(126,123),(119,128),(84,122)],True)
  ellipse(d,(71,105,90,121),'ink');ellipse(d,(73,107,88,118),'copper');point(d,77,108,'copper_h')
  optic(d,79,148,phase);hatch(d,87,168,phase,True)
 elif phase==9:
  for layer,(cy,rx,ry) in enumerate([(120,23,6),(130,33,7),(141,40,8),(154,46,8),(166,40,9)]):rope_coil(d,78,cy,rx,ry,phase,layer)
  band(d,78,144,43,4,True,-2);band(d,78,168,39,4,True)
  basket(d,28,164,phase,-1);basket(d,131,165,phase,1)
  wood_blade(d,[(68,116),(43,124),(34,131),(42,136),(75,126)],True)
  ellipse(d,(65,112,83,127),'ink');ellipse(d,(67,114,81,124),'copper');point(d,70,115,'copper_h')
  optic(d,77,151,phase,True);hatch(d,91,168,phase,True)
 elif phase==10:
  for layer,(cy,rx,ry) in enumerate([(143,25,6),(152,37,7),(164,46,10)]):rope_coil(d,79,cy,rx,ry,phase,layer)
  band(d,79,155,41,4,True,1);band(d,79,168,43,4,True)
  basket(d,30,166,phase,-1);basket(d,129,166,phase,1)
  wood_blade(d,[(60,140),(39,150),(29,157),(38,161),(67,151)],True)
  ellipse(d,(49,144,67,157),'ink');ellipse(d,(51,146,65,154),'copper_d');line(d,[(52,147),(60,147)],'copper_l')
  optic(d,76,153,phase,True);hatch(d,98,169,phase,True)
 else:
  # Final low wreck: recognisable coils, broken bands, dim lens and hatch remain.
  rope_coil(d,78,151,24,6,phase,1);rope_coil(d,78,160,35,7,phase,2);rope_coil(d,78,168,43,7,phase,3)
  band(d,78,160,39,4,True,1);band(d,78,170,42,3,True)
  basket(d,29,166,phase,-1);basket(d,128,166,phase,1)
  wood_blade(d,[(51,151),(34,159),(24,165),(34,169),(59,160)],True)
  ellipse(d,(43,157,62,171),'ink');ellipse(d,(45,159,60,168),'copper_d');line(d,[(47,160),(55,160)],'copper_l')
  optic(d,76,155,phase,True);hatch(d,99,170,phase,True)
 # Coils/fragments make a connected, fixed floor contact without a baked shadow.
 poly(d,[(48,172),(60,170),(69,173),(81,172),(95,173),(107,171),(116,174),(116,175),(48,175)],'gold_d')
 line(d,[(50,173),(58,172),(66,174)],'gold_l');line(d,[(89,174),(99,173),(106,174)],'gold')
 for x,y in [(38,173),(122,173),(69,173)]:bolt(d,x,y,True)
 return im,{'optic':[79,148] if phase==8 else ([77,151] if phase==9 else [76,153] if phase==10 else [76,155]),'phase':['impact','secondary_collapse','settle','wreck'][k],'ground_contact':True}

def main_body_bounds(image):
 """Actual connected hull; detached wooden shards are not a collision floor."""
 width,height=image.size;alpha=image.getchannel('A').tobytes();seen=bytearray(width*height);best=[]
 for start in range(width*height):
  if seen[start] or alpha[start]<192:continue
  queue=[start];seen[start]=1;cursor=0
  while cursor<len(queue):
   current=queue[cursor];cursor+=1;x=current%width;y=current//width
   for dy in [-1,0,1]:
    for dx in [-1,0,1]:
     nx,ny=x+dx,y+dy
     if nx<0 or ny<0 or nx>=width or ny>=height:continue
     index=ny*width+nx
     if not seen[index] and alpha[index]>=192:seen[index]=1;queue.append(index)
  if len(queue)>len(best):best=queue
 xs=[i%width for i in best];ys=[i//width for i in best]
 return [min(xs),min(ys),max(xs)+1,max(ys)+1]

def main():
 REVIEW.mkdir(exist_ok=True,parents=True)
 sheet=Image.new('RGBA',(CELL[0]*4,CELL[1]*3));frames=[];hashes=set();dur=[.07,.07,.09,.09,.075,.075,.075,.075,.07,.08,.09,.14]
 contact=Image.new('RGBA',(CELL[0]*4,CELL[1]*3),(34,28,37,255));draw=ImageDraw.Draw(contact)
 for index in range(12):
  image,info=airborne(index) if index<8 else grounded(index)
  bbox=image.getbbox();assert bbox and bbox[0]>0 and bbox[1]>0 and bbox[2]<CELL[0] and bbox[3]<CELL[1],(index,bbox)
  if index>=8:assert bbox[3]==PIVOT[1],(index,'wrong ground support',bbox)
  digest=hashlib.sha256(image.tobytes()).hexdigest();assert digest not in hashes;hashes.add(digest)
  col,row=index%4,index//4;sheet.alpha_composite(image,(col*CELL[0],row*CELL[1]));contact.alpha_composite(image,(col*CELL[0],row*CELL[1]));draw.line((col*CELL[0],row*CELL[1]+176,(col+1)*CELL[0]-1,row*CELL[1]+176),fill=(117,103,91,255));draw.text((col*CELL[0]+5,row*CELL[1]+5),str(index)+' '+info['phase'],fill=(236,221,191,255))
  body=main_body_bounds(image)
  frames.append({'index':index,'rect':[col*CELL[0],row*CELL[1],*CELL],'bounds':list(bbox),'body_bounds':body,'support_local':body[3]-PIVOT[1],'pivot':list(PIVOT),'duration':dur[index],'loop':False,'sha256_rgba':digest,**info})
 path=OUT/'m1-hive-defeat.png';sheet.save(path,optimize=True)
 old=json.loads((OUT/'MISSION1-HIVE-PROVENANCE.json').read_text())
 meta={'version':1,'path':'assets/m1-hive-defeat.png','sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'source':'packaging/draw_m1_hive_defeat.py','source_status':'Twelve original project-local hand-authored integer-pixel drawings. Existing hive design reference preserved; old source PNG is unchanged. No external artwork and no copied/rotated/resampled filler cels.','canonical_reference':{'path':old['path'],'sha256':old['sha256'],'first_visible_height_world':old['frames'][0]['rect'][3]*old['scale'],'first_foot_below_actor_world':(old['frames'][0]['rect'][3]-old['frames'][0]['pivot'][1])*old['scale'],'optic_from_floor_world':[.07886289445,-40.5245647443]},'grid':[4,3],'cell':list(CELL),'pivot':list(PIVOT),'scale':1.,'frames':frames,'distinct_cels':len(hashes),'palette':P,'playback':{'stutter':[0,1,2,3],'stutter_seconds':.32,'fall':[4,5,6,7],'fall_nominal_seconds':.30,'hold_frame_until_real_ground_contact':7,'contact':[8,9,10,11],'contact_seconds':.38,'terminal_hold':11,'reduced_motion_air':4,'reduced_motion_ground':11,'note':'Actual swept floor/pit physics select contact phase; these are visual-only timing recommendations, not a timer substitute for collision.'},'hitbox':'Art only. No damage, explosion, bomb, collision or actor transform is introduced by the atlas.'}
 (OUT/'m1-hive-defeat-PROVENANCE.json').write_text(json.dumps(meta,indent=2)+'\n')
 contact.save(REVIEW/'contact-game-scale.png');contact.resize((contact.width*2,contact.height*2),Image.Resampling.NEAREST).save(REVIEW/'contact-2x.png')
 print(json.dumps({'distinct_cels':len(hashes),'png_bytes':path.stat().st_size,'frame0_bounds':frames[0]['bounds'],'grounded_bounds':[f['bounds'] for f in frames[8:]],'pivot':list(PIVOT),'scale':1.}))
if __name__=='__main__':main()
