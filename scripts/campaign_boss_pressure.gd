class_name CampaignBossPressure
extends RefCounted

const MAX_HP := 202.5
const PREVIOUS_MAX_HP := 270.
const LEGACY_MAX_HP := 90.
const PHASE_TWO_HP := 135.
const PHASE_THREE_HP := 67.5
const BODY_SCALE := 1.5
const ART_REGISTRATION = preload("res://assets/m1-root-engine-body-PROVENANCE.json")
const HULL_AXES := Vector2(106.,77.)*BODY_SCALE
const CORE_RADIUS := 30.*BODY_SCALE
const PORT_RADIUS := 24.*BODY_SCALE
const DASH_SPEED := 510.
const DASH_TIME := .95
const DASH_WINDUP := 1.04
const DASH_RADIUS := 118.
const DASH_CLEARANCE := 80.
const DASH_MIN_X := 1890.
const CORE_RECOVERY := 1.25
const PORT_WINDUP := .80
const PORT_SPEED := 265.
const PORT_LIFE := 2.
const PORT_SPREAD := [-.24,-.12,0.,.12,.24]
const ECHO_DELAY := .77
const ECHO_RECOVERY := 1.10
const WAVE_SPEED := 320.
const WAVE_OFFSET := 101.
const WAVE_LIFE := 2.65
const ERUPTION_WARNING := 1.05
const ERUPTION_FOLLOWUP_NOTICE := .92
const ERUPTION_TIME := .26
const ERUPTION_RADIUS := 90.
const ERUPTION_HEIGHT := 106.
const ERUPTION_GAP := .30
const ROOT_RECOVERY := 2.35
const VICTORY_SECONDS := 3.
const COLLAPSE_BEATS := [.24, .64, 1.28]
const LANTERN_BEATS := [1.76, 2.10, 2.48]
# The service alcove is outside the main charge lane, reachable on foot by
# every hero. The station refills only the low sidearm, never premium ammo.
const SUPPLY_X := 1670.
const SUPPLY_LOW := 14
const SUPPLY_GUIDANCE := 10
const SUPPLY_ROUNDS := 32
const SUPPLY_RECHARGE := [2.2, 2.6, 3.]

static func initial_state(x: float) -> Dictionary:
	return {
		"active":false, "engaged":false, "hp":MAX_HP, "max_hp":MAX_HP,
		"x":x, "y":0., "clock":0., "attack":0, "windup":0., "wait":1.4, "phase":1,
		"supply_cooldown":0., "strips_left":0, "root_open":0.
	}

static func phase_for(hp: float) -> int:
	return 1+int(hp<PHASE_TWO_HP)+int(hp<PHASE_THREE_HP)

static func migrate_saved_state(boss: Dictionary) -> void:
	var saved_max:=float(boss.get("max_hp",0.))
	if saved_max in [LEGACY_MAX_HP,PREVIOUS_MAX_HP] and typeof(boss.get("hp")) in [TYPE_INT,TYPE_FLOAT]:
		boss.hp=clampf(float(boss.hp),0.,saved_max)*MAX_HP/saved_max
		boss.max_hp=MAX_HP
		boss.phase=phase_for(float(boss.hp))
	if int(boss.get("phase",1))==2 and not boss.has("strips_left"):
		# Let an old in-flight warning finish at its saved position. It was the
		# only strip in that cadence and now leads to the same punish window.
		var had_strip:=float(boss.get("beam_warning",0.))>0. or float(boss.get("eruption",0.))>0.
		boss.strips_left=1 if had_strip else 0
		boss.root_open=0. if had_strip else maxf(0.,float(boss.get("wait",0.))-.8)
		boss.windup=0.
	if float(boss.get("dash",0.))>0. and float(boss.x)<DASH_MIN_X:
		boss.dash=0.
		boss.recover=CORE_RECOVERY

static func vulnerable(w) -> bool:
	var boss: Dictionary=w.boss
	if float(boss.get("shift_pause",0.))>0. or float(boss.get("dash",0.))>0.:
		return false
	return int(boss.phase)!=2 or float(boss.get("root_open",0.))>0.

static func core_exposed(w) -> bool:
	if not vulnerable(w):return false
	match int(w.boss.phase):
		1:
			return float(w.boss.wait)>.8 or float(w.boss.get("port_open",0.))>0. or not w.boss.get("ports",[3,3]).any(func(hp):return int(hp)>0)
		2:
			return true
	return float(w.boss.get("recover",0.))>0.

