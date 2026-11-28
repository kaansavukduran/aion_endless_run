class_name M1FinaleForgeArt
extends RefCounted

const VOID := Color("282026")
const OXIDE := Color("64413b")
const COPPER := Color("ae754f")
const EDGE := Color("e3a76b")
const LIGHT := Color("fff0af")
const EMBER := Color("d36951")
const ASH := Color("625151")
const LANTERNS := [1780., 2055., 2340., 2640., 2850.]
const LANTERN_ORDER := [0, 1, 2, 1, 2]

const FITTINGS_PATH := "res://assets/m1-root-engine-fittings.png"
const CELL := 64.
const SHEET_COLUMNS := 5
const SHUTTER_CELS := [3,4,8]
const CHARGE_RIG := [Vector2(-78.,-141.),Vector2(91.,-159.)]

static var fittings: Texture2D
static var root_rind := PackedVector2Array([
	Vector2(-11,0),Vector2(-9,-.32),Vector2(-4,-.49),Vector2(-5,-.66),Vector2(2,-.81),
	Vector2(6,-1),Vector2(10,-.84),Vector2(8,-.56),Vector2(12,-.34),Vector2(10,0)
])
static var root_fibre := PackedVector2Array([
	Vector2(-7,0),Vector2(-5,-.45),Vector2(0,-.55),Vector2(-1,-.65),Vector2(6,-.94),
	Vector2(5,-.56),Vector2(8,-.37),Vector2(6,0)
])

static func motion_enabled(view) -> bool:
	return view.host.motion_enabled and not view.host.options.reduced_motion

static func prewarm() -> void:
	if fittings==null:fittings=load(FITTINGS_PATH)

static func collapse_clock(w) -> float:
	return CampaignBossPressure.VICTORY_SECONDS if w.state=="complete" else float(w.victory_time)

static func body_frame(w,moving: bool) -> Vector2i:
	if w.completed:
		var t:=collapse_clock(w)
		if not moving:return Vector2i(11,5)
		if t<CampaignBossPressure.COLLAPSE_BEATS[0]:return Vector2i(10,1)
		var progress:=inverse_lerp(CampaignBossPressure.COLLAPSE_BEATS[0],1.72,t)
		return Vector2i(11,clampi(int(progress*6.),0,5))
	var phase:=clampi(int(w.boss.phase)-1,0,2)
	var attacking:=float(w.boss.windup)>0. or float(w.boss.get("dash",0.))>0. or float(w.boss.get("echo_wait",0.))>0. or float(w.boss.get("eruption",0.))>0.
	var recovering:=CampaignBossPressure.core_exposed(w) or float(w.boss.get("recover",0.))>0.
	var row:=phase*4+(1 if attacking else (2 if recovering else 0))
	var frame:=posmod(int(float(w.boss.clock)*8.),6) if moving else 3
	return Vector2i(row,frame)

static func draw_boss(view) -> void:
	var w=view.world
	if not bool(w.boss.active) and not w.completed:return
	var pivot:=CampaignBossPressure.floor_pivot(w)
	if pivot.x<view.camera_x-192. or pivot.x>view.camera_x+view.scene_w+192.:return
	var moving:=motion_enabled(view)
	var index:=body_frame(w,moving)
	var drawing: Dictionary=view.catalogue.pose("root-engine",index.x,index.y)
	if not w.completed and not bool(w.boss.engaged):
		if draw_reveal(view,drawing,pivot,moving)>=.92:
			draw_rig(view,pivot,index.x%4)
			draw_engine(view,moving)
		return
	var tint:=Color.WHITE
	if w.completed:tint=Color.WHITE.lerp(Color("957b6c"),smoothstep(.65,1.65,collapse_clock(w)))
	view.draw_pose(drawing,pivot,CampaignBossPressure.sprite_facing(w),CampaignBossPressure.BODY_SCALE,tint)
	if w.completed:
		if moving and collapse_clock(w)<CampaignBossPressure.COLLAPSE_BEATS[0]:draw_rig(view,pivot,2)
		draw_collapse_parts(view,moving)
		return
	draw_rig(view,pivot,index.x%4)
	draw_engine(view,moving)

