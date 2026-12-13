class_name CampaignHive
extends RefCounted

const KIND := "hive"
const SECTIONS := {"quay":5650., "relay":6900.}
const HP := 8
const WINDUP := .84
const DROP_INTERVAL := .36
const PASS_SPEED := 212.
const BLAST_RADIUS := 72.
const GRAVITY := 690.
const DEATH_REVISION := 1
const STUMBLE_SECONDS := .32
const CONTACT_SECONDS := .38
const DEATH_GRAVITY := 880.
const PIT_EXIT_DEPTH := 420.
const DEATH_FALL_LIMIT := 8.
const DEFEAT_ART=preload("res://scripts/m1_hive_defeat_art.gd")

static func number(e: Dictionary,key: String,fallback: float=0.) -> float:
	var value=e.get(key,fallback)
	return float(value) if typeof(value) in [TYPE_FLOAT,TYPE_INT] and is_finite(float(value)) else fallback

static func live_foot_offset() -> float:
	# The original live sheet uses an optical root; the authored defeat strip
	# uses the actual footprint. Convert once, never recenter individual cels.
	var neutral: Dictionary=ART.data.frames[0]
	return (float(neutral.rect[3])-float(neutral.pivot[1]))*float(ART.data.scale)

static func disarm(e: Dictionary) -> void:
	e.windup=0.;e.drops_left=0;e.drop_clock=0.

static func begin_death(w,e: Dictionary) -> void:
	if str(e.get("kind",""))!=KIND or not bool(e.get("defeated",false)):return
	if int(e.get("hive_death_revision",0))==DEATH_REVISION:return
	e.hive_last_live=live_frame(e,true)
	disarm(e)
	var age:=clampf(number(e,"dead_age"),0.,60.)
	var from_y:=number(e,"y")+live_foot_offset()
	e.hive_death_revision=DEATH_REVISION;e.dead_age=age
	e.hive_death_phase="stumble" if age<STUMBLE_SECONDS else "fall"
	e.hive_death_vy=0.;e.hive_death_vx=clampf(number(e,"pass_dir"),-1.,1.)*28.
	e.hive_contact_age=0.;e.hive_contact_pulse=false
	e.hive_wreck=false
	# Older saves contain only dead_age and the original hovering root. Preserve
	# their former fall position, settle safely and never replay a late sound.
	e.hive_crash_emitted=age>0.
	e.y=from_y
	if age>0.:
		var to_y:=from_y+640.*age*age
		var surface: float=w.crossing_floor(float(e.x),from_y,to_y,1280.*age,false)
		if CampaignGround.has_floor(surface) and to_y>=surface:
			land(w,e,surface)
		else:
			e.y=to_y;e.hive_death_vy=minf(1600.,1280.*age)
			if pit_exited(w,e):e.hive_death_phase="gone"
	else:
		var bottom:=from_y+DEFEAT_ART.support(0)
		var surface: float=w.crossing_floor(float(e.x),bottom,bottom,0.,false)
		if CampaignGround.has_floor(surface) and bottom>=surface:land(w,e,surface)

static func land(w,e: Dictionary,surface: float) -> void:
	e.y=surface;e.hive_death_phase="grounded";e.hive_death_vy=0.;e.hive_death_vx=0.;e.hive_wreck=true
	e.hive_contact_age=CONTACT_SECONDS if bool(e.hive_crash_emitted) else 0.
	if not bool(e.hive_crash_emitted):
		e.hive_crash_emitted=true;e.hive_contact_pulse=true
		w.pending_events.append("hive_crash")

static func pit_exited(w,e: Dictionary) -> bool:
	if CampaignGround.has_floor(w.floor_at(float(e.x),float(e.y))):return false
	var lip:=0.
	for pit in w.pits:
		if float(e.x)>pit.x and float(e.x)<pit.y:
			lip=maxf(w.floor_at(pit.x),w.floor_at(pit.y));break
	return float(e.y)>lip+PIT_EXIT_DEPTH