static func hud_cue(w) -> String:
	var boss: Dictionary=w.boss
	if float(boss.get("beam_warning",0.))>0. or float(boss.get("eruption",0.))>0.:
		return "boss_beam_move"
	if float(boss.get("echo_wait",0.))>0.:return "boss_echo"
	if float(boss.windup)>0.:
		if int(boss.phase)==1 and int(boss.get("ports",[3,3])[active_port(w)])>0:return "boss_port_cover"
		if wave_warning(w):return "boss_wave_jump"
		if dash_warning(w):return "boss_dash"
		return "boss_warning"
	if core_exposed(w):return "boss_core"
	return ""

static func step(w,dt: float) -> void:
	var boss: Dictionary=w.boss
	if not bool(boss.active) or not bool(boss.engaged):return
	step_supply(w,dt)
	boss.clock=float(boss.clock)+dt
	var phase:=phase_for(float(boss.hp))
	if phase>int(boss.phase) and float(boss.clock)>.05:on_phase_change(w,int(boss.phase),phase)
	boss.phase=phase
	boss.port_open=maxf(0.,float(boss.get("port_open",0.))-dt)
	if motion(w,dt):return
	if phase==1:boss.x=w.length()-420.+sin(float(boss.clock)*.65)*48.
	boss.y=w.floor_at(float(boss.x))
	if phase==2:
		step_roots(w,dt)
		return
	if phase==3:step_echo(w,dt)
	if float(boss.windup)>0.:
		boss.windup=maxf(0.,float(boss.windup)-dt)
		if float(boss.windup)>0.:return
		if phase==1:
			fire_port(w)
			boss.wait=2.2
		elif attack(w):
			w.pending_events.append("boss_attack")
			boss.wait=1.15
		elif int(boss.attack)%3==1:
			fire_wave(w)
			boss.wait=.24
			boss.echo_recovery_pending=true
		else:boss.wait=.65
		boss.attack=int(boss.attack)+1
	else:
		boss.wait=float(boss.wait)-dt
		if float(boss.wait)<=0.:
			if phase==3:
				var wave_in_flight: bool=w.bullets.any(func(b):return b.get("boss_shot",false) and b.kind=="wave" and float(b.age)<float(b.life))
				if wave_in_flight or float(boss.get("echo_wait",0.))>0.:
					boss.wait=.12
					return
				if bool(boss.get("echo_recovery_pending",false)):
					boss.echo_recovery_pending=false
					boss.recover=ECHO_RECOVERY
					boss.wait=.35
					w.pending_events.append("boss_core_open")
					return
			arm_warning(w)

static func active_port(w) -> int:
	return posmod(int(w.boss.attack),2) if int(w.boss.phase)==1 else -1

static func fire_port(w) -> void:
	var side:=active_port(w)
	if int(w.boss.get("ports",[3,3])[side])<=0:return
	w.pending_events.append("boss_port")
	w.boss.port_flash_at=float(w.boss.clock)
	w.boss.port_flash_side=side
	var origin:=port_point(w,side)
	var heading:=port_heading(w,origin)
	for angle in PORT_SPREAD:
		w.bullets.append({"p":origin,"v":heading.rotated(angle)*PORT_SPEED,"owner":"enemy","age":0.,"kind":"seed","damage":1,"pierce":0,"hit":[],"boss_shot":true,"life":PORT_LIFE})

static func port_heading(w,origin: Vector2) -> Vector2:
	return (Vector2(w.boss.get("port_aim",w.player_hit_center()))-origin).normalized()

static func port_cover(w,shot: Dictionary,from: Vector2,to: Vector2) -> bool:
	if w.section!="arena" or shot.owner!="enemy" or shot.kind!="seed" or not shot.get("boss_shot",false):return false
	return arena_cover_contact(w,from,to).is_finite()