static func draw_rig(view,pivot: Vector2,pose: int) -> void:
	var w=view.world
	var phase:=int(w.boss.phase)
	var direction:=float(CampaignBossPressure.sprite_facing(w))
	var charging:=float(w.boss.get("dash",0.))>0.
	for side in [-1.,1.]:
		var handed: float=side*direction
		var back: bool=float(side)>0.
		var shoulder:=Vector2(91.,-166.) if back else Vector2(-96.,-175.)
		if phase==3:shoulder=CHARGE_RIG[int(back)]
		var shoulder_x:=pivot.x+direction*shoulder.x
		var shoulder_y:=pivot.y+shoulder.y+8.*float(pose==1)
		if charging:shoulder_y+=14.
		draw_piece(view,Vector2(shoulder_x,shoulder_y),phase+9,handed,0.,Color("b49c84") if back else Color.WHITE,1.14)
		var tread_x:=pivot.x+handed*(91. if back else 77.)
		var support: float=w.floor_at(tread_x)
		if not CampaignGround.has_floor(support):continue
		# The toe sole, not the texture rectangle, lands on its own local floor.
		var tread_growth:=.96 if back else 1.10
		draw_piece(view,Vector2(tread_x,support-24.*tread_growth),14 if phase==3 else 13,handed,0.,Color("b49c84") if back else Color.WHITE,tread_growth)

static func draw_reveal(view,drawing: Dictionary,pivot: Vector2,moving: bool) -> float:
	var entering: bool=view.host.get("presentation_stage")=="boss_reveal"
	var progress:=0.
	if entering:progress=clampf(float(view.host.presentation_time)/1.30,0.,1.) if moving else 1.
	var scale:=CampaignBossPressure.BODY_SCALE
	var size: Vector2=Vector2(drawing.size)*scale
	var offset: Vector2=Vector2(drawing.offset)*scale
	var shown:=roundf(lerpf(64.*scale,size.y,smoothstep(0.,1.,progress)))
	var texture: Texture2D=drawing.texture
	var source:=texture.get_size()
	var foot: Vector2=view.at(pivot)
	var tint:=Color("938987").lerp(Color.WHITE,progress)
	view.draw_texture_rect_region(texture,Rect2(foot+(offset+Vector2(0.,size.y-shown)).round(),Vector2(size.x,shown)),Rect2(Vector2.ZERO,Vector2(source.x,source.y*shown/size.y)),tint)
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
	if phase<3:
		var armed:=CampaignBossPressure.active_port(w) if float(w.boss.windup)>0. else -1
		for i in 2:
			var point:=CampaignBossPressure.port_point(w,i)
			var hp:=int(ports[i]) if phase==1 else 0
			draw_piece(view,point,2 if hp<=0 else (1 if armed==i else 0))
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
		draw_piece(view,core,9 if phase==3 else 5)
		return
	draw_piece(view,core,SHUTTER_CELS[phase-1])
	var impact:=float(w.boss.clock)-float(w.boss.get("shield_contact",-5.))
	if not CampaignBossPressure.vulnerable(w) and impact<.18:
		var side: float=w.boss.get("shield_side",-1.)
		var scatter:=12.+(floorf(impact*35.)*4. if moving else 0.)
		draw_sparks(view,view.at(core)+Vector2(side*(35.+scatter),-6.))

static func draw_piece(view,origin: Vector2,cel: int,flip: float=1.,angle: float=0.,tint: Color=Color.WHITE,growth: float=CampaignBossPressure.BODY_SCALE) -> void:
	prewarm()
	if fittings==null:return
	var source:=Rect2(Vector2(cel%SHEET_COLUMNS,floori(float(cel)/SHEET_COLUMNS))*CELL,Vector2.ONE*CELL)
	view.draw_set_transform(view.at(origin).round(),angle,Vector2(flip*growth,growth))
	view.draw_texture_rect_region(fittings,Rect2(Vector2.ONE*(-CELL*.5),Vector2.ONE*CELL),source,tint)
	view.draw_set_transform(Vector2.ZERO)

static func draw_port_drop(view,index: int,moving: bool) -> void:
	var w=view.world
	var contact: Vector2=w.boss.get("port_drop_"+str(index),Vector2.INF)
	if not contact.is_finite():return
	var elapsed:=float(w.boss.clock)-float(w.boss.get("port_fall_"+str(index),0.))
	var side:=-1. if index==0 else 1.
	var progress:=clampf(elapsed/.63,0.,1.) if moving else 1.
	var x:=contact.x+side*42.*progress
	var home_y: float=w.floor_at(x)-14.
	var point:=Vector2(x,lerpf(contact.y,home_y,progress*progress))
	draw_piece(view,point,6,side,side*progress*.21*(1.-progress),Color("c6a99b"),1.16)

