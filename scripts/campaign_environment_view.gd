class_name CampaignEnvironmentView
extends RefCounted
const BRANCH_PANORAMA := "res://assets/campaign-panorama.png"
const BRANCH_ROWS := {"water":0,"terrace":1,"roots":2}
const PANORAMA_FOCUS := {
	"shore":.745,
	"quay":.65,
	"fork_one":.33,
	"canopy":.49,
	"fork_two":.32,
	"causeway":.59,
	"relay":.505,
	"arena":.495,
}
const PANORAMA_RATE := .065
const OVERHANG_RATE := .155
const OVERHANGS=preload("res://assets/m1-panorama-overhangs.png")
const OVERHANG_CELL := Vector2(512,256)
const OVERHANG_SLOT := {"shore":0,"quay":2,"fork_one":2,"canopy":1,
	"fork_two":1,"causeway":0,"water":2,"terrace":1,"roots":3,"arena":3}
const BACKDROP_SHADE := {
	"water":Color("263d4b"),"terrace":Color("39454b"),"roots":Color("352c3f"),
}

static var _backgrounds: Dictionary
static var _panorama_key := ""
static var _panorama: Texture2D

static func prepare_panorama(section: String) -> void:
	if section==_panorama_key:return
	_panorama_key=section
	_panorama=null
	if PANORAMA_FOCUS.has(section):
		_panorama=load("res://assets/m1-panorama-%s.png" % section) as Texture2D

static func layer_x(width: float,viewport_width: float,focus: float,camera_x: float,camera_range: float,rate: float) -> float:
	var margin:=maxf(0.,width-viewport_width)
	var speed:=minf(rate,margin/maxf(camera_range,1.))
	var travel:=minf(camera_range*speed,margin)
	var start:=clampf(width*focus-viewport_width*.5-travel*.5,0.,margin-travel)
	return -roundf(start+clampf(camera_x,0.,camera_range)*speed)

static func panorama_rect(source: Vector2,viewport: Vector2,focus: float,camera_x: float=0.,camera_range: float=0.,moving: bool=true) -> Rect2:
	var scale:=maxf(viewport.x*1.07/source.x,viewport.y/source.y)
	var size:=(source*scale).ceil()
	var x:=layer_x(size.x,viewport.x,focus,camera_x,camera_range,PANORAMA_RATE if moving else 0.)
	return Rect2(Vector2(x,viewport.y-size.y),size)

static func overhang_rect(viewport: Vector2,camera_x: float,camera_range: float,moving: bool=true) -> Rect2:
	var width:=ceilf(viewport.x*1.28)
	var x:=layer_x(width,viewport.x,.52,camera_x,camera_range,OVERHANG_RATE if moving else 0.)
	return Rect2(x,-6.,width,minf(width*.5,viewport.y*.46))

static func background(v) -> void:
	var section: String=v.world.section
	var animated: bool=v.host.motion_enabled and not v.host.options.reduced_motion
	prepare_panorama(section)
	var texture:=_panorama if _panorama!=null else background_texture(section,v.world.biome())
	var focus: float=PANORAMA_FOCUS.get(section,.52)
	var distance:=maxf(0.,v.world.length()-v.scene_w)
	var viewport:=Vector2(v.scene_w,v.scene_h)
	var bounds:=panorama_rect(texture.get_size(),viewport,focus,v.camera_x,distance,animated)
	v.draw_texture_rect(texture,bounds,false)
	var slot: int=OVERHANG_SLOT.get(section,-1)
	if slot>=0:
		var source:=Rect2(Vector2(slot%2,slot/2)*OVERHANG_CELL,OVERHANG_CELL)
		v.draw_texture_rect_region(OVERHANGS,overhang_rect(viewport,v.camera_x,distance,animated),source,Color(1.,1.,1.,.8),false,true)