static func cover_contact(from: Vector2,to: Vector2,rect: Rect2) -> Vector2:
	if maxf(from.x,to.x)<rect.position.x or minf(from.x,to.x)>rect.end.x or maxf(from.y,to.y)<rect.position.y or minf(from.y,to.y)>rect.end.y:return Vector2.INF
	if rect.has_point(from):return from
	var best:=Vector2.INF
	var previous:=Vector2(rect.position.x,rect.end.y)
	for corner: Vector2 in [rect.position,Vector2(rect.end.x,rect.position.y),rect.end,previous]:
		var hit: Variant=Geometry2D.segment_intersects_segment(from,to,previous,corner)
		if hit is Vector2 and from.distance_squared_to(hit)<from.distance_squared_to(best):best=hit
		previous=corner
	return best

static func arena_cover_contact(w,from: Vector2,to: Vector2) -> Vector2:
	var best:=Vector2.INF
	for deck: Rect2 in CampaignGround.ARENA_WALKWAYS:
		if deck not in w.platforms or w.disabled_platforms.has(deck.position.x):continue
		if maxf(from.x,to.x)<deck.position.x or minf(from.x,to.x)>deck.end.x:continue
		var hit:=cover_contact(from,to,Rect2(deck.position,Vector2(deck.size.x,24.)))
		if from.distance_squared_to(hit)<from.distance_squared_to(best):best=hit
		# Match CampaignTimberArt's two actual posts on these short decks.
		for dx in [14.,deck.size.x-26.]:
			var left: float=deck.position.x+dx
			var floor: float=w.floor_at(left+6.)
			if not CampaignGround.has_floor(floor) or floor-deck.position.y<=24.:continue
			var post:=Rect2(left,deck.position.y+16.,12.,floor-deck.position.y-22.)
			hit=cover_contact(from,to,post)
			if from.distance_squared_to(hit)<from.distance_squared_to(best):best=hit
	return best

static func port_preview_end(w,origin: Vector2,direction: Vector2) -> Vector2:
	var limit:=origin+direction*PORT_SPEED*PORT_LIFE
	var contact:=arena_cover_contact(w,origin,limit)
	if contact.is_finite():limit=contact
	# The preview is drawn in small pixel dashes. End at the first terrain
	# contact rather than projecting the fan through an intervening slope.
	var count:=maxi(1,ceili(origin.distance_to(limit)/8.))
	for i in range(1,count+1):
		var point:=origin.lerp(limit,float(i)/count)
		var floor: float=w.floor_at(point.x,point.y)
		if CampaignGround.has_floor(floor) and point.y>=floor:
			return Vector2(point.x,floor)
	return limit

static func step_roots(w,dt: float) -> void:
	var boss: Dictionary=w.boss
	if float(boss.get("beam_warning",0.))>0. or float(boss.get("eruption",0.))>0.:
		step_eruption(w,dt)
		return
	var gap:=float(boss.get("strip_gap",0.))
	if gap>0.:
		boss.strip_gap=maxf(0.,gap-dt)
		if float(boss.strip_gap)<=0.:arm_eruption(w,ERUPTION_FOLLOWUP_NOTICE)
		return
	var opening:=float(boss.get("root_open",0.))
	if opening>0.:
		boss.root_open=maxf(0.,opening-dt)
		return
	boss.wait=float(boss.wait)-dt
	if float(boss.wait)<=0.:
		boss.strips_left=2
		boss.attack=int(boss.attack)+1
		arm_eruption(w)

static func arm_eruption(w,warning: float=ERUPTION_WARNING) -> void:
	w.boss.beam_x=clampf(w.player.x,ERUPTION_RADIUS,w.length()-ERUPTION_RADIUS)
	w.boss.beam_warning=warning
	w.boss.beam_duration=warning
	w.boss.eruption_hit=false
	w.pending_events.append("boss_beam")

static func step_eruption(w,dt: float) -> void:
	var warning: float=w.boss.get("beam_warning",0.)
	var active: float=w.boss.get("eruption",0.)
	if warning<=0. and active<=0.:return
	if warning>0.:
		w.boss.beam_warning=maxf(0.,warning-dt)
		if float(w.boss.beam_warning)>0.:return
		active=maxf(0.,ERUPTION_TIME-(dt-warning))
		w.pending_events.append("boss_eruption")
	else:active=maxf(0.,active-dt)
	w.boss.eruption=active
	if active<=0.:
		w.boss.strips_left=maxi(0,int(w.boss.get("strips_left",1))-1)
		if int(w.boss.strips_left)>0.:w.boss.strip_gap=ERUPTION_GAP
		else:
			w.boss.root_open=ROOT_RECOVERY
			w.boss.wait=.45
			w.pending_events.append("boss_core_open")
		return
	if bool(w.boss.get("eruption_hit",false)):return
	if absf(w.player.x-float(w.boss.beam_x))>=ERUPTION_RADIUS:return
	if w.player.y<=w.floor_at(w.player.x)-ERUPTION_HEIGHT:return
	w.boss.eruption_hit=true
	w.damage_player("beam")

