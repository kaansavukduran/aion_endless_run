class_name M1FinaleForgeArt
extends RefCounted

const VOID := Color("282026")
const COPPER := Color("ae754f")
const EDGE := Color("e3a76b")
const LIGHT := Color("fff0af")
const EMBER := Color("d36951")
const ASH := Color("625151")
const ECHO_LIGHT := Color("b5e4e2")
const SERVICE_LIGHT := Color("addcb3")
const LANTERNS := [1780., 2055., 2340., 2640., 2850.]
const LANTERN_ORDER := [0, 1, 2, 1, 2]

const BODY_PATH := "res://assets/m1-root-engine-body.png"
const HARDWARE_PATH := "res://assets/m1-root-engine-hardware.png"
static var body_atlas: Texture2D
static var hardware_atlas: Texture2D
static var body_cache: Array[Dictionary] = []
static var hardware_cache: Array[AtlasTexture] = []
const TELEMETRY_PATH := "res://assets/m1-root-engine-telemetry.png"
const CELL := 64.
const FITTING_SOURCE_CELL := 128.
const SIGNAL_CELL := 32.
const SIGNAL_COLUMNS := 4
enum Cue {PORT_LOCK, ROOT_EDGE, CHARGE, WAVE, ECHO, RETURN, SUPPLY_READY, SUPPLY_SPENT,
	COPPER_CHIP, STEEL_CHIP, DUST_IMPACT, DUST_DRIFT, ROOT_HOOK, ROOT_FORK, PORT_HIT, ROOT_FISSURE}
const SHUTTER_CELS := [3,6,7]
const PHASE_POSES := [[0,4,5,6],[16,8,9,23],[17,10,11,12]]
const DASH_STRIDE := [11,18,19,20]
const ROOT_PATH := "res://assets/m1-root-eruption.png"
const ROOT_CELL := Vector2(60.,128.)
const ROOT_DENSITY := 2.
const ROOT_FLOOR := Vector2(30.,119.)
# Center shoots are highest. Each silhouette is drawn on the same pixel grid
# as the arena floor; the repeated outer roots have different branches.
const ROOT_PROFILES := [1,3,2,0,1,2,3]
const EXPOSED_AFTER_ROOT := .24
static var root_atlas: Texture2D

static func motion_enabled(view) -> bool:
	return view.host.motion_enabled and not view.host.options.reduced_motion

static func prewarm() -> void:
	if body_atlas==null:
		body_atlas=load(BODY_PATH) as Texture2D
		var data: Dictionary=CampaignBossPressure.ART_REGISTRATION.data
		var cell:=Vector2(data.source_cell[0],data.source_cell[1])
		var draw_cell:=Vector2(data.draw_cell[0],data.draw_cell[1])
		var pivot:=Vector2(data.floor_pivot[0],data.floor_pivot[1])
		for index in int(data.distinct_frames):
			var pose: AtlasTexture=atlas_cell(body_atlas,index,cell)
			body_cache.append({"texture":pose,"offset":-pivot,"size":draw_cell})
	prewarm_hardware()
	if root_atlas == null:
		root_atlas = load(ROOT_PATH) as Texture2D
	RunnerSourcePixels.sheet(TELEMETRY_PATH)

static func prewarm_hardware() -> void:
	if hardware_atlas!=null:return
	hardware_atlas=load(HARDWARE_PATH) as Texture2D
	for index in 15:
		hardware_cache.append(atlas_cell(hardware_atlas,index,Vector2.ONE*FITTING_SOURCE_CELL))

static func hardware(cel: int) -> AtlasTexture:
	if hardware_atlas==null:prewarm_hardware()
	return hardware_cache[cel]

static func collapse_clock(w) -> float:
	return CampaignBossPressure.VICTORY_SECONDS if w.state=="complete" else float(w.victory_time)

static func atlas_cell(texture: Texture2D,index: int,cell: Vector2) -> AtlasTexture:
	var result:=AtlasTexture.new()
	result.atlas=texture
	result.region=Rect2(Vector2(index%4,floori(float(index)/4.))*cell,cell)
	result.filter_clip=true
	return result