static func step_death(w,e: Dictionary,dt: float) -> void:
	if not bool(e.get("defeated",false)) or str(e.get("kind",""))!=KIND:return
	begin_death(w,e)
	if dt<=0. or not is_finite(dt):return
	var before:=number(e,"dead_age")
	var old_support: float=DEFEAT_ART.support(death_frame(e))
	e.dead_age=before+dt
	var phase:=str(e.hive_death_phase)
	if phase=="gone":return
	if phase=="grounded":
		var support: float=w.crossing_floor(float(e.x),float(e.y)-.01,float(e.y)+.01,0.,false)
		if CampaignGround.has_floor(support) and absf(support-float(e.y))<.1:
			e.hive_contact_age=number(e,"hive_contact_age")+dt;return
		# A vanished one-way deck is not an invisible floor for a wreck.
		e.hive_death_phase="fall";e.hive_death_vy=0.;e.hive_contact_pulse=false
		phase="fall"
	var fall_dt:=dt
	if phase=="stumble":
		var held:=minf(dt,maxf(0.,STUMBLE_SECONDS-before))
		e.x=float(e.x)+number(e,"hive_death_vx")*held
		fall_dt-=held
		if fall_dt<=0.:
			var bottom:=float(e.y)+DEFEAT_ART.support(death_frame(e))
			var surface: float=w.crossing_floor(float(e.x),float(e.y)+old_support,bottom,0.,false)
			if CampaignGround.has_floor(surface) and bottom>=surface:land(w,e,surface)
			return
		e.hive_death_phase="fall"
	var old_y:=float(e.y)
	var old_vy:=number(e,"hive_death_vy")
	e.x=float(e.x)+number(e,"hive_death_vx")*fall_dt
	var next_y:=old_y+old_vy*fall_dt+.5*DEATH_GRAVITY*fall_dt*fall_dt
	e.hive_death_vy=old_vy+DEATH_GRAVITY*fall_dt
	var new_support: float=DEFEAT_ART.support(death_frame(e))
	var surface: float=w.crossing_floor(float(e.x),old_y+old_support,next_y+new_support,float(e.hive_death_vy),false)
	if CampaignGround.has_floor(surface) and next_y+new_support>=surface:
		land(w,e,surface)
		return
	e.y=next_y
	if pit_exited(w,e) or float(e.dead_age)>DEATH_FALL_LIMIT:e.hive_death_phase="gone"

static func death_visible(e: Dictionary) -> bool:
	return str(e.get("hive_death_phase",""))!="gone"

static func death_frame(e: Dictionary,moving: bool=true) -> int:
	var phase:=str(e.get("hive_death_phase","stumble"))
	if phase=="grounded":
		if not moving:return 11
		var contact:=maxf(0.,number(e,"hive_contact_age"))
		return 8 if contact<.07 else (9 if contact<.14 else (10 if contact<.23 else 11))
	if bool(e.get("hive_wreck",false)):return 11
	if not moving:return 4
	var age:=maxf(0.,number(e,"dead_age"))
	if phase=="stumble":return 0 if age<.07 else (1 if age<.14 else (2 if age<.23 else 3))
	var falling:=maxf(0.,age-STUMBLE_SECONDS)
	return 4 if falling<.075 else (5 if falling<.15 else (6 if falling<.23 else 7))

static func step(w, e: Dictionary, dt: float) -> void:
	if bool(e.get("defeated",false)):return
	var home: Vector2=e.home
	var age: float=e.age
	var goal: float=clampf(w.player.x,home.x-170.,home.x+170.)
	var left: int=int(e.get("drops_left",0))
	if left==0 and float(e.windup)<=0.:
		e.x=move_toward(float(e.x),goal+sin(age*1.7)*100.,dt*104.)
	elif left>0:
		e.x=move_toward(float(e.x),float(e.pass_end),dt*PASS_SPEED)
	e.y=home.y+sin(age*2.4)*12.
	if left>0:
		e.drop_clock=float(e.drop_clock)-dt
		if float(e.drop_clock)<=0.:
			drop(w,e)
			e.drops_left=left-1
			e.drop_clock=DROP_INTERVAL
			if left==1:e.wait=2.6
		return
	if float(e.windup)>0.:
		e.windup=maxf(0.,float(e.windup)-dt)
		if float(e.windup)<=0.:
			e.attacks=int(e.attacks)+1
			e.drops_left=3
			e.drop_clock=0.
		return
	e.wait=maxf(0.,float(e.wait)-dt)
	if float(e.wait)<=0. and absf(w.player.x-float(e.x))<445.:
		var dir:=1. if w.player.x>=float(e.x) else -1.
		e.pass_end=float(e.x)+dir*PASS_SPEED*(DROP_INTERVAL*2.+.12)
		e.pass_dir=dir
		e.windup=WINDUP
		w.pending_events.append("hive_ready")