static func supply_point(w) -> Vector2:
	return Vector2(SUPPLY_X,w.floor_at(SUPPLY_X))

static func supply_ready(w) -> bool:
	return bool(w.boss.engaged) and float(w.boss.get("supply_cooldown",0.))<=0. and CampaignWeapons.sidearm_stock(w)<=SUPPLY_LOW

static func step_supply(w,dt: float) -> void:
	if w.state!="playing" or w.section!="arena" or not bool(w.boss.active) or not bool(w.boss.engaged):
		return
	w.boss.supply_cooldown=maxf(0.,float(w.boss.get("supply_cooldown",0.))-dt)
	if absf(w.player.x-SUPPLY_X)>96. or not supply_ready(w):
		return
	var point:=supply_point(w)-Vector2(0.,20.)
	if not w.touches_pickup({"id":"arena:pistol_dispenser","x":point.x,"y":point.y,"kind":"pistol_ammo"}):
		return
	CampaignWeapons.grant_sidearm(w,SUPPLY_ROUNDS)
	w.boss.supply_cooldown=SUPPLY_RECHARGE[clampi(int(w.boss.phase)-1,0,2)]
	w.notice="boss_supply_taken"
	w.notice_time=1.65
	w.pending_events.append("pickup")
	w.pending_events.append("boss_supply")

static func floor_pivot(w) -> Vector2:
	return Vector2(float(w.boss.x),float(w.boss.y))

static func socket_point(w,authored: Array) -> Vector2:
	return floor_pivot(w)+Vector2(float(authored[0])*float(sprite_facing(w)),float(authored[1]))

static func port_point(w,index: int) -> Vector2:
	return socket_point(w,ART_REGISTRATION.data.ports[index])

static func core_point(w) -> Vector2:
	return socket_point(w,ART_REGISTRATION.data.core)

static func body_point(w) -> Vector2:
	return floor_pivot(w)+Vector2(0.,-82.*BODY_SCALE)

static func hull_contact(w,from: Vector2,to: Vector2) -> bool:
	var body:=body_point(w)
	if body.x<minf(from.x,to.x)-HULL_AXES.x or body.x>maxf(from.x,to.x)+HULL_AXES.x:return false
	var a:=(from-body)/HULL_AXES
	var b:=(to-body)/HULL_AXES
	return Geometry2D.get_closest_point_to_segment(Vector2.ZERO,a,b).length_squared()<1.

static func melee_reachable(w,radius: float) -> bool:
	return absf(float(w.boss.x)-w.player.x)<radius*BODY_SCALE and absf(float(w.boss.y)-w.player.y)<86.

static func impact_path_end(w, from: Vector2, to: Vector2) -> Vector2:
	# The player's projectile ends at the broad hull. Test the aim line
	# through that hull for an exposed socket so short physics slices can
	# still reward an accurate shot before the visible impact removes it.
	if not hull_contact(w,from,to):return to
	return to+(to-from).normalized()*HULL_AXES.x*2.

static func damage_allowed(w,amount: int) -> float:
	var boss: Dictionary=w.boss
	if not vulnerable(w):
		if amount>0:shield_deflect(w,w.player.x)
		return 0.
	# A single bomb or fast burst may reach the next phase. The remaining
	# force of that same hit cannot bypass its new attack and recovery rhythm.
	var threshold:=PHASE_TWO_HP-1. if int(boss.phase)==1 else (PHASE_THREE_HP-1. if int(boss.phase)==2 else 0.)
	return clampf(float(amount),0.,maxf(0.,float(boss.hp)-threshold))

