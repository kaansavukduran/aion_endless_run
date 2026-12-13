class_name CampaignTimberArt
extends RefCounted

## Two-texel material masters share the exact physical landing and foot anchors.
const ATLAS_PATH := "res://assets/campaign-timber.png"
const COLLAR=Rect2(144,0,8,24)
const RIGHT_COLLAR=Rect2(0,0,8,24)
const POST=Rect2(152,0,12,32)
const FOOT=Rect2(164,0,20,8)
const BRACE=Rect2(48,32,32,32)
const BRACE_RIGHT=Rect2(80,32,32,32)

static var timber_sheet: Texture2D

static func piece(v,source: Rect2,position: Vector2,clip: Vector2=Vector2.ZERO) -> void:
	if timber_sheet==null:timber_sheet=load(ATLAS_PATH)
	var size:=source.size if clip==Vector2.ZERO else clip
	v.draw_texture_rect_region(timber_sheet,Rect2(position.round(),size),Rect2(source.position*2.,size*2.),Color.WHITE,false,true)

static func crate(v,position: Vector2) -> void:
	M1FieldPropArt.draw(v,v.at(position),1)

static func walkway(v,surface: Rect2) -> void:
	var p: Vector2=v.at(surface.position)
	var width: int=roundi(surface.size.x)
	# Posts are scenery, not new blockers. A pit has no ground to stand on.
	# Long route bridges receive spaced supports; narrow stepping stones over
	# gaps keep their beam without a floating foot in the empty pit.
	var supports: Array[float]=[14.,surface.size.x-26.]
	for x in range(158,width-50,144):supports.append(float(x))
	for dx in supports:
		var floor_y: float=v.world.floor_at(surface.position.x+dx+6.)
		if not CampaignGround.has_floor(floor_y):continue
		var height: int=roundi(floor_y-surface.position.y)
		if height<=24:continue
		var base: Vector2=p+Vector2(dx,height)
		for y in range(16,height-6,32):
			var length: int=mini(32,height-6-y)
			piece(v,POST,p+Vector2(dx,y),Vector2(12,length))
		piece(v,FOOT,base-Vector2(4,8))
		if height>=48:
			if dx+32.<width:piece(v,BRACE,p+Vector2(dx+3,19))
			elif dx>=23.:piece(v,BRACE_RIGHT,p+Vector2(dx-23,19))
	# Cap row begins at precisely the physical one-way landing Y. End pieces
	# are cropped, never rescaled, so short/long ledges share pixel density.
	if v.world.section in ["quay","relay","causeway"]:
		for x in range(0,width,128):
			var length:=mini(128,width-x)
			v.draw_texture_rect_region(CampaignProjectileArt.FIELD_ATLAS,Rect2(p+Vector2(x,0),Vector2(length,24)),
				Rect2(0,96,length*3,72),Color.WHITE,false,true)
		landing_edge(v,p,width)
		return
	for x in range(0,width,32):
		var length: int=mini(32,width-x)
		var variant: int=posmod(int(surface.position.x/32.)+int(x/32.),3)
		piece(v,Rect2(48+variant*32,0,32,24),p+Vector2(x,0),Vector2(length,24))
	piece(v,COLLAR,p)
	piece(v,RIGHT_COLLAR,p+Vector2(width-8,0))
	landing_edge(v,p,width)

# A thin worn rim ties landing height to the collision surface on both timbers.
static func landing_edge(v,p: Vector2,width: int) -> void:
	if width<12:return
	v.draw_rect(Rect2(p+Vector2(3.,0.),Vector2(width-6,1.)),Color("ffdb92bb"))
	for x in range(6,width-6,32):
		v.draw_rect(Rect2(p+Vector2(x,1.),Vector2(mini(10,width-x-4),1)),Color("ffebaa88"))