static func registered_index(w,moving: bool) -> int:
	if w.completed:
		if not moving:return 15
		var age:=collapse_clock(w)
		if age<CampaignBossPressure.COLLAPSE_BEATS[0]:return 12
		if age<CampaignBossPressure.COLLAPSE_BEATS[1]:return 13
		return 14 if age<CampaignBossPressure.COLLAPSE_BEATS[2] else 15
	var phase:=clampi(int(w.boss.phase),1,3)
	var poses: Array=PHASE_POSES[phase-1]
	var dash := float(w.boss.get("dash",0.))
	if dash > 0.:
		if not moving: return int(poses[2])
		var travel := (CampaignBossPressure.DASH_TIME-dash)*CampaignBossPressure.DASH_SPEED
		return DASH_STRIDE[posmod(floori(travel/48.), DASH_STRIDE.size())]
	var flash := float(w.boss.clock)-float(w.boss.get("port_flash_at",-2.))
	if phase==1 and flash<.16: return 5
	var root_warning := float(w.boss.get("beam_warning",0.))
	var windup := float(w.boss.windup)
	if root_warning>0. or windup>0.:
		if moving:
			if root_warning>float(w.boss.get("beam_duration",CampaignBossPressure.ERUPTION_WARNING))*.63:
				return 21
			if phase==1 and windup>CampaignBossPressure.PORT_WINDUP*.62: return 3
			if phase==3 and windup>CampaignBossPressure.DASH_WINDUP*.62: return 22
		return int(poses[1])
	var eruption := float(w.boss.get("eruption",0.))
	if eruption>0.:
		return 9 if eruption>.13 or not moving else 7
	if float(w.boss.get("echo_wait",0.))>0.: return int(poses[2])
	if CampaignBossPressure.core_exposed(w) or float(w.boss.get("recover",0.))>0.:
		return int(poses[3])
	# Receiving damage only changes the hot-metal tint. Keeping the planted
	# pose under rapid fire prevents the arms jumping to a recovery animation.
	if phase==1 and moving and fmod(float(w.boss.clock),1.25)>.99: return 1
	return int(poses[0])

static func registered_body(w,moving: bool) -> Dictionary:
	if body_cache.is_empty():prewarm()
	return body_cache[registered_index(w,moving)]

static func draw_boss(view) -> void:
	var w=view.world
	if not bool(w.boss.active) and not w.completed:return
	var pivot:=CampaignBossPressure.floor_pivot(w)
	if pivot.x<view.camera_x-192. or pivot.x>view.camera_x+view.scene_w+192.:return
	var moving:=motion_enabled(view)
	var drawing:=registered_body(w,moving)
	if not w.completed and not bool(w.boss.engaged):
		if draw_reveal(view,drawing,pivot,moving)>=.92:draw_engine(view,moving)
		return
	var tint:=Color.WHITE
	if w.completed:tint=Color.WHITE.lerp(Color("a58b7c"),smoothstep(.65,1.65,collapse_clock(w)))
	elif float(w.boss.clock)-float(w.boss.get("hurt_at",-8.))<.095:tint=Color("ffe8be")
	elif int(w.boss.phase)==3:tint=Color("ffe0b2")
	draw_root_contacts(view,pivot,tint)
	view.draw_pose(drawing,pivot,CampaignBossPressure.sprite_facing(w),1.,tint)
	if w.completed:
		draw_collapse_parts(view,moving)
		return
	draw_engine(view,moving)
	if int(w.boss.phase)>1:draw_venting(view,pivot,moving)

static func draw_root_contacts(view,pivot: Vector2,tint: Color) -> void:
	# A wide chassis can straddle two elevations. Root toes bridge the actual
	# downhill gap; neither the chest nor its combat sockets need to tip.
	var facing := CampaignBossPressure.sprite_facing(view.world)
	for foot in [-98.,124.]:
		var x := pivot.x + float(foot)*facing
		var floor_y: float = view.world.floor_at(x)
		var gap := floor_y-pivot.y
		if gap<3. or not CampaignGround.has_floor(floor_y): continue
		var depth := clampi(ceili((gap-4.)/6.),0,7)
		var cell := Rect2(Vector2(depth,4)*ROOT_CELL,ROOT_CELL)
		view.draw_set_transform(view.at(Vector2(x,floor_y)),0.,Vector2(float(facing),1.))
		view.draw_texture_rect_region(root_atlas,Rect2(-ROOT_FLOOR,ROOT_CELL),Rect2(cell.position*ROOT_DENSITY,cell.size*ROOT_DENSITY),tint)
		view.draw_set_transform(Vector2.ZERO)