static func drop(w,e: Dictionary) -> void:
	if bool(e.get("defeated",false)):return
	var origin:=Vector2(float(e.x),float(e.y)+4.)
	w.bullets.append({"p":origin,"v":Vector2(48.*float(e.pass_dir),95.),"owner":"enemy",
		"age":0.,"life":2.5,"kind":"honeycomb","damage":1,"pierce":0,"hit":[]})
	w.pending_events.append("hive_drop")

static func step_comb(w, b: Dictionary, dt: float) -> void:
	var old: Vector2=b.p
	b.age=float(b.age)+dt
	b.v=Vector2(b.v)+Vector2(0.,GRAVITY*dt)
	b.p=old+Vector2(b.v)*dt
	var surface: float=w.crossing_floor(float(b.p.x),old.y+8.,float(b.p.y)+8.,float(b.v.y),false)
	var landed: bool=CampaignGround.has_floor(surface) and float(b.p.y)+8.>=surface
	if not landed and not CampaignRoutes.solid_at(w,b.p):return
	if landed:b.p.y=surface
	var p: Vector2=b.p
	w.blasts.append({"p":p,"age":0.,"life":.52,"radius":BLAST_RADIUS,"color":"ffc25e","kind":"honeycomb"})
	b.age=99.
	var center: Vector2=w.player_hit_center()
	if absf(center.x-p.x)<BLAST_RADIUS and absf(center.y-p.y)<55.:
		w.damage_player("explosion")
	w.pending_events.append("hive_splash")

const ART=preload("res://assets/MISSION1-HIVE-PROVENANCE.json")
const SHEET=preload("res://assets/mission1-hive.png")
static var cels: Dictionary={}

static func death_pose(frame: int) -> Dictionary:
	return DEFEAT_ART.pose(clampi(frame,0,11))

static func pose(frame: int) -> Dictionary:
	if not cels.has(frame):
		var is_bee:=frame==6
		var source: Dictionary={} if is_bee else ART.data.frames[frame]
		var b: Array=ART.data.bee if is_bee else source.rect
		var region:=Rect2(b[0],b[1],b[2],b[3])
		var texture: Texture2D
		if is_bee:
			texture=RunnerSourcePixels.render_cell(SHEET.resource_path,Rect2i(region))
		else:
			var atlas:=AtlasTexture.new();atlas.atlas=SHEET;atlas.region=region;atlas.filter_clip=true
			texture=atlas
		var scale:=.25 if is_bee else float(ART.data.scale)
		var origin:=region.size*.5 if is_bee else Vector2(source.pivot[0],source.pivot[1])
		cels[frame]={"texture":texture,"offset":-origin*scale,"size":region.size*scale}
	return cels[frame]

static func live_frame(e: Dictionary,moving: bool) -> int:
	if int(e.get("drops_left",0))>0:return 4 if float(e.get("drop_clock",0.))>.1 else 5
	if float(e.get("windup",0.))>0.:return 3
	return posmod(int(number(e,"age")*13.),3) if moving else 0

static func draw_hive(view,e: Dictionary,p: Vector2) -> void:
	var moving: bool=view.host.motion_enabled and not view.host.options.reduced_motion
	var age: float=e.age
	if bool(e.defeated):
		if not death_visible(e):return
		var frame:=death_frame(e,moving)
		if frame==0:
			var last_cel:=clampi(int(e.get("hive_last_live",0)),0,5)
			view.draw_pose(pose(last_cel),p-Vector2(0.,live_foot_offset()))
		else:view.draw_pose(death_pose(frame),p)
		draw_defeat_effects(view,e,p,moving)
		return
	view.draw_pose(pose(live_frame(e,moving)),p)
	for i in 2:
		var angle: float=age*4.+PI*i if moving else PI*.2+PI*i
		var orbit:=Vector2(cos(angle)*64.,-35.+sin(angle)*28.)
		view.draw_pose(pose(6),p+orbit,-1 if sin(angle)>0. else 1)
	view.small_health(view.at(p+Vector2(-32.,-153.)),64.,float(e.hp)/float(e.max_hp))