static func on_phase_change(w,old_phase: int,new_phase: int) -> void:
	if new_phase<=old_phase:return
	w.boss.beam_warning=0.
	w.boss.eruption=0.
	w.boss.strips_left=0
	w.boss.strip_gap=0.
	w.boss.root_open=0.
	w.boss.echo_wait=0.
	w.boss.echo_recovery_pending=false
	w.boss.lane_direction=0.
	w.boss.windup=0.
	w.boss.dash=0.
	w.boss.recover=0.
	w.boss.port_open=0.
	w.boss.ports=[0,0]
	w.boss.attack=1 if new_phase==3 else 0
	w.boss.shift_pause=0.75
	# The exposed window starts only after the warning has resolved.
	w.boss.wait=maxf(float(w.boss.wait),0.95)
	for bullet in w.bullets:
		if bool(bullet.get("boss_shot",false)):bullet.age=99.
	w.pending_events.append("boss_phase_"+str(new_phase))

static func hit(w,bullet: Dictionary,from: Vector2,to: Vector2) -> bool:
	var boss: Dictionary=w.boss
	if float(boss.get("shift_pause",0.))>0.:return false
	if int(boss.phase)==1:
		if float(boss.x)<minf(from.x,to.x)-HULL_AXES.x or float(boss.x)>maxf(from.x,to.x)+HULL_AXES.x:
			return false
		if not boss.has("ports"):boss.ports=[3,3]
		var path_end:=impact_path_end(w,from,to)
		for side in 2:
			var i:=1-side if from.x>float(boss.x) else side
			if int(boss.ports[i])<=0:continue
			var target:=port_point(w,i)
			if Geometry2D.get_closest_point_to_segment(target,from,path_end).distance_squared_to(target)>PORT_RADIUS*PORT_RADIUS:continue
			boss.ports[i]=maxi(0,int(boss.ports[i])-int(bullet.damage));w.damage_boss(int(bullet.damage)*2)
			w.pending_events.append("armour_hit")
			if int(boss.ports[i])==0:
				boss.port_open=1.35
				boss["port_fall_"+str(i)]=float(boss.clock)
				boss["port_drop_"+str(i)]=target
				w.award("boss:port:"+str(i),150)
				w.pending_events.append("enemy")
			return true
	return false

static func motion(w,dt: float) -> bool:
	if float(w.boss.get("shift_pause",0.))>0.:
		w.boss.shift_pause=maxf(0.,float(w.boss.shift_pause)-dt)
		return true
	if float(w.boss.get("recover",0.))>0.:
		w.boss.recover=maxf(0.,float(w.boss.recover)-dt)
		return true
	if float(w.boss.get("dash",0.))<=0.:return false
	var active_dt: float=minf(dt,float(w.boss.dash))
	w.boss.dash=maxf(0.,float(w.boss.dash)-dt)
	var from: float=w.boss.x
	var direction: float=w.boss.get("dash_direction",-1.)
	w.boss.x=dash_destination(w,direction,active_dt)
	w.boss.y=w.floor_at(float(w.boss.x))
	var nearest:=clampf(w.player.x,minf(from,float(w.boss.x)),maxf(from,float(w.boss.x)))
	if absf(w.player.x-nearest)<DASH_RADIUS and w.player.y>w.floor_at(nearest)-DASH_CLEARANCE:w.damage_player("impact")
	if absf(float(w.boss.x)-from)<active_dt*DASH_SPEED-.01:w.boss.dash=0.
	if float(w.boss.dash)<=0.:
		w.boss.recover=maxf(0.,CORE_RECOVERY-(dt-active_dt))
		w.boss.wait=maxf(float(w.boss.wait),1.15)
		w.pending_events.append("boss_core_open")
	return true

static func dash_destination(w,direction: float,seconds: float=DASH_TIME) -> float:
	return clampf(float(w.boss.x)+direction*DASH_SPEED*seconds,DASH_MIN_X,w.length()-170.)

static func lane_direction(w) -> float:
	var locked: float=w.boss.get("lane_direction",0.)
	if locked!=0.:return locked
	return -1. if w.player.x<=float(w.boss.x) else 1.

static func arm_warning(w) -> void:
	if int(w.boss.phase)==1:
		w.boss.windup=PORT_WINDUP
		w.boss.port_aim=w.player_hit_center()
		return
	if int(w.boss.attack)%3==0:w.boss.attack=int(w.boss.attack)+1
	w.boss.windup=DASH_WINDUP
	w.boss.lane_direction=0.
	var pattern: int=int(w.boss.attack)%3
	if pattern==1:w.boss.lane_direction=lane_direction(w)
	if pattern==2 and int(w.boss.phase)==3:
		var direction:=lane_direction(w)
		if absf(dash_destination(w,direction)-float(w.boss.x))<150.:direction=-direction
		w.boss.lane_direction=direction
		w.boss.dash_direction=direction
		w.pending_events.append("boss_charge_warning")