static func draw_venting(view,pivot: Vector2,moving: bool) -> void:
	var phase:=int(view.world.boss.phase)
	var charged: bool=float(view.world.boss.windup)>0. or float(view.world.boss.get("beam_warning",0.))>0.
	var direction:=float(CampaignBossPressure.sprite_facing(view.world))
	if not moving:
		if charged:draw_sparks(view,view.at(pivot+Vector2(91.*direction,-187.)))
		return
	for index in phase:
		var age:=fposmod(float(view.world.boss.clock)*(1.6 if charged else .85)+float(index)*.28,1.)
		var vent:=pivot+Vector2(direction*(92.+age*26.-float(index)*13.),-177.-age*(60. if charged else 33.))
		var scale:=.55+age*.73
		draw_signal(view,view.at(vent),Cue.DUST_DRIFT,Vector2.ONE*scale,Color(.98,.82,.66,(1.-age)*(.70 if charged else .44)))
	if charged:
		var core:=CampaignBossPressure.core_point(view.world)
		var p: Vector2=view.at(core)
		view.draw_arc(p,28.,-.85*PI,.85*PI,17,Color(.99,.63,.35,.7),2.)

static func draw_reveal(view,drawing: Dictionary,pivot: Vector2,moving: bool) -> float:
	var entering: bool=view.host.get("presentation_stage")=="boss_reveal"
	var progress:=0.
	if entering:progress=clampf(float(view.host.presentation_time)/1.30,0.,1.) if moving else 1.
	var size: Vector2=drawing.size
	var offset: Vector2=drawing.offset
	var shown:=roundf(lerpf(64.,size.y,smoothstep(0.,1.,progress)))
	var texture: Texture2D=drawing.texture
	var source:=texture.get_size()
	var foot: Vector2=view.at(pivot)
	var tint:=Color("938987").lerp(Color.WHITE,progress)
	view.draw_set_transform(foot,0.,Vector2(float(CampaignBossPressure.sprite_facing(view.world)),1.))
	view.draw_texture_rect_region(texture,Rect2((offset+Vector2(0.,size.y-shown)).round(),Vector2(size.x,shown)),Rect2(Vector2.ZERO,Vector2(source.x,source.y*shown/size.y)),tint)
	view.draw_set_transform(Vector2.ZERO)
	if entering:
		view.caption(view.host.t("arena"),Vector2(view.scene_w*.12,view.scene_h*.22),24)
		if moving:
			for i in 9:
				var x:=pivot.x+(i-4)*34.
				var dust: Vector2=view.at(Vector2(x,view.world.floor_at(x)))+Vector2(signf(i-4)*progress*22.,-sin(progress*PI)*float(10+i%3*7))
				view.draw_rect(Rect2(dust.round(),Vector2(4.+i%3*3.,4.)),Color(.82,.65,.44,(1.-progress)*.72))
	return progress

static func draw_engine(view,moving: bool) -> void:
	var w=view.world
	var phase:=int(w.boss.phase)
	var core:=CampaignBossPressure.core_point(w)
	var shifting:=float(w.boss.get("shift_pause",0.))
	var ports: Array=w.boss.get("ports",[3,3])
	if phase>1:draw_ruptures(view,phase,core,moving)
	if phase<3:
		var armed:=CampaignBossPressure.active_port(w) if float(w.boss.windup)>0. else -1
		var flash:=float(w.boss.clock)-float(w.boss.get("port_flash_at",-2.))
		var fired:=int(w.boss.get("port_flash_side",-1)) if flash<.16 else -1
		for i in 2:
			var point:=CampaignBossPressure.port_point(w,i)
			var hp:=int(ports[i]) if phase==1 else 0
			draw_piece(view,point,2 if hp<=0 else (1 if armed==i or fired==i else 0),1.,0.,Color.WHITE,.94)
			if armed==i and hp>0:
				var aim:=CampaignBossPressure.port_heading(w,point)
				var nose: Vector2=view.at(point)+aim*28.
				var across:=aim.orthogonal()*6.
				view.draw_line(nose+across,nose+aim*9.,LIGHT,3.)
				view.draw_line(nose-across,nose+aim*9.,LIGHT,3.)
			if fired==i and hp>0 and moving:draw_sparks(view,view.at(point)+Vector2(-7.,-3.))
			if hp>0:
				var p: Vector2=view.at(point)
				for slat in hp:
					view.draw_rect(Rect2(p+Vector2(-10.+slat*8.,17.),Vector2(5.,3.)),LIGHT)
			elif phase==1:
				draw_port_drop(view,i,moving)
			if shifting>0. and phase==2:
				var burst:=Vector2((-1. if i==0 else 1.)*(1.-shifting/.75)*24.,-6.)
				if not moving:burst=Vector2(0.,-6.)
				draw_sparks(view,view.at(point)+burst)
	if CampaignBossPressure.core_exposed(w):
		draw_piece(view,core,5 if phase==3 else 4)
		var center: Vector2=view.at(core).round()
		for side: float in [-1.,1.]:
			var jaw:=center+Vector2(23.*side,0.)
			view.draw_line(jaw+Vector2(0.,-8.),jaw+Vector2(0.,8.),EDGE,3.)
			view.draw_line(jaw,jaw+Vector2(5.*side,0.),LIGHT,3.)
		return
	draw_piece(view,core,SHUTTER_CELS[phase-1])
	var impact:=float(w.boss.clock)-float(w.boss.get("shield_contact",-5.))
	if not CampaignBossPressure.vulnerable(w) and impact<.18:
		var side: float=w.boss.get("shield_side",-1.)
		var scatter:=12.+(floorf(impact*35.)*4. if moving else 0.)
		draw_sparks(view,view.at(core)+Vector2(side*(35.+scatter),-6.))