static func background_texture(key: String,biome: int) -> Texture2D:
	if _backgrounds.has(key):return _backgrounds[key]
	var row: int=BRANCH_ROWS.get(key,-1)
	var source: Image
	var region: Rect2i
	if row>=0:
		source=RunnerSourcePixels.sheet(BRANCH_PANORAMA)
		var strip:=source.get_height()/3
		region=Rect2i(0,row*strip+2,source.get_width(),strip-4)
	else:
		source=RunnerSourcePixels.sheet(RunnerLandscapeView.SOURCE)
		var panel: Array=RunnerLandscapeView.META.data.panels[biome]
		region=Rect2i(panel[0],panel[1],panel[2],panel[3])
	var image:=source.get_region(region)
	var shade: Color=BACKDROP_SHADE.get(key,Color("293447"))
	var mask:=Image.create(image.get_width(),image.get_height(),false,Image.FORMAT_RGBA8)
	# Bake local depth into the panorama once. This avoids compositing another
	# translucent full-viewport surface on every frame, especially on WebGL.
	for y in image.get_height():
		var height_ratio:=float(y)/(image.get_height()-1)
		shade.a=lerpf(.043,.32,smoothstep(.20,.78,height_ratio))
		mask.fill_rect(Rect2i(0,y,image.get_width(),1),shade)
	image.blend_rect(mask,Rect2i(Vector2i.ZERO,image.get_size()),Vector2i.ZERO)
	_backgrounds[key]=RunnerSourcePixels.render_texture(image)
	return _backgrounds[key]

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
			if lantern.y>=shade_top:
				v.draw_circle(lantern,110.,Color(1.0,0.84,0.56,0.10))
				v.draw_arc(lantern,110.,0.,TAU,24,Color(1.0,0.84,0.56,0.18),2.)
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

static func draw_current(v,zone: Dictionary,animated: bool) -> void:
	const SPACING := 52.
	var zone_start: float=zone.x
	var zone_end: float=zone_start+float(zone.width)
	var start: float=maxf(v.camera_x,zone_start)
	var end: float=minf(v.camera_x+v.scene_w,zone_end)
	var speed: float=float(zone.get("speed",64.))
	var phase: float=fposmod(v.world.time*speed*.55,SPACING) if animated else 0.
	var flow := Color("99d4dc")
	flow.a=.60 if speed>=100. else .38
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
		var length := minf(26.,zone_end-x)
		if length<10. or x+length<start:continue
		var depth: float=v.world.floor_at(x)
		var p: Vector2=v.at(Vector2(x,depth-14.-posmod(cell,3)*3.))
		v.draw_rect(Rect2(p,Vector2(length-3.,2.)),flow)
		v.draw_rect(Rect2(p+Vector2(length-7.,-2.),Vector2(4.,2.)),flow)
		v.draw_rect(Rect2(p+Vector2(length-7.,2.),Vector2(4.,2.)),flow)
		v.draw_rect(Rect2(p+Vector2(length-3.,0.),Vector2(3.,2.)),flow.lightened(.22))

static func draw_updraft(v,zone: Dictionary,left: float,surface: float,lifting: bool,animated: bool) -> void:
	var height := surface-float(zone.get("ceiling",surface-175.))
	var width: float=zone.width
	var floor_y: float=v.ground+surface
	if height<=9.:return
	v.draw_rect(Rect2(left,floor_y-height,width,height),Color("a8dab7",.075 if lifting else .027))
	var colour := Color("cbead6",.40 if lifting else .17)
	for dx in range(22,int(width)-10,70):
		for lane in range(0,ceili(height/92.)):
			var phase: float=v.world.time*65. if animated and lifting else 0.
			var elevation := fposmod(phase+float(lane)*92.+dx*.6,height)
			var tip := Vector2(left+dx,floor_y-elevation).round()
			if elevation<24. or elevation>height-4. or tip.y<-26. or tip.y>v.scene_h+26.:continue
			v.draw_rect(Rect2(tip,Vector2(2.,24.)),colour)
			v.draw_rect(Rect2(tip+Vector2(-2.,2.),Vector2(6.,2.)),colour)
			v.draw_rect(Rect2(tip+Vector2(-4.,4.),Vector2(10.,2.)),colour)
