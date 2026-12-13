class_name CampaignEnvironmentView
extends RefCounted
# The paintings have independent compositions. The two bookends also have tall
# original paintings, where the lighthouse and roots are visible in a narrow crop.
const PANORAMA_FOCUS := {
	"shore":.61, "quay":.69, "fork_one":.67, "canopy":.27, "fork_two":.48,
	"causeway":.72, "water":.46, "terrace":.54, "roots":.52, "relay":.53, "arena":.50,
}
const TALL_PAINTINGS := ["shore", "water", "terrace", "roots", "arena"]
const PANORAMA_RATE := .065
const OVERHANG_RATE := .155
const OVERHANG_PATH := "res://assets/m1-panorama-overhangs.png"
const OVERHANG_CELL := Vector2(768,304)
const OVERHANG_SLOT := {"shore":0,"quay":2,"fork_one":2,"canopy":1,
	"fork_two":1,"causeway":0,"water":2,"terrace":1,"roots":3,"arena":3}

const FOAM := Rect2(0,0,256,80)
const LEAVES := Rect2(256,0,164,224)
const LANTERN_POOL := Rect2(420,0,512,250)
static var _cues: Texture2D
static var _overhangs: Texture2D
static var _panorama_key := ""
static var _panorama: Texture2D

static func panorama_path(section: String, portrait: bool) -> String:
	var key:=section if PANORAMA_FOCUS.has(section) else "shore"
	if portrait and key in TALL_PAINTINGS:key+="-portrait"
	return "res://assets/m1-panorama-%s.png" % key

static func prepare_panorama(section: String, portrait: bool = false) -> void:
	var path:=panorama_path(section,portrait)
	if path==_panorama_key:return
	_panorama_key=path
	_panorama=load(path) as Texture2D

static func layer_x(width: float,viewport_width: float,focus: float,camera_x: float,camera_range: float,rate: float) -> float:
	var margin:=maxf(0.,width-viewport_width)
	var speed:=minf(rate,margin/maxf(camera_range,1.))
	var travel:=minf(camera_range*speed,margin)
	var start:=clampf(width*focus-viewport_width*.5-travel*.5,0.,margin-travel)
	return -roundf(start+clampf(camera_x,0.,camera_range)*speed)

static func panorama_rect(source: Vector2,viewport: Vector2,focus: float,camera_x: float=0.,camera_range: float=0.,moving: bool=true) -> Rect2:
	var bleed:=maxf(viewport.x*.07,minf(viewport.x*.15,camera_range*PANORAMA_RATE))
	var scale:=maxf((viewport.x+bleed)/source.x,viewport.y/source.y)
	var size:=(source*scale).ceil()
	var x:=layer_x(size.x,viewport.x,focus,camera_x,camera_range,PANORAMA_RATE if moving else 0.)
	return Rect2(Vector2(x,roundf((viewport.y-size.y)*.53)),size)

static func overhang_rect(viewport: Vector2,camera_x: float,camera_range: float,moving: bool=true) -> Rect2:
	var width:=ceilf(viewport.x*1.28)
	var x:=layer_x(width,viewport.x,.52,camera_x,camera_range,OVERHANG_RATE if moving else 0.)
	return Rect2(x,-6.,width,minf(width*.5,viewport.y*.46))

# One naturally sized bough frames the view. It keeps its drawn proportions
# on ultrawide displays and remains attached to its side when the camera moves.
static func overhang_art_rect(viewport: Vector2, camera_x: float, distance: float, moving: bool, right: bool) -> Rect2:
	var band:=overhang_rect(viewport,camera_x,distance,moving)
	var scale:=minf(1.,band.size.x*.67/OVERHANG_CELL.x)
	var size:=(OVERHANG_CELL*scale).round()
	var x:=band.end.x-size.x if right else band.position.x
	return Rect2(roundf(x),roundf(-size.y*.25),size.x,size.y)

static var junction_mist: GradientTexture2D

static func separate_junction_decks(v) -> void:
	if junction_mist==null:
		var haze:=Gradient.new()
		haze.offsets=PackedFloat32Array([0.,.42,.66,1.])
		haze.colors=PackedColorArray([Color("43526700"),Color("43526754"),Color("43526754"),Color("43526700")])
		junction_mist=GradientTexture2D.new()
		junction_mist.width=2
		junction_mist.height=64
		junction_mist.fill_to=Vector2(0.,1.)
		junction_mist.gradient=haze
	var roof_y: float=v.at(Vector2(0.,CampaignRoutes.UPPER_FLOOR)).y-v.camera_y
	var rect:=Rect2(0.,roundf(roof_y)-135.,v.scene_w,495.)
	var clipped:=rect.intersection(Rect2(0.,0.,v.scene_w,v.scene_h))
	if clipped.has_area():
		var source:=Rect2((clipped.position-rect.position)/rect.size,clipped.size/rect.size)
		var pixels:=junction_mist.get_size()
		var opacity:=1. if v.scene_h>v.scene_w else .65
		v.draw_texture_rect_region(junction_mist,clipped,Rect2(source.position*pixels,source.size*pixels),Color(1.,1.,1.,opacity))