# After the brass ports break, the same seams open from the shoulder
# sockets towards the shutter. They never cover the vulnerable core.
static func draw_ruptures(view,phase: int,core: Vector2,moving: bool) -> void:
	var w=view.world
	var hot:=phase==3
	var opening:=clampf(1.-float(w.boss.get("shift_pause",0.))/.75,0.,1.) if moving else 1.
	for i in 2:
		var port:=CampaignBossPressure.port_point(w,i)
		var ray:=(core-port).normalized()
		var side:=signf(ray.x)
		var gap:=port.distance_to(core)-30.
		var seam:=PackedVector2Array()
		for j in 7:
			var axis:=float(j)/6.
			var notch:=0. if j==0 or j==6 else (-4. if j%2 else 3.)
			seam.append(view.at(port+ray*gap*axis+ray.orthogonal()*notch).round())
		view.draw_polyline(seam,VOID,7. if hot else 4.)
		view.draw_polyline(seam,LIGHT if hot else EMBER,3. if hot else 2.)
		if hot:
			draw_piece(view,port,2,side,-side*.42,Color("e49b75"),.84)
			var center: Vector2=view.at(port)
			draw_signal(view,center,Cue.ROOT_FISSURE,Vector2(side,1.),LIGHT)
		else:
			var turn:=side*opening*.72
			var lip:=port+Vector2(-side*18.,-15.)*opening
			draw_piece(view,lip,8,side,turn,Color("ffce98"),.85)

static func draw_piece(view,origin: Vector2,cel: int,flip: float=1.,angle: float=0.,tint: Color=Color.WHITE,growth: float=1.) -> void:
	view.draw_set_transform(view.at(origin).round(),angle,Vector2(flip*growth,growth))
	view.draw_texture_rect(hardware(cel),Rect2(Vector2.ONE*(-CELL*.5),Vector2.ONE*CELL),false,tint)
	view.draw_set_transform(Vector2.ZERO)

static func draw_signal(view,point: Vector2,cel: Cue,scale: Vector2=Vector2.ONE,tint: Color=Color.WHITE) -> void:
	var source:=Rect2(Vector2(cel%SIGNAL_COLUMNS,floori(float(cel)/SIGNAL_COLUMNS))*SIGNAL_CELL,Vector2.ONE*SIGNAL_CELL)
	view.draw_set_transform(point.round(),0.,scale)
	view.draw_texture_rect(RunnerSourcePixels.render_cell(TELEMETRY_PATH,Rect2i(source)),Rect2(Vector2.ONE*(-SIGNAL_CELL*.5),Vector2.ONE*SIGNAL_CELL),false,tint)
	view.draw_set_transform(Vector2.ZERO)

static func support_height(w,x: float,half_span: float) -> float:
	# Seat the underside on the high side of the local grade, even when a
	# collapse ends between the flat shelves.
	return minf(w.floor_at(x),minf(w.floor_at(x-half_span),w.floor_at(x+half_span)))

static func draw_port_drop(view,index: int,moving: bool) -> void:
	var w=view.world
	var contact: Vector2=w.boss.get("port_drop_"+str(index),Vector2.INF)
	if not contact.is_finite():return
	var elapsed:=float(w.boss.clock)-float(w.boss.get("port_fall_"+str(index),0.))
	var side:=-1. if index==0 else 1.
	var progress:=clampf(elapsed/.63,0.,1.) if moving else 1.
	var x:=contact.x+side*42.*progress
	var home_y:=support_height(w,x,17.)-11.*1.16
	var point:=Vector2(x,lerpf(contact.y,home_y,progress*progress))
	draw_piece(view,point,8,side,side*progress*.21*(1.-progress),Color("ddbc9b"),.90)