static func draw_collapse_parts(view,moving: bool) -> void:
	var w=view.world
	var t:=collapse_clock(w)
	var pivot:=CampaignBossPressure.floor_pivot(w)
	var armour_time:=t-CampaignBossPressure.COLLAPSE_BEATS[0]
	if armour_time>=0.:
		var phase:=clampf(armour_time/.82,0.,1.) if moving else 1.
		for side in [-1.,1.]:
			var handed: float=float(side)*CampaignBossPressure.sprite_facing(w)
			var start: Vector2=CHARGE_RIG[int(float(side)>0.)]
			var start_x:=absf(start.x)
			var start_y:=start.y
			var x: float=pivot.x+handed*lerpf(start_x,139.,phase)
			var terrain: float=w.floor_at(x)-14.
			var y:=lerpf(pivot.y+start_y,terrain,phase*phase)-sin(phase*PI)*18.
			draw_piece(view,Vector2(x,y),12 if phase<.7 else 6,handed,handed*sin(phase*PI)*.42,Color.WHITE,lerpf(1.14,1.5,phase))
			if moving and phase<.42:draw_sparks(view,view.at(Vector2(x,y))-Vector2(handed*12.,7.))
	var core_time:=t-CampaignBossPressure.COLLAPSE_BEATS[1]
	var shed_start:=CampaignBossPressure.core_point(w)+Vector2(0.,22.)
	if moving and core_time<0.:
		var neck:=CampaignBossPressure.core_point(w).lerp(shed_start,clampf(1.+core_time/.64,0.,1.))
		draw_piece(view,neck,9 if w.boss.get("defeat_core_exposed",false) else 8)
	if core_time>=0.:
		var phase:=clampf(core_time/.76,0.,1.) if moving else 1.
		var x:=pivot.x+80.*phase*float(CampaignBossPressure.sprite_facing(w))
		var y: float=lerpf(shed_start.y,w.floor_at(x)-12.,phase*phase)
		var heat:=smoothstep(.6,1.25,core_time)
		draw_piece(view,Vector2(x,y),7,1.,0.,Color.WHITE.lerp(Color("8d7771"),heat))
		if moving and phase<.36:draw_sparks(view,view.at(Vector2(x,y))-Vector2(5.,14.))
	var dust_time:=t-CampaignBossPressure.COLLAPSE_BEATS[2]
	if moving and dust_time>=0. and dust_time<.48:
		var spread:=dust_time/.48
		for i in range(-4,5):
			var x:=pivot.x+i*29.*spread
			var from_floor: float=w.floor_at(x)-sin(spread*PI)*float(8+absi(i)*4)
			var p: Vector2=view.at(Vector2(x,from_floor))
			view.draw_rect(Rect2(p,Vector2(4.+absi(i),3.)),Color(.72,.57,.43,1.-spread))

static func draw_sparks(view,point: Vector2) -> void:
	view.draw_rect(Rect2(point+Vector2(-3.,-3.),Vector2(6.,6.)),LIGHT)
	view.draw_rect(Rect2(point+Vector2(6.,-9.),Vector2(4.,3.)),EDGE)
	view.draw_rect(Rect2(point+Vector2(-10.,-7.),Vector2(3.,3.)),EMBER)
	view.draw_rect(Rect2(point+Vector2(-6.,8.),Vector2(3.,4.)),EDGE)
	view.draw_rect(Rect2(point+Vector2(8.,4.),Vector2(4.,3.)),EMBER)

static func draw_floor(view) -> void:
	var w=view.world
	if w.section!="arena" or not bool(w.boss.active) or not bool(w.boss.engaged):return
	var warning:=float(w.boss.get("beam_warning",0.))
	var eruption:=float(w.boss.get("eruption",0.))
	if warning>0. or eruption>0.:draw_eruption(view,warning,eruption)
	var echo:=float(w.boss.get("echo_wait",0.))>0.
	var charge:=CampaignBossPressure.dash_warning(w)
	if not echo and not charge and not CampaignBossPressure.wave_warning(w):return
	var direction:=float(w.boss.get("echo_direction",-1.)) if echo else CampaignBossPressure.lane_direction(w)
	var start:=float(w.boss.x)+direction*CampaignBossPressure.WAVE_OFFSET
	var finish:=start+direction*CampaignBossPressure.WAVE_SPEED*CampaignBossPressure.WAVE_LIFE
	if charge:
		start=float(w.boss.x)-direction*CampaignBossPressure.DASH_RADIUS
		finish=CampaignBossPressure.dash_destination(w,direction)+direction*CampaignBossPressure.DASH_RADIUS
	draw_lane(view,start,finish,direction,charge,echo)