static func background(v) -> void:
	var section: String=v.world.section
	var animated: bool=v.host.motion_enabled and not v.host.options.reduced_motion
	var viewport:=Vector2(v.scene_w,v.scene_h)
	var portrait:=viewport.y>viewport.x
	prepare_panorama(section,portrait)
	var focus: float=PANORAMA_FOCUS.get(section,.50)
	if portrait and section in TALL_PAINTINGS:focus=.59 if section=="shore" else .50
	var distance:=maxf(0.,v.world.length()-v.scene_w)
	var source_size:=_panorama.get_size()
	var bounds:=panorama_rect(source_size,viewport,focus,v.camera_x,distance,animated)
	if bounds.end.y>viewport.y:
		# The scene ends at the safe-area boundary, before the physical screen edge.
		# Crop both rectangles so the painting keeps its scale and alignment.
		var visible_height:=viewport.y-bounds.position.y
		var crop:=Rect2(0.,0.,source_size.x,source_size.y*visible_height/bounds.size.y)
		bounds.size.y=visible_height
		v.draw_texture_rect_region(_panorama,bounds,crop)
	else:
		v.draw_texture_rect(_panorama,bounds,false)
	if CampaignRoutes.is_fork(section):separate_junction_decks(v)
	var slot: int=OVERHANG_SLOT.get(section,-1)
	if slot>=0:
		if _overhangs==null:_overhangs=load(OVERHANG_PATH)
		var source:=Rect2(Vector2(slot%2,slot/2)*OVERHANG_CELL,OVERHANG_CELL)
		var right: bool=section in ["canopy","water","causeway","arena"]
		v.draw_texture_rect_region(_overhangs,overhang_art_rect(viewport,v.camera_x,distance,animated,right),source,Color(1.,1.,1.,.82),false,true)

static func draw(v) -> void:
	var w=v.world
	var animated: bool=v.host.motion_enabled and not v.host.options.reduced_motion
	for room in w.rooms:
		if absf(float(room.x)-w.player.x)>v.scene_w:continue
		if bool(room.opened):
			v.draw_pose(v.catalogue.pose("environment",7,3),Vector2(float(room.x),float(room.y)))
		elif float(w.buffs.get("reveal",0.))>0.:
			v.draw_arc(v.at(Vector2(float(room.x),-140.)),40.,0,TAU,16,Color("f1d98c"),3.)
	for cover: Rect2 in CampaignContent.field_covers(w.section):
		if cover.end.x>=v.camera_x and cover.position.x<=v.camera_x+v.scene_w:
			CampaignForgePropArt.draw(v,"relay_cover",v.at(Vector2(cover.get_center().x,cover.end.y)))
	for o in w.objects:
		if absf(float(o.x)-w.player.x)>v.scene_w:continue
		if o.kind=="turret":
			CampaignShoreTurretArt.draw(v,o,animated)
			continue
		var row: int=CampaignContent.OBJECTS.find(str(o.kind))
		var frame:=0
		if bool(o.active):frame=clampi(int(float(o.get("changed",9.))/.18),1,3) if animated else 3
		elif o.kind in ["current","updraft"]:frame=3
		if w.completed and o.kind=="lamp":frame=3
		if o.kind=="copper_grate":
			var grate_frame:=3 if bool(o.active) else 2-int(o.hp)
			if bool(o.active) and animated and float(o.get("changed",9.))<.18:grate_frame=2
			CampaignForgePropArt.draw(v,"copper_grate",v.at(Vector2(float(o.x),float(o.y))),grate_frame)
		elif o.kind=="cage":
			frame=CampaignRoutes.cage_frame(o,w.activated.has(str(o.id)+":trap-spent"),animated)
			v.draw_pose(v.catalogue.pose("environment",row,frame),Vector2(float(o.x),float(o.y)),1,CampaignRoutes.cage_scale(o))
		elif o.kind=="gate":
			CampaignLockArt.gate(v,v.at(Vector2(float(o.x),float(o.y))),w.section,
				CampaignLockArt.opening_frame(float(o.get("changed",9.)),animated) if bool(o.active) else 0,.76)
		else:v.draw_pose(v.catalogue.pose("environment",row,frame),Vector2(float(o.x),float(o.y)))
	CampaignStory.draw(v)
	# 0.38.0: Distinct, readable environmental zone cues for water current, terrace updraft, and roots darkness.
	for z in w.zones:
		if float(z.x)+float(z.width)<v.camera_x-80. or float(z.x)>v.camera_x+v.scene_w+80.:continue
		var z_left: float=v.at(Vector2(float(z.x),0.)).x
		var surface: float=w.floor_at(float(z.x))
		var garden: bool=z.id=="terrace:garden-draft"
		var lifting: bool=not garden or CampaignGround.garden_draft_active(w.time)
		if garden:
			var cycle: float=fposmod(w.time,CampaignGround.GARDEN_DRAFT_PERIOD)
			var pennant:=1 if lifting else (2 if cycle<CampaignGround.GARDEN_DRAFT_WARNING else 0)
			if lifting and animated and posmod(int(w.time*8.),2)==1:pennant=3
			for x in [float(z.x)+36.,float(z.x)+230.]:
				CampaignForgePropArt.draw(v,"wind_pennant",v.at(Vector2(x,w.floor_at(x))),pennant)
		if z.kind=="dark":
			# Subtle shadow veil drawn behind actors/bullets so telegraphs stay crystal-clear.
			var ground_only: bool=bool(z.get("ground_only",false))
			var shade_top: float=v.at(Vector2(float(z.x),-24.)).y if ground_only else 0.
			var shade_bottom: float=v.scene_h if ground_only else v.ground+12.
			v.draw_rect(Rect2(z_left,shade_top,float(z.width),shade_bottom-shade_top),Color(0.04,0.03,0.08,0.34))
			var lantern: Vector2=v.at(w.player+Vector2(0.,-36.))
			if w.player.x>=float(z.x) and w.player.x<float(z.x)+float(z.width) and lantern.y>=shade_top:
				var reflection: Vector2=v.at(w.player+Vector2(0.,-15.))
				draw_zone_mark(v,LANTERN_POOL,Rect2(reflection-Vector2(93.,36.),Vector2(186.,72.)),.72)
			continue
		if z.kind=="current":
			draw_current(v,z,animated)
		elif z.kind=="updraft" and CampaignGround.has_floor(surface):
			draw_updraft(v,z,z_left,surface,lifting,animated)
	# 0.38.0: Hazard telegraphs match each hazard's real danger altitude and mechanism.
	for h in w.hazards:
		if absf(float(h.x)-w.player.x)>v.scene_w:continue
		var surface: float=w.floor_at(float(h.x))
		if not CampaignGround.has_floor(surface):continue
		var p: Vector2=v.at(Vector2(float(h.x),surface))
		CampaignLockArt.trap(v,p,str(h.kind),float(h.phase),animated)