static func draw_collapse_parts(view,moving: bool) -> void:
	var w=view.world
	var t:=collapse_clock(w)
	var pivot:=CampaignBossPressure.floor_pivot(w)
	var armour_time:=t-CampaignBossPressure.COLLAPSE_BEATS[0]
	if armour_time>=0.:
		var phase:=clampf(armour_time/.82,0.,1.) if moving else 1.
		for side in [-1.,1.]:
			var handed: float=float(side)*CampaignBossPressure.sprite_facing(w)
			var start:=CampaignBossPressure.port_point(w,0 if side<0. else 1)
			var start_x:=absf(start.x-pivot.x)
			var start_y:=start.y-pivot.y
			var x: float=pivot.x+handed*lerpf(start_x,139.,phase)
			var terrain:=support_height(w,x,23.)-11.*1.5
			var y:=lerpf(pivot.y+start_y,terrain,phase*phase)-sin(phase*PI)*18.
			draw_piece(view,Vector2(x,y),8 if phase<.9 else 9,handed,handed*sin(phase*PI)*.42,Color.WHITE,lerpf(.96,1.35,phase))
			if moving and phase<.42:draw_sparks(view,view.at(Vector2(x,y))-Vector2(handed*12.,7.))
			if moving:draw_ground_impact(view,x,armour_time-.68,handed)
	var core_time:=t-CampaignBossPressure.COLLAPSE_BEATS[1]
	var shed_start:=CampaignBossPressure.core_point(w)+Vector2(0.,22.)
	if moving and core_time<0.:
		var neck:=CampaignBossPressure.core_point(w).lerp(shed_start,clampf(1.+core_time/.64,0.,1.))
		draw_piece(view,neck,5 if w.boss.get("defeat_core_exposed",false) else 7)
	if core_time>=0.:
		var phase:=clampf(core_time/.76,0.,1.) if moving else 1.
		var x:=pivot.x+80.*phase*float(CampaignBossPressure.sprite_facing(w))
		var y:=lerpf(shed_start.y,support_height(w,x,10.)-9.*CampaignBossPressure.BODY_SCALE,phase*phase)
		var heat:=smoothstep(.6,1.25,core_time)
		draw_piece(view,Vector2(x,y),9,1.,0.,Color.WHITE.lerp(Color("8d7771"),heat))
		if moving and phase<.36:draw_sparks(view,view.at(Vector2(x,y))-Vector2(5.,14.))
		if moving:draw_ground_impact(view,x,core_time-.65,-float(CampaignBossPressure.sprite_facing(w)))
	var dust_time:=t-CampaignBossPressure.COLLAPSE_BEATS[2]
	if dust_time<0.:return
	for i in [-2,-1,1,2]:
		var progress:=clampf((dust_time-absf(i)*.035)/.35,0.,1.) if moving else 1.
		if progress<=0.:continue
		var x:=pivot.x+float(i)*(54.+31.*progress)
		var scale:=.84 if absi(i)==1 else .72
		var rise:=sin(progress*PI)*(18. if absi(i)==1 else 11.)
		var y:=support_height(w,x,9.)-13.*scale-rise
		draw_signal(view,view.at(Vector2(x,y)),Cue.COPPER_CHIP if absi(i)==2 else Cue.STEEL_CHIP,Vector2(signf(i)*scale,scale))
	if moving:
		for i in range(-2,3):
			draw_ground_impact(view,pivot.x+float(i)*51.,dust_time-absf(i)*.055,signf(i) if i!=0 else 1.)

static func draw_ground_impact(view,x: float,elapsed: float,direction: float) -> void:
	if elapsed<0. or elapsed>.43:return
	var drift:=elapsed/.43
	var x_at:=x+direction*floorf(28.*drift)
	var floor: float=view.world.floor_at(x_at)
	if not CampaignGround.has_floor(floor):return
	var scale:=1.+floorf(drift*3.)*.22
	var p: Vector2=view.at(Vector2(x_at,floor-12.*scale-floorf(sin(PI*drift)*12.)))
	draw_signal(view,p,Cue.DUST_IMPACT if drift<.32 else Cue.DUST_DRIFT,Vector2(direction*scale,scale),Color(1.,1.,1.,1.-drift*.9))