static func draw_lane(view,start: float,finish: float,direction: float,charge: bool,echo: bool) -> void:
	var left:=maxf(0.,maxf(minf(start,finish),view.camera_x))
	var right:=minf(view.world.length(),minf(maxf(start,finish),view.camera_x+view.scene_w))
	var step:=24 if charge else 28
	for i in range(ceili(left/step),floori(right/step)+1):
		var x:=float(i*step)
		var point: Vector2=view.at(Vector2(x,view.world.floor_at(x)-5.)).round()
		if charge:
			view.draw_rect(Rect2(point+Vector2(-8.,0.),Vector2(16.,5.)),Color("5d3435"))
			view.draw_rect(Rect2(point+Vector2(-5.*direction,-3.),Vector2(10.,3.)),EMBER)
			view.draw_rect(Rect2(point+Vector2(4.*direction,-1.),Vector2(4.,5.)),EDGE)
		else:
			var ink:=Color("a9d6e6") if echo else EDGE
			view.draw_rect(Rect2(point-Vector2(5.,3.),Vector2(10.,3.)),ink)
			if echo:view.draw_rect(Rect2(point+Vector2(-3.,2.),Vector2(6.,2.)),ink)

static func draw_eruption(view,warning: float,eruption: float) -> void:
	var x:=float(view.world.boss.beam_x)
	var radius:=CampaignBossPressure.ERUPTION_RADIUS
	if x+radius<view.camera_x or x-radius>view.camera_x+view.scene_w:return
	var progress:=1.-warning/maxf(.1,float(view.world.boss.get("beam_duration",CampaignBossPressure.ERUPTION_WARNING)))
	var moving:=motion_enabled(view)
	for i in range(-8,9):
		var root_x:=x+i*radius/8.
		var point: Vector2=view.at(Vector2(root_x,view.world.floor_at(root_x))).round()
		var edge:=absi(i)==8
		view.draw_rect(Rect2(point+Vector2(-5.,-5.),Vector2(11.,10.)),VOID)
		view.draw_rect(Rect2(point+Vector2(-5.,-7.),Vector2(11.,4.)),EDGE if edge or progress>=float(absi(i))/8. else EMBER)
		if edge:
			view.draw_rect(Rect2(point+Vector2(-3.,-22.),Vector2(6.,17.)),VOID)
			view.draw_rect(Rect2(point+Vector2(-1.,-19.),Vector2(3.,14.)),LIGHT)
		if eruption<=0. or edge or posmod(i,2)==1:continue
		var height:=CampaignBossPressure.ERUPTION_HEIGHT*(.87+float(posmod(i,3))*.065)
		if moving and eruption<.09:height*=.9
		var lean:=-1. if posmod(i,4)==0 else 1.
		view.draw_set_transform(point+Vector2(0.,1.),0.,Vector2(lean,roundf(height)))
		view.draw_colored_polygon(root_rind,VOID)
		view.draw_colored_polygon(root_fibre,EMBER)
		view.draw_rect(Rect2(1.,-.64,3.,.34),EDGE)
		view.draw_set_transform(Vector2.ZERO)
		if eruption>.12:draw_sparks(view,point+Vector2(lean*13.,-height*.83).round())

static func draw_lanterns(view) -> void:
	var w=view.world
	if w.section!="arena":return
	for i in LANTERNS.size():
		var x: float=LANTERNS[i]
		if x<view.camera_x-24. or x>view.camera_x+view.scene_w+24.:continue
		var base: Vector2=view.at(Vector2(x,w.floor_at(x))).round()
		var lit: bool=w.completed and (w.state=="complete" or w.victory_time>=CampaignBossPressure.LANTERN_BEATS[LANTERN_ORDER[i]])
		view.draw_rect(Rect2(base+Vector2(-10.,-5.),Vector2(20.,5.)),VOID)
		view.draw_rect(Rect2(base+Vector2(-4.,-50.),Vector2(8.,46.)),VOID)
		view.draw_rect(Rect2(base+Vector2(-2.,-48.),Vector2(3.,43.)),COPPER)
		var head:=base-Vector2(0.,53.)
		if lit:
			view.draw_rect(Rect2(head-Vector2(18.,17.),Vector2(36.,33.)),Color("e5a96322"))
			view.draw_rect(Rect2(head-Vector2(14.,20.),Vector2(28.,39.)),Color("e5a96322"))
		view.draw_rect(Rect2(head-Vector2(8.,12.),Vector2(16.,24.)),VOID)
		view.draw_rect(Rect2(head-Vector2(11.,10.),Vector2(22.,4.)),COPPER)
		view.draw_rect(Rect2(head+Vector2(-9.,8.),Vector2(18.,4.)),COPPER)
		view.draw_rect(Rect2(head-Vector2(6.,6.),Vector2(12.,14.)),LIGHT if lit else ASH)
		view.draw_rect(Rect2(head-Vector2(1.,6.),Vector2(2.,14.)),COPPER)
		if lit:view.draw_rect(Rect2(base+Vector2(-13.,-3.),Vector2(26.,3.)),Color("e5a96370"))