static func dash_warning(w) -> bool:
	return int(w.boss.phase)==3 and int(w.boss.attack)%3==2 and float(w.boss.windup)>0.

static func wave_warning(w) -> bool:
	return int(w.boss.phase)==3 and int(w.boss.attack)%3==1 and float(w.boss.windup)>0.

static func sprite_facing(w) -> int:
	# The authored atlas looks left. Keep the committed direction through
	# windup, charge and recovery, so the turn never follows the player mid-hit.
	return -1 if int(w.boss.phase)==3 and float(w.boss.get("dash_direction",-1.))>0. else 1

static func fire_wave(w) -> void:
	var direction:=lane_direction(w)
	emit_wave(w,direction)
	if int(w.boss.phase)==3:
		w.boss.echo_wait=ECHO_DELAY
		w.boss.echo_direction=direction

static func step_echo(w,dt: float) -> void:
	var remaining: float=w.boss.get("echo_wait",0.)
	if remaining<=0.:return
	w.boss.echo_wait=maxf(0.,remaining-dt)
	if float(w.boss.echo_wait)==0.:emit_wave(w,float(w.boss.get("echo_direction",-1.)),true)

static func emit_wave(w,direction: float,echo: bool=false) -> void:
	var x:=float(w.boss.x)+direction*WAVE_OFFSET
	w.pending_events.append("boss_wave_echo" if echo else "boss_wave")
	w.bullets.append({"p":Vector2(x,w.floor_at(x)-16.),"v":Vector2(direction*WAVE_SPEED,0.),"owner":"enemy","age":0.,"kind":"wave","damage":1,"pierce":0,"hit":[],"life":WAVE_LIFE,"boss_shot":true,"echo":echo})

static func core_damage(w,bullet: Dictionary,from: Vector2,to: Vector2) -> int:
	var damage: int=int(bullet.damage)
	if not vulnerable(w):
		shield_deflect(w,from.x)
		return 0
	if core_exposed(w):
		var core:=core_point(w)
		if Geometry2D.get_closest_point_to_segment(core,from,impact_path_end(w,from,to)).distance_squared_to(core)<CORE_RADIUS*CORE_RADIUS:
			return damage*(3 if int(w.boss.phase)==3 else 2)
	return damage

static func shield_deflect(w,source_x: float) -> void:
	w.boss.shield_contact=float(w.boss.clock)
	w.boss.shield_side=-1. if source_x<float(w.boss.x) else 1.
	w.pending_events.append("armour_hit")

static func attack(w) -> bool:
	if int(w.boss.phase)!=3 or int(w.boss.attack)%3!=2:return false
	w.boss.beam_warning=0.
	w.boss.dash=DASH_TIME
	w.boss.dash_direction=lane_direction(w)
	return true

static func begin_victory(w) -> void:
	w.boss.defeat_core_exposed=core_exposed(w)
	w.boss.beam_warning=0.
	w.boss.eruption=0.
	w.boss.echo_wait=0.
	w.boss.echo_recovery_pending=false
	w.boss.windup=0.
	w.boss.dash=0.
	w.boss.recover=0.
	w.boss.shift_pause=0.
	w.boss.strips_left=0
	w.boss.strip_gap=0.
	w.boss.root_open=0.

static func step_victory(w,dt: float) -> void:
	var before: float=w.victory_time
	w.victory_time=minf(VICTORY_SECONDS,before+dt)
	if is_equal_approx(w.victory_time,VICTORY_SECONDS):w.victory_time=VICTORY_SECONDS
	for i in COLLAPSE_BEATS.size():
		if before<float(COLLAPSE_BEATS[i]) and w.victory_time>=float(COLLAPSE_BEATS[i]):
			w.pending_events.append(["armour_hit","boss_core_open","blast"][i])
	for moment in LANTERN_BEATS:
		if before<float(moment) and w.victory_time>=float(moment):
			w.pending_events.append("boss_lantern")
	if w.victory_time>=VICTORY_SECONDS:w.state="complete"