static func draw_sparks(view,point: Vector2) -> void:
	view.draw_rect(Rect2(point+Vector2(-3.,-3.),Vector2(6.,6.)),LIGHT)
	view.draw_rect(Rect2(point+Vector2(6.,-9.),Vector2(4.,3.)),EDGE)
	view.draw_rect(Rect2(point+Vector2(-10.,-7.),Vector2(3.,3.)),EMBER)
	view.draw_rect(Rect2(point+Vector2(-6.,8.),Vector2(3.,4.)),EDGE)
	view.draw_rect(Rect2(point+Vector2(8.,4.),Vector2(4.,3.)),EMBER)

static func draw_floor(view) -> void:
	var w=view.world
	if w.section!="arena" or not bool(w.boss.active) or not bool(w.boss.engaged):return
	if CampaignBossPressure.supply_ready(w) and CampaignWeapons.sidearm_stock(w)<=CampaignBossPressure.SUPPLY_GUIDANCE:
		draw_service_path(view)
	if int(w.boss.phase)==1 and float(w.boss.windup)>0.:
		draw_port_fan(view)
		return
	var warning:=float(w.boss.get("beam_warning",0.))
	var eruption:=float(w.boss.get("eruption",0.))
	var residue := root_residue(w)
	if warning>0. or eruption>0. or residue>0.:
		draw_eruption(view,warning,eruption,residue)
		return
	var echo:=float(w.boss.get("echo_wait",0.))>0.
	var dash:=float(w.boss.get("dash",0.))
	var charge:=dash>0. or CampaignBossPressure.dash_warning(w)
	if not echo and not charge and not CampaignBossPressure.wave_warning(w):return
	var direction:=float(w.boss.get("echo_direction",-1.)) if echo else CampaignBossPressure.lane_direction(w)
	var start:=float(w.boss.x)+direction*CampaignBossPressure.WAVE_OFFSET
	var finish:=start+direction*CampaignBossPressure.WAVE_SPEED*CampaignBossPressure.WAVE_LIFE
	if charge:
		start=float(w.boss.x)-direction*CampaignBossPressure.DASH_RADIUS
		finish=CampaignBossPressure.dash_destination(w,direction,dash if dash>0. else CampaignBossPressure.DASH_TIME)+direction*CampaignBossPressure.DASH_RADIUS
	var signal_id:=Cue.CHARGE if charge else (Cue.ECHO if echo else Cue.WAVE)
	draw_lane(view,start,finish,direction,signal_id,dash>0.)

static func draw_port_fan(view) -> void:
	var w=view.world
	var side:=CampaignBossPressure.active_port(w)
	if int(w.boss.get("ports",[3,3])[side])<=0:return
	var origin:=CampaignBossPressure.port_point(w,side)
	var bearing:=CampaignBossPressure.port_heading(w,origin)
	var aim: Vector2=w.boss.get("port_aim",w.player_hit_center())
	var live:=1.-float(w.boss.windup)/CampaignBossPressure.PORT_WINDUP
	var brighten:=motion_enabled(view) and live>.58
	for i in range(0,CampaignBossPressure.PORT_SPREAD.size(),2):
		var middle:=i==2
		var direction:=bearing.rotated(CampaignBossPressure.PORT_SPREAD[i])
		var limit:=CampaignBossPressure.port_preview_end(w,origin,direction)
		var distance:=origin.distance_to(limit)
		var step:=22 if middle else 30
		for offset in range(28,int(distance)-4,step):
			var pos: Vector2=view.at(origin+direction*float(offset))
			if pos.x<-8. or pos.x>view.scene_w+8. or pos.y<-8. or pos.y>view.scene_h+8.:continue
			view.draw_line(pos-direction*5.,pos+direction*5.,VOID,4.)
			view.draw_line(pos-direction*4.,pos+direction*4.,(LIGHT if brighten else EDGE) if middle else COPPER,2.)
		if not middle:continue
		if distance>=origin.distance_to(aim):
			draw_signal(view,view.at(aim),Cue.PORT_LOCK)
		elif distance<CampaignBossPressure.PORT_SPEED*CampaignBossPressure.PORT_LIFE-8.:
			draw_signal(view,view.at(limit),Cue.PORT_HIT)

