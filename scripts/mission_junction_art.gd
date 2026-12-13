class_name MissionJunctionArt
extends RefCounted

## Sills are cropped to their collider. The wharf facade and tide gauge use
## independent two-texel material masters with identical world anchors.
const PATH := "res://assets/m1-junction-materials.png"
const PIER_PATH := "res://assets/m1-pier-house.png"
const RETAINING_EDGES=preload("res://assets/m1-retaining-edges.png")
enum RetainingMaterial { SLATE, COPPER, ROOTS, SERVICE }
const EDGE_CELL := Vector2(32,120)
const LIFT_ROOF := Rect2(0,0,148,40)
const LIFT_DECK := Rect2(0,42,130,16)
const GUIDE := Rect2(0,60,12,42)
const FOOT := Rect2(14,60,22,11)
const BRACE := Rect2(38,60,28,22)
const CLAMP := Rect2(68,60,15,18)
const BRACE_RIGHT := Rect2(86,60,28,22)
const SILL_WIDTH := 36
const SILL_Y := 106
const CABLE_DARK := Color("273239")
const CABLE_LIGHT := Color("89988b")
const PIER_WALL := Rect2(0,0,400,230)
const CANAL_POST := Rect2(407,0,38,88)

static func piece(v,source: Rect2,p: Vector2) -> void:
	v.draw_texture_rect(RunnerSourcePixels.render_cell(PATH,Rect2i(source)),Rect2(p.round(),source.size),false)

static var wharf_sheet: Texture2D

static func pier_piece(v,source: Rect2,p: Vector2,tint: Color=Color.WHITE) -> void:
	if wharf_sheet==null:wharf_sheet=load(PIER_PATH)
	v.draw_texture_rect_region(wharf_sheet,Rect2(p.round(),source.size),Rect2(source.position*2.,source.size*2.),tint,false,true)

static func draw_pier_wall(v,p: Vector2) -> void:
	pier_piece(v,PIER_WALL,p,Color("d3d8ed"))

static func draw_canal_post(v,foot: Vector2) -> void:
	pier_piece(v,CANAL_POST,foot-Vector2(floorf(CANAL_POST.size.x*.5),CANAL_POST.size.y))

const CANAL_PATH := "res://assets/m1-canal-lining.png"
const LINING := Rect2(0,0,528,176)
const WATERLINE := Rect2(0,176,528,40)
static var canal_sheet: Texture2D

## Two source texels per world unit. Clip the end tiles to the visible
## interval so the pattern stays attached to the wall when the camera moves.
static func canal_span(v, source: Rect2, start: float, end: float, y: float, origin: float) -> void:
	if end<=start:return
	if canal_sheet==null:canal_sheet=load(CANAL_PATH)
	var width:=source.size.x*.5
	var tile:=origin+floorf((start-origin)/width)*width
	while tile<end:
		var left:=maxf(start,tile)
		var right:=minf(tile+width,end)
		var pos: Vector2=v.at(Vector2(left,y))
		var end_x: float=v.at(Vector2(right,y)).x
		var sample:=Rect2(source.position+Vector2((left-tile)*2.,0.),Vector2((right-left)*2.,source.size.y))
		v.draw_texture_rect_region(canal_sheet,Rect2(pos,Vector2(end_x-pos.x,source.size.y*.5)),sample,Color.WHITE,false,true)
		tile+=width

static func draw_retaining_edge(v,p: Vector2,size: Vector2,material: int) -> void:
	if p.x+size.x<0. or p.x>v.scene_w or size.y<=0.:return
	var width:=minf(EDGE_CELL.x,size.x)
	var crop_left:=roundf((EDGE_CELL.x-width)*.5)
	var head:=minf(EDGE_CELL.y,size.y)
	var art:=Vector2(EDGE_CELL.x*material+crop_left,0.)
	v.draw_texture_rect_region(RETAINING_EDGES,Rect2(p,Vector2(width,head)),
		Rect2(art*2.,Vector2(width,head)*2.),Color.WHITE,false,true)
	for y in range(int(EDGE_CELL.y),ceili(size.y),64):
		var height:=minf(size.y-y,64.)
		v.draw_texture_rect_region(RETAINING_EDGES,Rect2(p+Vector2(0,y),Vector2(width,height)),
			Rect2((art+Vector2(0,28))*2.,Vector2(width,height)*2.),Color.WHITE,false,true)

static func upright(v,p: Vector2,height: int) -> void:
	for dy in range(0,height,int(GUIDE.size.y)):
		var length := mini(int(GUIDE.size.y),height-dy)
		piece(v,Rect2(GUIDE.position,Vector2(GUIDE.size.x,length)),p+Vector2(0,dy))
	piece(v,FOOT,p+Vector2(-5,height-FOOT.size.y))

static func draw_lift(v,deck: Rect2,canopy: Rect2,at_stop: bool) -> void:
	var header: Vector2=v.at(canopy.position)
	var platform: Vector2=v.at(deck.position)
	for x in [0.,canopy.size.x-GUIDE.size.x]:
		var track_x: float=canopy.position.x+x+GUIDE.size.x*.5
		var base: float=v.world.floor_at(track_x)
		upright(v,header+Vector2(x,0),roundi(base-canopy.position.y))
	for x in [10.,deck.size.x-13.]:
		var cable := Vector2(platform.x+x,header.y+8.)
		var length := platform.y-cable.y
		v.draw_rect(Rect2(cable,Vector2(3.,length)),CABLE_DARK)
		v.draw_rect(Rect2(cable,Vector2(1.,length)),CABLE_LIGHT)
	piece(v,LIFT_ROOF,header)
	piece(v,LIFT_DECK,platform)
	var housing := header+Vector2(72,30)
	v.draw_rect(Rect2(housing,Vector2(5,2)),Color("ddcf8a") if at_stop else Color("84b39e"))

static func draw_steel_deck(v,deck: Rect2,support_y: float=INF,lookout:=false) -> void:
	var surface: Vector2=v.at(deck.position)
	var width := roundi(deck.size.x)
	var height := roundi(deck.size.y)
	for x in [12.,deck.size.x-24.]:
		var support: float=support_y if is_finite(support_y) else v.world.floor_at(deck.position.x+x+GUIDE.size.x*.5)
		if not CampaignGround.has_floor(support): continue
		var length := roundi(support-deck.end.y)
		if length<12: continue
		upright(v,surface+Vector2(x,height),length)
		if length>=BRACE.size.y:
			var right: bool=x>width*.5
			piece(v,BRACE_RIGHT if right else BRACE,surface+Vector2(x-20. if right else x+4.,height-1))
	if lookout:
		M1FieldPropArt.roof(v,surface,width)
		return
	if height>18:
		v.draw_rect(Rect2(surface+Vector2(0,18),Vector2(width,height-18)),CABLE_DARK)
	for x in range(0,width,SILL_WIDTH):
		var span := mini(SILL_WIDTH,width-x)
		var version := int(x/float(SILL_WIDTH))%3
		piece(v,Rect2(SILL_WIDTH*version,SILL_Y,span,mini(height,18)),surface+Vector2(x,0))
	for x in [0.,deck.size.x-CLAMP.size.x]:
		# Clamps sit below a continuous lit edge, exactly at the landing surface.
		piece(v,Rect2(CLAMP.position+Vector2(0,1),Vector2(CLAMP.size.x,mini(height,18)-1)),surface+Vector2(x,1))
