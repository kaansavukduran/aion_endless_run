class_name CampaignEnvironmentView
extends RefCounted
const PANORAMA=preload("res://assets/campaign-panorama.png")

static var _depth_texture: ImageTexture

static func background(v) -> void:
	var section: String=v.world.section
	var row: int=["water","terrace","roots"].find("terrace" if section=="fork_two" else section)
	var animated: bool=v.host.motion_enabled and not v.host.options.reduced_motion
	var travel: float=v.camera_x if animated else 0.
	if row<0:
		v.landscape.panorama(v,v.world.biome(),travel,.12,1.,v.scene_h)
	else:
		var source_h: float=PANORAMA.get_height()/3.
		var scale: float=maxf(v.scene_w/PANORAMA.get_width(),v.scene_h/source_h)*1.1
		var width: float=PANORAMA.get_width()*scale
		var offset: float=fposmod(travel*.12,width)
		var first: int=floori(travel*.12/width)
		for i in range(-1,ceili(v.scene_w/width)+2):
			var mirror: bool=posmod(first+i,2)==1
			var x: float=i*width-offset+(width if mirror else 0.)
			v.draw_set_transform(Vector2(x,0.),0.,Vector2(-1 if mirror else 1,1))
			v.draw_texture_rect_region(PANORAMA,Rect2(0,0,width,source_h*scale),Rect2(0,row*source_h+2.,PANORAMA.get_width(),source_h-4.))
		v.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
	var shade := Color("293447")
	match section:
		"water":shade=Color("263d4b")
		"roots":shade=Color("352c3f")
		"terrace","fork_two":shade=Color("39454b")
	# Keep the distant palette quieter where paths and actors cross it. The tint
	# goes behind the terrain, telegraphs, props and character atlases.
	shade.a=lerpf(.73,1.,clampf(v.camera_y/150.,0.,1.))
	v.draw_texture_rect(depth_texture(),Rect2(0.,0.,v.scene_w,v.scene_h),false,shade)

static func depth_texture() -> ImageTexture:
	if _depth_texture==null:
		var image := Image.create(1,192,false,Image.FORMAT_RGBA8)
		for y in range(image.get_height()):
			var t := float(y)/(image.get_height()-1)
			var alpha := lerpf(.055,.40,smoothstep(.20,.82,t))
			image.set_pixel(0,y,Color(1.,1.,1.,alpha))
		_depth_texture=ImageTexture.create_from_image(image)
	return _depth_texture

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
		var row: int=CampaignContent.OBJECTS.find(str(o.kind))
		var frame:=0
		if bool(o.active):frame=clampi(int(float(o.get("changed",9.))/.18),1,3) if animated else 3
		elif o.kind in ["current","updraft"]:frame=3
		elif o.kind=="turret" and CampaignContent.turret_warning(o):frame=1
		if w.completed and o.kind=="lamp":frame=3
		if o.kind=="copper_grate":
			var grate_frame:=3 if bool(o.active) else 2-int(o.hp)
			if bool(o.active) and animated and float(o.get("changed",9.))<.18:grate_frame=2
			CampaignForgePropArt.draw(v,"copper_grate",v.at(Vector2(float(o.x),float(o.y))),grate_frame)
		elif o.kind=="gate":
			CampaignLockArt.gate(v,v.at(Vector2(float(o.x),float(o.y))),w.section,
				CampaignLockArt.opening_frame(float(o.get("changed",9.)),animated) if bool(o.active) else 0,.76)
		elif o.kind=="turret":
			v.draw_pose(v.catalogue.pose("environment",row,frame),Vector2(float(o.x),float(o.y)),int(o.get("facing",1)))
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