static func draw_lane(view,start: float,finish: float,direction: float,signal_id: Cue,active: bool) -> void:
	var left:=maxf(0.,maxf(minf(start,finish),view.camera_x))
	var right:=minf(view.world.length(),minf(maxf(start,finish),view.camera_x+view.scene_w))
	var charge:=signal_id==Cue.CHARGE
	var ink:=EMBER if charge else (ECHO_LIGHT if signal_id==Cue.ECHO else EDGE)
	var step:=18 if charge else 24
	for i in range(ceili(left/step),floori(right/step)+1):
		var x:=float(i*step)
		var floor: float=view.world.floor_at(x)
		if not CampaignGround.has_floor(floor):continue
		var point: Vector2=view.at(Vector2(x,floor-3.))
		var width:=16. if charge else 12.
		view.draw_rect(Rect2(point-Vector2(width*.5,1.),Vector2(width,6.)),VOID)
		view.draw_rect(Rect2(point-Vector2(width*.5,0.),Vector2(width,2.)),ink.lightened(.24) if active else ink)
		if i%4==0:draw_signal(view,point-Vector2(0.,15.),signal_id,Vector2(direction,1.))
	if charge:
		for x in [start,finish]:
			if x<left or x>right:continue
			var point: Vector2=view.at(Vector2(x,view.world.floor_at(x)))
			view.draw_rect(Rect2(point-Vector2(3.,16.),Vector2(6.,18.)),VOID)
			view.draw_rect(Rect2(point-Vector2(1.,14.),Vector2(2.,14.)),LIGHT)

static func draw_wave(view,shot: Dictionary,point: Vector2) -> void:
	var direction:=signf(float(shot.v.x))
	var echo:=bool(shot.get("echo",false))
	var cel:=Rect2(128 if echo else 0,128,128,64)
	# The leading crest stays on the actual projectile center. The two echo
	# ripples have a separate silhouette even when colors look alike.
	view.draw_set_transform(point.round(),0.,Vector2(direction,1.))
	view.draw_texture_rect_region(CampaignLockArt.ROOT_HATCH,Rect2(-22.,-13.,44.,25.),cel)
	view.draw_set_transform(Vector2.ZERO)
	if motion_enabled(view):
		var frame:=posmod(int(float(shot.age)*20.),4)
		for i in 3:
			var trail:=point+Vector2(-direction*(16.+float(i)*5.),9.-float((frame+i)%4)*3.)
			view.draw_rect(Rect2(trail.round(),Vector2(3.+float(i%2),2.)),ECHO_LIGHT if echo else EDGE)

static func root_residue(w) -> float:
	if int(w.boss.phase)!=2: return 0.
	var gap := float(w.boss.get("strip_gap",0.))
	if gap>0.: return maxf(0.,EXPOSED_AFTER_ROOT-(CampaignBossPressure.ERUPTION_GAP-gap))
	var open := float(w.boss.get("root_open",0.))
	return maxf(0.,EXPOSED_AFTER_ROOT-(CampaignBossPressure.ROOT_RECOVERY-open)) if open>0. else 0.

static func eruption_frame(warning_progress: float, warning: float, eruption: float, residue: float, moving: bool) -> int:
	if warning>0.:
		if not moving: return 2
		if warning_progress>.89: return 3
		if warning_progress>.65: return 2
		return 1 if warning_progress>.31 else 0
	if eruption>0.: return 4 if not moving or eruption>.16 else 5
	return 6 if moving and residue>EXPOSED_AFTER_ROOT*.55 else 7

static func draw_eruption(view,warning: float,eruption: float,residue: float=0.) -> void:
	var x := float(view.world.boss.beam_x)
	var radius := CampaignBossPressure.ERUPTION_RADIUS
	if x+radius<view.camera_x or x-radius>view.camera_x+view.scene_w: return
	var progress := 1.-warning/maxf(.1,float(view.world.boss.get("beam_duration",CampaignBossPressure.ERUPTION_WARNING)))
	var moving := motion_enabled(view)
	var frame := eruption_frame(progress,warning,eruption,residue,moving)
	if root_atlas==null: root_atlas=load(ROOT_PATH) as Texture2D
	if warning>0. or eruption>0.:
		var fracture:=PackedVector2Array()
		for i in range(-10,11):
			var sample_x:=x+radius*float(i)/10.
			var ground: float=view.world.floor_at(sample_x)
			var notch:=2. if i%2==0 else -1.
			fracture.append(view.at(Vector2(sample_x,ground+notch)).round())
		view.draw_polyline(fracture,VOID,6.)
		view.draw_polyline(fracture,LIGHT if eruption>0. or progress>.7 else EMBER,2.)
		for side in [-1.,1.]:
			var edge_x: float=x+side*radius
			var edge: Vector2=view.at(Vector2(edge_x,view.world.floor_at(edge_x)))
			var edge_frame := 2 if eruption>0. else (1 if progress>.5 else 0)
			var edge_source := Rect2(Vector2(edge_frame,5)*ROOT_CELL,ROOT_CELL)
			view.draw_set_transform(edge,0.,Vector2(float(side),1.))
			view.draw_texture_rect_region(root_atlas,Rect2(-ROOT_FLOOR,ROOT_CELL),Rect2(edge_source.position*ROOT_DENSITY,edge_source.size*ROOT_DENSITY))
			view.draw_set_transform(Vector2.ZERO)
	for index in ROOT_PROFILES.size():
		var root_x := x + float(index-3)*(radius-15.)/3.
		var floor: Vector2=view.at(Vector2(root_x,view.world.floor_at(root_x)))
		var source := Rect2(Vector2(frame,ROOT_PROFILES[index])*ROOT_CELL,ROOT_CELL)
		view.draw_texture_rect_region(root_atlas,Rect2(floor-ROOT_FLOOR,ROOT_CELL),Rect2(source.position*ROOT_DENSITY,source.size*ROOT_DENSITY))