static func draw_zone_mark(view, source: Rect2, destination: Rect2, opacity: float) -> void:
	if _cues==null:_cues=load("res://assets/m1-environment-cues.png")
	destination.position=destination.position.round()
	view.draw_texture_rect_region(_cues,destination,source,Color(1.,1.,1.,opacity),false,true)

static func draw_current(v,zone: Dictionary,animated: bool) -> void:
	const SPACING := 83.
	var zone_start: float=zone.x
	var zone_end: float=zone_start+float(zone.width)
	var start: float=maxf(v.camera_x,zone_start)
	var end: float=minf(v.camera_x+v.scene_w,zone_end)
	var speed: float=float(zone.get("speed",64.))
	var phase: float=fposmod(v.world.time*speed*.55,SPACING) if animated else 0.
	var opacity:=.82 if speed>=100. else .65
	for cell in range(floori((start-zone_start)/SPACING),ceili((end-zone_start)/SPACING)):
		var anchor := zone_start+cell*SPACING
		var left := maxf(start,anchor)
		var right := minf(end,anchor+SPACING)
		var left_floor: float=v.world.floor_at(left)
		var right_floor: float=v.world.floor_at(right-.1)
		if not CampaignGround.has_floor(left_floor) or not CampaignGround.has_floor(right_floor):continue
		var a: Vector2=v.at(Vector2(left,left_floor))
		var b: Vector2=v.at(Vector2(right,right_floor))
		v.draw_colored_polygon(PackedVector2Array([a-Vector2(0,25),b-Vector2(0,25),b,a]),Color("3f879f",.16))
		var x := anchor+phase
		var span:=54.+posmod(cell*7,13)
		var length:=minf(span,zone_end-x)
		if length<8. or x+length<start:continue
		var depth: float=v.world.floor_at(x)
		var p: Vector2=v.at(Vector2(x,depth-17.-posmod(cell,3)*3.))
		var crop:=Rect2(FOAM.position,Vector2(FOAM.size.x*length/span,FOAM.size.y))
		draw_zone_mark(v,crop,Rect2(p,Vector2(length,15.)),opacity)

static func draw_updraft(v,zone: Dictionary,left: float,surface: float,lifting: bool,animated: bool) -> void:
	var height := surface-float(zone.get("ceiling",surface-175.))
	var width: float=zone.width
	var floor_y: float=v.ground+surface
	if height<=9.:return
	v.draw_rect(Rect2(left,floor_y-height,width,height),Color("a8dab7",.075 if lifting else .027))
	# Each leaf trail tapers upwards and still indicates lift with motion reduced.
	for dx in range(28,int(width)-16,106):
		for lane in range(0,ceili(height/112.)):
			var phase: float=v.world.time*49. if animated and lifting else 0.
			var elevation:=fposmod(phase+lane*112.+dx*.72,height)
			if elevation<12. or elevation>height-34.:continue
			var drift:=sin(phase*.023+dx)*5. if animated and lifting else 0.
			var size:=Vector2(25.,37.) if lifting else Vector2(15.,22.)
			var at:=Vector2(left+dx+drift,floor_y-elevation)-size*Vector2(.5,1.)
			if at.y+size.y<0. or at.y>v.scene_h:continue
			draw_zone_mark(v,LEAVES,Rect2(at,size),.93 if lifting else .57)