static func draw_defeat_effects(view,e: Dictionary,p: Vector2,moving: bool) -> void:
	var age:=number(e,"dead_age")
	var contact:=number(e,"hive_contact_age")
	var grounded:=str(e.get("hive_death_phase",""))=="grounded"
	if moving and not grounded and age>=.14 and age<.32:
		var split:=(age-.14)/.18
		var spindle: Vector2=view.at(p+Vector2(0.,-109.))
		for i in 6:
			var ray:=Vector2.from_angle(-PI+PI*float(i)/5.)
			var end: Vector2=spindle+ray*(7.+split*(20.+5.*(i%2)))+Vector2(0.,split*split*14.)
			view.draw_line((end-ray*5.).round(),end.round(),Color("ffcb6a"),2.)
			view.draw_rect(Rect2(end.round(),Vector2(2.,2.)),Color("fff7d1"))
	if moving and age<.46:
		var split:=clampf(age/.46,0.,1.)
		for index in 3:
			var side: float=-1. if index!=1 else 1.
			var flight:=Vector2(side*(18.+float(index)*9.+split*88.),-47.-float(index)*15.-split*57.)
			var point:=Vector2(p.x,p.y-number(e,"hive_death_vy")*age*.46)+flight
			view.draw_pose(pose(6),point,-1 if side>0. else 1,.68,Color(1.,1.,1.,1.-smoothstep(.70,1.,split)))
	if moving and not grounded and age>.22:
		for index in 5:
			var t:=fposmod(age-.22+float(index)*.059,.37)/.37
			var smoke: Vector2=view.at(p+Vector2(-16.-t*34.+index*6.,-80.-t*48.))
			MissionHiveDefeatArt.draw_particle(view,MissionHiveDefeatArt.Particle.SMOKE,t,smoke,
				Vector2(25.,23.)*(1.+t*.45),(1.-t)*.72)
		var surface: float=view.world.floor_at(p.x)
		var floor_y: float=view.at(Vector2(p.x,surface)).y if CampaignGround.has_floor(surface) else INF
		for i in 4:
			var fall:=fposmod(age+float(i)*.12,.44)/.44
			var drop: Vector2=view.at(p+Vector2(-18.+float(i)*11.+5.*fall,-30.+fall*fall*56.))
			if drop.y>floor_y:continue
			MissionHiveDefeatArt.draw_particle(view,MissionHiveDefeatArt.Particle.HONEY,minf(fall,.49),drop,
				Vector2(16.,21.),.92)
	if bool(e.get("hive_contact_pulse",false)) and contact<.30:
		for side in [-1.,1.]:
			var t:=contact/.30 if moving else .15
			var impact: Vector2=view.at(p)+Vector2(side*(18.+t*41.),0.)
			MissionHiveDefeatArt.draw_particle(view,MissionHiveDefeatArt.Particle.DUST,t,impact,
				Vector2(40.+t*17.,23.+t*8.),(1.-contact/.30)*.72)
		if moving:
			MissionHiveDefeatArt.draw_particle(view,MissionHiveDefeatArt.Particle.HONEY,
				.5+contact/.6,view.at(p)-Vector2(0.,12.),Vector2(35,26),(1.-contact/.30)*.74)

static func draw_warning(view,e: Dictionary) -> void:
	if bool(e.get("defeated",false)):return
	var clock: float=e.windup
	var color:=Color("efab4b");color.a=.6+(.4*(1.-clock/WINDUP))
	for i in 3:
		var fall_x: float=move_toward(number(e,"x"),number(e,"pass_end",number(e,"x")),PASS_SPEED*float(i)*DROP_INTERVAL)+number(e,"pass_dir")*35.
		var ground: float=view.world.floor_at(fall_x)
		if not CampaignGround.has_floor(ground):continue
		var a: Vector2=view.at(Vector2(fall_x,ground))
		view.draw_rect(Rect2(a.x-BLAST_RADIUS,a.y-4.,BLAST_RADIUS*2.,4.),Color("754836"))
		view.draw_rect(Rect2(a.x-BLAST_RADIUS,a.y-6.,BLAST_RADIUS*2.,2.),color)
		for side in [-1.,1.]:
			var lip:=a+Vector2(side*BLAST_RADIUS,-6.)
			view.draw_line(lip,lip+Vector2(-side*7.,-9.),color,2.)
		var centre:=a-Vector2(0.,18.)
		view.draw_polyline(PackedVector2Array([centre+Vector2(-8,-2),centre+Vector2(-4,5),centre+Vector2(4,5),centre+Vector2(8,-2),centre+Vector2(4,-9),centre+Vector2(-4,-9),centre+Vector2(-8,-2)]),color,2.)
	view.caption("!",view.at(Vector2(float(e.x)-4.,float(e.y)-165.)),21)