static func draw_service_path(view) -> void:
	var w=view.world
	var station: float=CampaignBossPressure.SUPPLY_X
	if w.player.x<station+85.:return
	var step:=150
	var left:=maxf(station+85.,view.camera_x+24.)
	var right:=minf(view.camera_x+view.scene_w-24.,w.player.x+110.)
	for i in range(ceili(left/step),floori(right/step)+1):
		var x:=float(i*step)
		var floor: float=w.floor_at(x)
		if CampaignGround.has_floor(floor):draw_signal(view,view.at(Vector2(x,floor+16.)),Cue.RETURN)
	if station<view.camera_x-30. and w.player.x>view.camera_x:
		var x: float=view.camera_x+22.
		var floor: float=w.floor_at(x)
		if CampaignGround.has_floor(floor):draw_signal(view,view.at(Vector2(x,floor+16.)),Cue.RETURN,Vector2(1.2,1.2))

static func draw_supply(view) -> void:
	var w=view.world
	var x:=CampaignBossPressure.SUPPLY_X
	if w.section!="arena" or not bool(w.boss.active) or x<view.camera_x-40. or x>view.camera_x+view.scene_w+40.:
		return
	var foot: Vector2=view.at(CampaignBossPressure.supply_point(w))
	var ready:=CampaignBossPressure.supply_ready(w)
	var recharge:=float(w.boss.get("supply_cooldown",0.))
	var tex: AtlasTexture=hardware(10 if ready else 11)
	view.draw_texture_rect(tex,Rect2(foot-Vector2(32.,63.),Vector2(64.,64.)),false)
	if recharge>0.:
		var interval: float=CampaignBossPressure.SUPPLY_RECHARGE[clampi(int(w.boss.phase)-1,0,2)]
		var charged:=1.-clampf(recharge/interval,0.,1.)
		view.draw_rect(Rect2(foot+Vector2(-18.,-8.),Vector2(floorf(34.*charged),2.)),SERVICE_LIGHT)
	if ready and absf(w.player.x-x)<210. and view.font!=null:
		var label: String=view.host.t("boss_supply_ready")
		var width: float=ceilf(view.font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x)
		var label_pos:=foot+Vector2(-roundf(width*.5),-60.)
		view.draw_rect(Rect2(label_pos-Vector2(5.,13.),Vector2(width+10.,17.)),Color("181b28ef"))
		view.draw_rect(Rect2(label_pos-Vector2(5.,14.),Vector2(width+10.,1.)),SERVICE_LIGHT)
		view.draw_string(view.font,label_pos,label,HORIZONTAL_ALIGNMENT_LEFT,-1,14,SERVICE_LIGHT)

static func draw_lanterns(view) -> void:
	var w=view.world
	if w.section!="arena":return
	for i in LANTERNS.size():
		var x: float=LANTERNS[i]
		if x<view.camera_x-24. or x>view.camera_x+view.scene_w+24.:continue
		var base: Vector2=view.at(Vector2(x,w.floor_at(x))).round()
		var lit: bool=w.completed and (w.state=="complete" or w.victory_time>=CampaignBossPressure.LANTERN_BEATS[LANTERN_ORDER[i]])
		if lit:
			var light:=base+Vector2(15.,-49.)
			view.draw_rect(Rect2(light-Vector2(18.,14.),Vector2(36.,31.)),Color("e5a96322"))
			view.draw_rect(Rect2(light-Vector2(14.,19.),Vector2(28.,38.)),Color("e5a96322"))
		view.draw_texture_rect(hardware(13 if lit else 12),Rect2(base-Vector2(32.,63.),Vector2(64.,64.)),false)
