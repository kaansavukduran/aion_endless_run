class_name AionCampaignView
extends Node2D

const NPC_HEIGHT_RATIO := 1.36
const TECHNICIAN_HEIGHT_RATIO := 1.31
# Local palm centers in each cropped keeper drawing, measured from its top left.
const PALMS := [
	Vector2(.35,.66), Vector2(.38,.65), Vector2(.35,.65), Vector2(.36,.67),
	Vector2(.36,.65), Vector2(.34,.60), Vector2(.36,.63), Vector2(.37,.64)
]

var host
var world: AionCampaignWorld
var frames := RunnerFrameBank.new()
var art := AionCampaignArt.new()
var catalogue := CampaignCatalog.new()
var terrain := RunnerTerrainView.new()
var ground := 440.0
var scene_w := 1152.0
var scene_h := 648.0
var camera_x := 0.0
var camera_y := 0.0
var font: Font
var gun_parts: Dictionary = {}
var hero_marker: Dictionary = {}
var grenade_preview: Dictionary = {}
var qa_pose_bounds: Dictionary = {}
var npc_growth_cache: Dictionary = {}
var aion_reference_height := 0.
var item_bank := ForgeItemBank.new()
var vehicle_art := ForgeVehicleArt.new()
var forge_art := ForgeHeroArt.new()
var support_art := M1SupportArt.new()
var projectile_art := CampaignProjectileArt.new()
var effects_art := CampaignEffectsArt.new()
var m1_heroes := M1HeroArt.new()

# World facing (-1 = left) must be relative to each source drawing.
# Original drone/seed machine rows face right; other enemy sheets face left.
static func enemy_draw_direction(kind: String, facing: int) -> int:
	var source_facing: int=1 if kind in ["drone","seed"] else -1
	return source_facing*(-1 if facing<0 else 1)

static func enemy_frame(enemy: Dictionary, attacking: bool) -> int:
	if bool(enemy.defeated):return clampi(int(float(enemy.get("dead_age",0.))/.65*6.),0,5)
	if float(enemy.windup)>0.:
		var duration := CampaignEnemies.CROW_WARNING_SECONDS if enemy.kind == "crow" else (.85 if bool(enemy.mini) else .65)
		if str(enemy.kind) in CampaignContent.HEAVIES:
			duration = float(CampaignEnemies.timing_for(enemy).windup)
		return clampi(int((1.-float(enemy.windup)/duration)*3.),0,2)
	if float(enemy.get("flash",0.))>0.:return clampi(3+int((.24-float(enemy.flash))/.24*3.),3,5)
	var frame:=int(float(enemy.age)*9.)
	# A flock that enters together shares an age, but each bird has its own wingbeat.
	# The spawn index survives Continue, so the same crow keeps its own phase.
	if enemy.kind=="crow" and not attacking:frame+=str(enemy.id).get_slice(":",2).to_int()
	return posmod(frame,6)

# Each regional enemy has a complete strip per state. In contrast, the
# legacy enemies share a single six-frame strip between warning and release.
static func regional_cell(e: Dictionary, reduced: bool) -> Vector2i:
	var phase := 0
	var progress := fposmod(float(e.age)*1.5, 1.)
	if e.defeated:
		phase = 3
		progress = float(e.get("dead_age", 0.))/.65
	elif CampaignEnemies.hidden(e):
		# Enter the earth once, hold the buried pose, then emerge on the cue.
		var cycle := fmod(float(e.age), 4.)
		var depth := minf(cycle/.36, (1.4-cycle)/.45)
		return Vector2i(1, 5 if reduced else clampi(roundi(depth*5.), 0, 5))
	elif float(e.windup) > 0.:
		phase = 1
		progress = 1. - float(e.windup)/float(CampaignEnemies.timing_for(e).windup)
	else:
		# Ranged enemies already have a recovery timer on the release tick.
		# Their drawing must still play through the release strip.
		var remaining := maxf(float(e.get("flash", 0.)), CampaignEnemies.active_time(e))
		if remaining > 0.:
			phase = 2
			var duration := maxf(float(e.get("leap_duration", 0.)), float(CampaignEnemies.LUNGES.get(e.kind, CampaignEnemies.RELEASE_SECONDS)))
			progress = 1. - remaining/duration
		elif float(e.get("recover", 0.)) > 0.:
			progress = 0.
	var frame := clampi(floori(progress*6.), 0, 5)
	if reduced:frame = [0, 2, 3, 5][phase]
	return Vector2i(phase, frame)

static func npc_draw_direction(facing: int) -> int:
	# Freed walk/departure sources face left. World velocity never changes
	# to compensate for a sprite flip.
	return -1 if facing>0 else 1

func draw_flag(position: Vector2,growth: float=1.,saved: bool=false) -> void:
	var frame: int=posmod(int(world.time*5.),4) if host.motion_enabled and not host.options.reduced_motion else 0
	draw_pose(effects_art.flag(frame),position,1,growth)
	if saved:
		var light:=at(position)+Vector2(0.,-72.*growth)
		draw_rect(Rect2(light-Vector2(3.,3.),Vector2(9.,9.)),Color("312b31"))
		draw_rect(Rect2(light-Vector2(1.,1.),Vector2(5.,5.)),Color("afe6a0"))
		draw_rect(Rect2(light-Vector2(0.,1.),Vector2(2.,2.)),Color("f5f5bf"))

func hero_reference_height() -> float:
	# Actual alpha silhouette, without texture padding, muzzle/particles or UI.
	if aion_reference_height<=0.:
		var spec:=frames.descriptor("gun-run",frames.hero_row("aion"))
		var row:=int(spec.row)
		var bounds: Array=spec.data.frames[row][0].bounds
		aion_reference_height=float(bounds[3]-bounds[1])*float(spec.data.scale[row])
	return aion_reference_height

func npc_reference_height(row: int) -> float:
	# New gait sheets keep this keeper's original upright height across every pose.
	var data: Dictionary=catalogue.DATA.data.atlases["rescue-npcs"]
	var body: Array=data.frames[row][6].body_bounds
	return float(body[3]-body[1])*float(data.scales[row])

func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST

func at(p: Vector2) -> Vector2: return Vector2(p.x-camera_x,p.y+ground).round()

# Snap the world anchor once. Rounding the cropped top-left a second
# time changes which texel is sampled at the same eye or shoe on each cel.
func draw_pose(pose: Dictionary, p: Vector2, direction: int=1, growth: float=1., tint: Color=Color.WHITE) -> void:
	var factor: float = float(pose.get("scale",1.))
	var dimensions: Vector2 = pose.get("size",pose.texture.get_size()*factor)
	draw_set_transform(at(p),0,Vector2(direction*growth,growth))
	draw_texture_rect(pose.texture,Rect2(Vector2(pose.offset)*factor,dimensions),false,tint)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func npc_growth(row: int) -> float:
	# One standing anatomical reference per identity; no per-frame renormalizing.
	if not npc_growth_cache.has(row):
		npc_growth_cache[row]=NPC_HEIGHT_RATIO*hero_reference_height()/maxf(1.,npc_reference_height(row))
	return float(npc_growth_cache[row])

func vehicle_pose(type: String,phase: int,frame: int) -> Dictionary:
	return vehicle_art.pose(type,phase,frame,hero_reference_height()*2.)

func vehicle_draw_position() -> Vector2:
	# The rider climbs into a stationary hull. Its saddle root is meaningful
	# only after entry has finished; applying it early sinks the whole hull.
	return Vector2(float(world.mount.x),world.player.y+42. if bool(world.mount.ridden) and world.mount_transition!="enter" else float(world.mount.get("floor_y",world.floor_at(float(world.mount.x)))))

func vehicle_draw_facing() -> int:
	return world.facing if bool(world.mount.ridden) or not world.mount_transition.is_empty() else int(world.mount.get("facing",1))

func existing(key: String,row: int,frame: int,p: Vector2,direction: int=1,growth: float=1.,tint: Color=Color.WHITE) -> void:
	draw_pose(frames.pose(key,row,clampi(frame,0,frames.count(key,row)-1)),p,direction,growth,tint)

func hero_pose(hero: String, moving: bool, airborne: bool, clock: float, body: Dictionary={}) -> Dictionary:
	if M1HeroArt.has(hero):
		var s: Dictionary=body if not body.is_empty() else M1CombatArt.body_spec(world)
		return m1_heroes.pose(hero,str(s.action),int(s.frame))
	return frames.pose("gun-run",frames.hero_row(hero),0)

func follower_render_spec(index: int) -> Dictionary:
	# Feet on an elevated walkway are grounded too. Sample the actual recorded
	# support/crouch/stride instead of treating every negative Y as a jump.
	if bool(world.mount.ridden) or not world.mount_transition.is_empty():
		return {}
	var sample:=CampaignLives.follower_sample(world,index)
	var action: String="idle_fire"
	var frame:=0
	var travel: float=float(sample.get("walk_distance",world.walk_distance))
	if not bool(sample.get("grounded",true)):
		action="air_fire";frame=RunnerWorld.flight_frame_for(float(sample.get("velocity_y",0.)),float(sample.get("air_time",0.)),6)
	elif bool(sample.get("crouched",false)):
		action="crouch_walk" if bool(sample.get("moving",false)) else "crouch_fire"
		if action=="crouch_walk":frame=posmod(int(travel/110.*6.),6)
	elif bool(sample.get("moving",false)):
		action="walk";frame=posmod(int(travel/174.*6.),6)
	if not host.motion_enabled or host.options.reduced_motion:frame=0
	return {"pose":m1_heroes.pose("sheep",action,frame),"p":Vector2(sample.p),"facing":int(sample.facing),"growth":.67,"action":action,"frame":frame}

func _draw() -> void:
	if world==null: return
	# Screen shake (CampaignFeel) shifts only what this pass draws: the camera
	# and ground line are restored exactly afterwards, so at(), the reported
	# camera, the node transform and pointer aim never see the offset.
	var shake: Vector2=CampaignFeel.offset(host) if host is AionCampaignGame else Vector2.ZERO
	var base_camera:=camera_x
	camera_x-=shake.x
	# The camera can move the foreground floor to the bottom of the viewport.
	# Frame the panorama once for the full height so that it never opens a seam.
	if world.workshop_mode:WorkshopArt.background(self)
	else:CampaignEnvironmentView.background(self)
	var base_ground:=ground
	ground+=shake.y-camera_y
	draw_world()
	ground=base_ground
	camera_x=base_camera

func draw_scenery() -> void:
	terrain.draw_campaign_bank(self,world.biome(),world,camera_x)
	# Ground props share the exact collision groundline. They are decorative,
	# never platforms or invisible obstacles.
	for i in range(floori(camera_x/390.)-1,ceili((camera_x+scene_w)/390.)+1):
		var x: float = i*390.+160.
		var floor: float=world.floor_at(x)
		if not CampaignGround.has_floor(floor):continue
		existing("flora",world.biome(),0 if host.options.reduced_motion or not host.motion_enabled else posmod(int(world.time/.7)+i,3),Vector2(x,floor),1,.74)
	if not CampaignRoutes.draw_floor(self):terrain.draw_campaign_floor(self,world.biome(),world,camera_x)
	CampaignEnvironmentView.draw(self)
	M1FinaleForgeArt.draw_lanterns(self)
	for pit in world.pits:
		if pit.y<camera_x or pit.x>camera_x+scene_w:continue
		terrain.draw_campaign_pit(self,pit,world)
	for platform in world.platforms:
		if platform.end.x<camera_x-50. or platform.position.x>camera_x+scene_w+50.:continue
		if world.disabled_platforms.has(platform.position.x):continue
		if not CampaignRoutes.draw_platform(self,platform):CampaignTimberArt.walkway(self,platform)
		if world.section=="arena" and platform.position.x==2020. and int(world.boss.phase)==2 and int(world.boss.attack)%3==1 and float(world.boss.windup)>0.:
			for x in range(6,int(platform.size.x),14):
				draw_rect(Rect2(at(platform.position+Vector2(x,0.)),Vector2(7.,3.)),Color("ffb36b"))
		if world.bridge_timers.has(platform.position.x) and float(world.bridge_timers[platform.position.x])<1.4:
			draw_rect(Rect2(at(platform.position),Vector2(platform.size.x,3)),Color("e8a36c"))
	for x in CampaignRecovery.points(world):
		if x<camera_x-80. or x>camera_x+scene_w+80.:continue
		var saved: bool=world.rally.get("section")==world.section and is_equal_approx(float(world.rally.get("x",-1.)),x)
		draw_flag(Vector2(x,world.floor_at(x)),.55,saved)
	CampaignRoutes.draw_landmarks(self)
	CampaignRoutes.draw_approach_board(self)

func draw_world() -> void:
	if world.workshop_mode:WorkshopArt.draw(self,host.workshop)
	else:draw_scenery()
	# The exit flag is scenery: the hero, shots and captions pass in front of it.
	if world.section!="arena" and not CampaignRoutes.is_fork(world.section):
		var flag_x:=world.length()-140.
		draw_flag(Vector2(flag_x,world.floor_at(flag_x)))
	draw_npcs(false)
	CampaignRoutes.draw_cage_front(self)
	CampaignWeapons.draw_spider_parade(self)
	M1FinaleForgeArt.draw_supply(self)
	for crate in world.crates:
		if float(crate.x)<camera_x-80. or float(crate.x)>camera_x+scene_w+80.:continue
		if int(crate.hp)<=0: continue
		CampaignTimberArt.crate(self,Vector2(float(crate.x),float(crate.y)))
	for item in world.pickups:
		if float(item.x)<camera_x-80. or float(item.x)>camera_x+scene_w+80.:continue
		if world.taken.has(str(item.id)): continue
		if item.has("secret") and not world.discovered.has(str(item.secret)):continue
		if not CampaignRoutes.pickup_exposed(world,item):continue
		var p := Vector2(float(item.x),float(item.y))
		if str(item.kind).begins_with("fruit_") or str(item.kind) in ["owl_feather","wolf_charm","berry"]:
			draw_item_shadow(p)
		if str(item.kind).begins_with("fruit_"):
			var fruit: int=int(str(item.kind).trim_prefix("fruit_"))%8
			existing("pickups",int(fruit/6),fruit%6,p)
		elif str(item.kind) in ["owl_feather","wolf_charm"]:
			draw_pose(support_art.pose(str(item.kind)),p)
		elif str(item.kind)=="relay_part":
			CampaignRoutes.draw_part(self,p)
		elif str(item.kind)=="pistol_ammo":
			var foot := M1FieldPropArt.ammo_foot(world,p)
			if CampaignWeapons.FIELD_STOCK_MARKER in str(item.id):
				var pouch := item_bank.pose("pistol_ammo")
				draw_pose(pouch,foot-Vector2(0.,pouch.size.y*.5))
			else:
				CampaignForgePropArt.draw(self,"ammo_cache",at(foot),2)
		elif str(item.kind)=="berry":
			var profile=host.get("saved")
			draw_berry(p,profile is Dictionary and Dictionary(profile.get("berries",{})).has(str(item.id)))
		else:
			# Every actual special weapon/support has its own original silhouette.
			# This is a registered static drawing, not a fabricated animation count.
			draw_pose(item_bank.pose(str(item.kind)),p)
			if str(item.kind) in ["heal","repair"]:
				caption("+1" if item.kind=="heal" else "+2",at(p)+Vector2(-9.,-24.),14)
	for e in world.enemies:
		if float(e.x)<camera_x-210. or float(e.x)>camera_x+scene_w+210.:continue
		if bool(e.get("swallowed",false)) or bool(e.get("trapped",false)):continue
		if bool(e.get("practice",false)) and str(e.get("practice_style",""))!="swallow":
			WorkshopArt.target(self,e)
			continue
		var p := Vector2(float(e.x),float(e.y))
		if e.kind==CampaignHive.KIND:
			if not bool(e.defeated) or CampaignHive.death_visible(e):CampaignHive.draw_hive(self,e,p)
			continue
		if bool(e.defeated) and float(e.get("dead_age",0.))>1.:continue
		if bool(e.defeated):p = CampaignEffectsArt.defeat_position(world, e, p)
		if CampaignGroundShooters.has(str(e.kind)):
			CampaignGroundShooters.draw(self,e,p)
			continue
		var direction: int=enemy_draw_direction(str(e.kind),int(e.facing))
		if bool(e.defeated) and not bool(e.mini) and str(e.kind) in CampaignEffectsArt.LEGACY:
			var f: int=clampi(int(float(e.get("dead_age",0.))/.65*6.),0,5)
			if not host.motion_enabled or host.options.reduced_motion:f=5
			var source_facing: int=CampaignEffectsArt.DATA.data.references[str(e.kind)].facing
			draw_pose(effects_art.death(str(e.kind),f),p,source_facing*(-1 if int(e.facing)<0 else 1))
			continue
		var recovering: bool = float(e.get("recover",0.))>0. and CampaignEnemies.active_time(e)<=0.
		var tint := Color("cbd8e8") if recovering and not bool(e.defeated) else Color.WHITE
		# A non-lethal hit flashes the sprite warm-bright for a moment.
		if float(e.get("hit_time",0.))>0. and not bool(e.defeated):tint=Color(1.8,1.5,1.35)
		if CampaignContent.NEW_ENEMIES.has(str(e.kind)):
			var spec: Dictionary=CampaignContent.NEW_ENEMIES[str(e.kind)]
			var cell := regional_cell(e, not host.motion_enabled or host.options.reduced_motion)
			draw_pose(catalogue.pose(str(spec.atlas),int(spec.row)+cell.x,cell.y),p,direction,1.,tint)
			continue
		var attack: bool = enemy_attacking(e)
		var frame := enemy_frame(e,attack)
		if str(e.kind) in CampaignContent.HEAVIES or bool(e.mini):
			var striking: bool=attack or float(e.get("flash",0.))>0.
			var phase:=3 if bool(e.defeated) else (1 if float(e.windup)>0. else (2 if striking else 0))
			CampaignMachineMotion.draw(self,e,p,direction,tint,phase)
			if bool(e.mini):CampaignWardens.draw_material(self,e)
		elif str(e.kind) in ["drone","seed","warden"]:
			var row: int = {"drone":0,"seed":2,"warden":6}[str(e.kind)]+int(attack)
			draw_pose(art.pose(row,frame),p,direction,1.,tint)
		elif e.kind=="gnome": existing("enemies",4 if attack else 3,frame,p,direction,1.,tint)
		elif e.kind=="crow":
			if float(e.windup)>0.:
				frame = frame*2 if host.motion_enabled and not host.options.reduced_motion else 2
			elif CampaignEnemies.crow_descending(e):
				frame = 4
			existing("enemies",1 if attack else 0,frame,p,direction,1.,tint)
		else:
			var row: int = {"moth":0,"slime":1,"beetle":2,"wisp":3}.get(str(e.kind),0)
			existing("creatures",row,frame,p,direction,1.,tint)
			if e.kind=="beetle":CampaignProjectileArt.draw_beetle_shell(self,e)
		if (bool(e.mini) or bool(e.get("heavy",false))) and not bool(e.defeated):small_health(at(p+Vector2(-35,-130)),70,float(e.hp)/float(e.max_hp))
	if bool(world.boss.active) or world.completed:M1FinaleForgeArt.draw_boss(self)
	if CampaignVehicles.stunned(world) or (bool(world.mount.available) and int(world.mount.hp)>0) or (int(world.mount.hp)<=0 and float(world.mount.get("wreck_age",9.))<.8 and CampaignGround.has_floor(float(world.mount.get("floor_y",world.floor_at(float(world.mount.x)))))):
		var p: Vector2=vehicle_draw_position()
		var spec: Dictionary=world.vehicle_art_spec()
		var frame: int=int(spec.frame)
		var type: String=CampaignVehicles.kind(world)
		var phase: int=2 if CampaignVehicles.stunned(world) else (3 if int(world.mount.hp)<=0 else int(spec.phase))
		if phase==3:frame=clampi(int(float(world.mount.get("wreck_age",0.))/.8*6.),0,5)
		if not host.motion_enabled or host.options.reduced_motion:
			frame = 5 if phase == 3 else 0
		var transition: bool = not world.mount_transition.is_empty()
		var machine: Dictionary
		if transition:
			machine = vehicle_art.boarding_pose(type,boarding_progress(),hero_reference_height()*2.)
		elif phase < 2 and bool(world.mount.ridden) and host.motion_enabled:
			machine = vehicle_art.driving_pose(type,float(world.mount.get("tread_distance",0.)),world.time,
				absf(world.velocity.x) > 1. and world.grounded(),host.options.reduced_motion,hero_reference_height()*2.)
		else:
			machine = vehicle_pose(type,phase,frame)
		draw_pose(machine,p,vehicle_draw_facing())
		if type=="drill" and not transition and phase<2 and bool(world.mount.ridden) and host.motion_enabled and not host.options.reduced_motion:
			var scale_value:=ForgeVehicleArt.factor(hero_reference_height()*2.)
			draw_set_transform(at(p),0.,Vector2(vehicle_draw_facing(),1.))
			draw_texture_rect_region(ForgeVehicleArt.FLUTES,Rect2((Vector2(339,139)-ForgeVehicleArt.FOOT)*scale_value,Vector2(92,77)*scale_value),
				Rect2(posmod(floori(world.time*12.),6)*184,0,184,154))
			draw_set_transform(Vector2.ZERO)
		if phase != 3:
			draw_vehicle_barrel(p,phase)
		if CampaignVehicles.stunned(world):
			var spark: Vector2=at(p-Vector2(0.,70.))
			for offset in [Vector2(-22,-21),Vector2(16,-31),Vector2(30,4)]:
				draw_line(spark+offset*.7,spark+offset,Color("ffe0a2"),3.)
	# World state is fixed for the whole pass: select the body cel and the held
	# weapon placement once and share them with every layer that needs them.
	var body: Dictionary=M1CombatArt.body_spec(world)
	var hand: Dictionary={}
	var pose: Dictionary = hero_pose(world.character,absf(world.velocity.x)>1.,not world.grounded(),world.walk_distance,body)
	var tint := Color.WHITE
	if world.invulnerable>0.: tint=Color("ffd9ca")
	if bool(body.get("fallen",false)):
		# Heroes without drawn hurt/death cels: a bruised, flickering fall.
		tint=Color("b9879a")
		if world.state=="dying" and host.motion_enabled and not host.options.reduced_motion and int(world.death_time*12.)%2==1:tint.a=.5
	if world.state=="respawn":
		var landing: Vector2=at(world.entry_to)
		draw_rect(Rect2(landing-Vector2(22.,3.),Vector2(44.,5.)),Color("211b2599"))
		draw_rect(Rect2(landing-Vector2(28.,1.),Vector2(56.,2.)),Color("e9ba7e"))
	if host.motion_enabled and not host.options.reduced_motion:
		MissionHeroArt.draw_shell_contacts(self)
	MissionHeroArt.draw_sprint_fire(self,false)
	draw_sprint_sparkles()
	if not bool(world.mount.ridden) and world.mount_transition.is_empty():
		draw_pose(pose,world.player,int(body.mirror),1.,tint)
	if not world.mount_transition.is_empty():
		draw_embark()
	elif not bool(world.mount.ridden) and world.state in ["playing","briefing","paused","travel"]:
		hand=draw_hero_weapon(pose,tint,body)
		CampaignGrenadeArt.draw_held(self)
	MissionHeroArt.draw_sprint_fire(self,true)
	MissionHeroArt.draw_tongue(self)
	MissionFrogSpitArt.carried(self)

	# On foot World.muzzle_offset() is exactly the placement's muzzle.
	var muzzle: Vector2
	if bool(world.mount.ridden):muzzle=world.muzzle_offset()
	else:
		if hand.is_empty():hand=M1CombatArt.placement(world,body)
		muzzle=Vector2(hand.muzzle)
	hero_marker={"anchor":[world.player.x,world.player.y],"facing":world.facing,"source":pose.get("source_key","campaign-melee"),"row":pose.get("source_row",0),"frame":pose.get("source_frame",0),"floor":world.floor_at(world.player.x),"muzzle":[world.player.x+muzzle.x,world.player.y+muzzle.y]}
	# Passive QA evidence follows the exact visible cel and drawing transform.
	# Texture alpha bounds are measured once per cel, only in explicit QA mode.
	if host.get("web_qa")==true:
		var selected: Dictionary=body
		hero_marker.world_time=world.time
		hero_marker.skill_phase_at_draw=str(world.hero_skill.get("phase",""))
		hero_marker.skill_clock_at_draw=float(world.hero_skill.get("clock",0.))
		hero_marker.grounded_at_draw=world.grounded()
		hero_marker.render_process_frame=Engine.get_process_frames()
		hero_marker.physics_velocity=[world.velocity.x,world.velocity.y]
		var drawn_anchor: Vector2=at(world.player)
		hero_marker.rendered_anchor=[drawn_anchor.x+camera_x,drawn_anchor.y-ground]
		hero_marker.body_action=str(selected.action)
		hero_marker.body_frame=int(selected.frame)
		hero_marker.body_mirror=int(selected.mirror)
		hero_marker.ground_contact=bool(pose.get("ground_contact",false))
		hero_marker.hand_layers_visible=world.state in ["playing","briefing","paused","travel"] and not bool(world.mount.ridden) and world.mount_transition.is_empty()
		hero_marker.gun_visible=hero_marker.hand_layers_visible and hero_weapon_visible() and world.melee_time<=0. and world.rescue_time<=0.
		hero_marker.weapon_visible=hero_marker.gun_visible
		hero_marker.melee_at_draw=world.melee_time
		hero_marker.rescue_at_draw=world.rescue_time
		hero_marker.attack_mode_at_draw="hidden"
		if hero_marker.hand_layers_visible:
			hero_marker.attack_mode_at_draw="grenade" if not world.grenade_throw.is_empty() else ("rescue" if world.rescue_time>0. else ("melee" if world.melee_time>0. else ("gun" if hero_marker.gun_visible else "hidden")))
		var cache_key: String=str(pose.get("source_key",""))+":"+str(pose.get("source_row",0))+":"+str(pose.get("source_frame",0))
		if not qa_pose_bounds.has(cache_key):
			var pixels: Image=RunnerSourcePixels.logical_image(pose.texture)
			if pixels.is_compressed():pixels.decompress()
			qa_pose_bounds[cache_key]=pixels.get_used_rect()
		var used: Rect2i=qa_pose_bounds[cache_key]
		var factor: float=float(pose.get("scale",1.))
		var size: Vector2=pose.get("size",pose.texture.get_size()*factor)
		var local_origin: Vector2=Vector2(pose.offset)*factor
		hero_marker.visible_bottom_y=world.player.y+local_origin.y+float(used.end.y)*size.y/pose.texture.get_height()
		hero_marker.rendered_muzzle=null
		if hero_marker.weapon_visible:
			var gun: Dictionary=hand if not hand.is_empty() else M1CombatArt.placement(world,body)
			var pixel: Vector2=gun.weapon.muzzle_pixel
			var barrel: Vector2=Vector2(gun.grip)+((Vector2(gun.weapon.offset)+pixel*float(gun.weapon.factor))*Vector2(1.,float(gun.mirror_y))).rotated(float(gun.angle))
			hero_marker.rendered_muzzle=[world.player.x+barrel.x,world.player.y+barrel.y]


	if world.character=="sheep":
		for i in world.flock-1:
			var follower: Dictionary=follower_render_spec(i)
			if not follower.is_empty():
				draw_pose(follower.pose,follower.p,int(follower.facing),float(follower.growth))
	if world.state=="dying":
		var key: String={"pit":"downed_pit","shot":"downed_shot","hazard":"downed_hazard","beam":"downed_hazard","explosion":"downed_hazard"}.get(world.death_cause,"downed_impact")
		var cause: String=host.t(key)
		var point: int=host.font_size(17)
		var text_width:=font.get_string_size(cause,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x
		var pos:=at(world.player)+Vector2(-text_width*.5,-111.)
		pos.x=clampf(pos.x,22.,scene_w-text_width-22.)
		pos.y=clampf(pos.y,maxf(102.,host.world_hud_bottom(pos.x-8.,pos.x+text_width+8.)+point+8.),ground+31.)
		draw_rect(Rect2(pos+Vector2(-8.,-point),Vector2(text_width+16.,point+10.)),Color("261f2a"))
		draw_string(font,pos,cause,HORIZONTAL_ALIGNMENT_LEFT,-1,point,Color("f3c893"))
	if world.jump_meter()>0.:draw_jump_meter()
	MissionHeroArt.draw_skill_status(self)
	draw_npcs(true) # Keep the thank-you and bag visible in front of a contacted hull.
	if not grenade_preview.is_empty():CampaignGrenadeArt.draw_aim(self,grenade_preview)
	for b in world.bullets:
		var p := at(b.p)
		if b.kind=="wave" and bool(b.get("boss_shot",false)):
			M1FinaleForgeArt.draw_wave(self,b,p)
		elif b.kind=="wave":
			CampaignProjectileArt.draw_wave(self,b,p)
		elif b.kind=="beam":
			CampaignProjectileArt.draw_beam(self,b,p)
		elif b.kind=="frog_spit":MissionFrogSpitArt.projectile(self,b)
		else:
			projectile_art.draw_round(self,b,p)
	for bomb in world.bombs:
		CampaignGrenadeArt.draw_bomb(self,bomb)
	for blast in world.blasts:
		if str(blast.get("kind",""))=="defeat_burst":
			CampaignEffectsArt.draw_defeat_burst(self, blast)
			continue
		if str(blast.get("kind",""))=="grenade":
			CampaignGrenadeArt.draw_blast(self,blast)
			continue
		if str(blast.get("kind",""))=="honeycomb":
			CampaignProjectileArt.draw_honey_splash(self,blast)
			continue
		if str(blast.get("kind",""))=="rocket":
			CampaignProjectileArt.draw_rocket_blast(self,blast)
			continue
		if str(blast.get("kind",""))=="armour_chip":
			CampaignProjectileArt.draw_armour_chip(self,blast)
			continue
		CampaignEffectsArt.draw_energy_impact(self,blast)
	var inks:=chain_inks()
	for popup in world.score_popups:
		# Longer chains print larger and warmer, so a streak reads at phone scale.
		var tier: int=clampi(int(popup.chain)-1,0,4)
		caption(host.t("chain_bonus")%[int(popup.bonus),int(popup.chain)],at(Vector2(popup.p)-Vector2(0,float(popup.age)*24.)),host.font_size(14+tier*2),inks[tier])
	draw_chain_badge()
	draw_assists()
	draw_combat_cues()

func enemy_attacking(e: Dictionary) -> bool:
	var recovering: bool=float(e.get("recover",0.))>0. and CampaignEnemies.active_time(e)<=0.
	return float(e.windup)>0. or (not recovering and (float(e.get("flash",0.))>0. or CampaignEnemies.active_time(e)>0. or float(e.get("dash",0.))>0. or float(e.get("dive",0.))>0.))

# Pixel feather, tip pointing along the locked dive. The dark vane and
# split amber barbs stay readable on both the canal and the bright canopy.
func draw_crow_feather(p: Vector2, direction: Vector2) -> void:
	draw_set_transform(p.round(),direction.angle(),Vector2.ONE)
	var vane := PackedVector2Array([Vector2(-11,3),Vector2(-8,-2),Vector2(-5,-2),Vector2(-5,-4),Vector2(2,-4),Vector2(7,-2),Vector2(11,-2),Vector2(6,1),Vector2(0,3),Vector2(-5,4),Vector2(-4,2)])
	draw_colored_polygon(vane,Color("342638"))
	draw_line(Vector2(-5,3),Vector2(2,1),Color("a76c51"),2.)
	draw_line(Vector2(0,-2),Vector2(2,-4),Color("ffe1aa"),1.)
	draw_line(Vector2(-8,2),Vector2(7,-2),Color("f4cf87"),2.)
	draw_line(Vector2(-4,0),Vector2(-1,-3),Color("c68c68"),2.)
	draw_set_transform(Vector2.ZERO)


# Entry and exit fractions of the actual dive inside the inset playfield.
static func visible_dive_interval(bird: Vector2, target: Vector2, bounds: Rect2) -> Vector2:
	var travel := target - bird
	var interval := Vector2(0., 1.)
	for axis in 2:
		if is_zero_approx(travel[axis]):
			if bird[axis] < bounds.position[axis] or bird[axis] > bounds.end[axis]:return Vector2.ZERO
			continue
		var a := (bounds.position[axis] - bird[axis]) / travel[axis]
		var b := (bounds.end[axis] - bird[axis]) / travel[axis]
		interval.x = maxf(interval.x, minf(a, b))
		interval.y = minf(interval.y, maxf(a, b))
	return interval if interval.y > interval.x else Vector2.ZERO

func draw_crow_warning(e: Dictionary) -> void:
	if float(e.windup)<=0. or not e.has("dive_aim"):return
	var path:=CampaignEnemies.crow_strike_remaining(world,e)
	if path.size()!=2:return
	var bird:=at(path[0])
	var end:=at(path[1])
	var direction:=bird.direction_to(end)
	var reduced: bool=host.options.reduced_motion or not host.motion_enabled
	var progress:=1.-float(e.windup)/CampaignEnemies.CROW_WARNING_SECONDS
	var drift:=0. if reduced else smoothstep(0.,1.,progress)*6.
	var bounds := Rect2(Vector2.ZERO, Vector2(scene_w, scene_h)).grow(-11.)
	var interval := visible_dive_interval(bird, end, bounds)
	var start := bird.lerp(end, interval.x)
	var length := bird.distance_to(end) * (interval.y - interval.x)
	if length>16.:draw_crow_feather(start+direction*minf(20.+drift,length*.35),direction)
	if length>85.:draw_crow_feather(start+direction*(48.+drift),direction)
	var aim: Vector2=e.dive_aim
	var roof:=CampaignRoutes.crow_roof_contact(world,path[0],aim)
	var surface:=roof
	if not roof.is_finite():
		var floor_y:=world.crossing_floor(aim.x,aim.y-2.,aim.y+640.,1.,false)
		if not CampaignGround.has_floor(floor_y):return
		surface=Vector2(aim.x,floor_y)
	var mark:=at(surface).round()
	var spread:=13. if reduced else roundf(10.+7.*progress)
	draw_rect(Rect2(mark+Vector2(-spread,-3.),Vector2(spread*2.,3.)),Color("332437"))
	draw_rect(Rect2(mark+Vector2(-spread+4.,-5.),Vector2(spread*2.-8.,2.)),Color("524055"))
	var glint:=Color("c6e4cc") if roof.is_finite() else Color("efbd78")
	draw_rect(Rect2(mark+Vector2(-spread+2.,-4.),Vector2(5.,2.)),glint)
	draw_rect(Rect2(mark+Vector2(spread-7.,-4.),Vector2(5.,2.)),glint)


func draw_combat_cues() -> void:
	# Critical intent stays above smoke and impacts; FX never owns attack timing.
	M1FinaleForgeArt.draw_floor(self)
	for e in world.enemies:
		if CampaignWardens.applies(e):
			CampaignWardens.draw_threat(self,e)
			continue
		if bool(e.defeated) or bool(e.get("swallowed",false)):continue
		if e.kind == "crow":draw_crow_warning(e)
		if float(e.x)<camera_x-210. or float(e.x)>camera_x+scene_w+210.:continue
		var p:=Vector2(float(e.x),float(e.y))
		var attack: bool=enemy_attacking(e)
		if e.kind==CampaignHive.KIND:
			if float(e.windup)>0.:CampaignHive.draw_warning(self,e)
			continue
		var emerge_floor: float=world.floor_at(float(e.x)) if bool(e.get("emerge_warn",false)) else CampaignGround.VOID_HEIGHT
		if CampaignGround.has_floor(emerge_floor):
			var gp := at(Vector2(float(e.x),emerge_floor))
			var r: float = 16. if host.options.reduced_motion else 12.+absf(sin(world.time*14.))*10.
			draw_arc(gp,r,PI,TAU,14,Color("e8a36c"),3.)
			caption("!",gp+Vector2(-3,-22),16)
		if not bool(e.defeated) and float(e.get("buff_pulse",0.))>0.:
			var pr: float = (1.-float(e.buff_pulse)/.5)*90.
			draw_arc(at(p+Vector2(0,-35)),maxf(14.,pr),0.,TAU,20,Color("f5d27a"),2.)
		if not bool(e.defeated) and str(e.kind)=="mirror" and float(e.windup)>0.:
			var mp := at(p+Vector2(int(e.facing)*20.,-34.))
			draw_arc(mp,24.,-PI*.45 if int(e.facing)>0 else PI*.55,PI*.45 if int(e.facing)>0 else PI*1.45,12,Color("9be5f5"),3.)
		if str(e.kind)=="vine" and (float(e.windup)>0. or float(e.get("sweep",0.))>0.):
			var sweep:=CampaignEnemies.vine_sweep(e)
			var sweep_origin:=at(sweep.position)
			var active: bool=float(e.get("sweep",0.))>0.
			draw_rect(Rect2(sweep_origin,sweep.size),Color(0.95,0.67,0.35,0.13 if active else 0.07))
			draw_line(sweep_origin,sweep_origin+Vector2(sweep.size.x,0.),Color("e9aa6a"),2.)
		if attack and not bool(e.defeated) and e.kind!="crow":
			var point := at(p+Vector2(0,-70))
			draw_circle(point,5,Color("f7bb70")); caption("!",point+Vector2(-3,-10),20)
			if e.has("shot_lane"):caption(host.t("high_lane" if str(e.shot_lane)=="high" else "low_lane"),point+Vector2(-14,-25),11)

func hero_weapon_visible() -> bool:
	# The authored throw includes release and follow-through with an open hand.
	# Re-equipping waits for the complete action, matching World's fire gate.
	if world.character=="frog" and MissionHeroAbilities.active(world) and not world.fire_held and world.shot_flash<=0.:return false
	return world.grenade_throw.is_empty() and not MissionHeroAbilities.compact(world)

## Returns the weapon placement it used (empty when none was needed), so the
## caller can reuse it for the same world state.
func draw_hero_weapon(pose: Dictionary,tint: Color,body: Dictionary={}) -> Dictionary:
	if not hero_weapon_visible():return {}
	if body.is_empty():body=M1CombatArt.body_spec(world)
	if body.action=="melee":return {} # The fist/hoof is drawn in the actual cel.
	if world.rescue_time>0.:
		var blade:=CampaignRescue.cut_blade(world,body)
		draw_set_transform(at(blade.origin),blade.angle,Vector2(blade.mirror,1))
		draw_rect(Rect2(-3,-2,6,5),Color("87583f"))
		draw_polygon(PackedVector2Array(CampaignRescue.CUT_BLADE),PackedColorArray([Color("d7e9e8")]))
		draw_set_transform(Vector2.ZERO)
		return {}
	var transform: Dictionary=M1CombatArt.placement(world,body)
	var point: Vector2=world.player+Vector2(transform.grip)
	draw_set_transform(at(point),float(transform.angle),Vector2(1,int(transform.mirror_y)))
	if world.melee_time>0.:
		CampaignMeleeArt.draw(self,world.character,world.melee_time,host.motion_enabled and not host.options.reduced_motion)
	elif CampaignWeapons.has_rounds(world) or world.muzzle_flashing():
		var weapon: Dictionary=transform.weapon
		draw_texture_rect(M1CombatArt.weapon_texture(item_bank,str(weapon.kind)),Rect2(Vector2(weapon.offset),Vector2(weapon.size)),false)
	draw_set_transform(Vector2.ZERO)
	if world.muzzle_flashing() and world.melee_time<=0. and world.rescue_time<=0.:
		var end: Vector2=at(world.player+Vector2(transform.muzzle))
		var spec: Dictionary=CampaignWeapons.SPECS.get(world.shot_weapon,CampaignWeapons.SPECS.pistol)
		CampaignProjectileArt.draw_muzzle(self,end,Vector2(transform.aim),world.shot_weapon,Color(str(spec.colour)))

	if world.rescue_time<=0. and world.melee_time<=0.:
		var face: Rect2=pose.get("face_foreground",Rect2())
		if face.has_area():
			# Restore the actual face cel over the weapon with the same pixel
			# transform as the body. The grip and shot origin stay registered.
			var scale: Vector2=Vector2(pose.size)/pose.texture.get_size()
			var local:=Rect2(Vector2(pose.offset)+face.position*scale,face.size*scale)
			draw_set_transform(at(world.player),0.,Vector2(int(body.mirror),1.))
			draw_texture_rect_region(pose.texture,local,face,tint)
			draw_set_transform(Vector2.ZERO)
	return transform


func draw_assists() -> void:
	for a in world.assists:
		if float(a.age)<18.:
			var pose:=CampaignAssistArt.pose(a,host.motion_enabled,host.options.reduced_motion)
			if a.kind=="owl" and a.phase=="drop":
				var grip:=CampaignAssistArt.owl_stone_origin(a,int(pose.source_frame))
				draw_pose(support_art.pose('owl_stone'),grip)
			draw_pose(pose,Vector2(float(a.x),float(a.y)),int(a.facing))
		for rock in a.stones:draw_pose(support_art.pose('owl_stone'),Vector2(float(rock.x),float(rock.y)))


func draw_vehicle_barrel(p: Vector2, phase: int) -> void:
	var kind := CampaignVehicles.kind(world)
	var metrics := ForgeVehicleArt.aim_anchors(kind,phase,0,hero_reference_height()*2.)
	var turret := vehicle_art.turret_pose(kind,hero_reference_height()*2.)
	var facing := vehicle_draw_facing()
	var pivot: Vector2 = p + Vector2(metrics.pivot_local) * Vector2(facing,1.)
	var aim: Vector2 = world.aim_direction if bool(world.mount.ridden) and world.mount_transition.is_empty() else Vector2(facing,0.)
	if aim.length_squared() < .01: aim = Vector2(facing,0.)
	var recoil := 0.
	if host.motion_enabled and not host.options.reduced_motion and CampaignVehicles.firing(world) and not world.muzzle_flashing():
		recoil = 3. * sin(PI * clampf(world.shot_flash / .12,0.,1.))
	draw_set_transform(at(pivot-aim.normalized()*recoil),aim.angle(),Vector2.ONE)
	draw_texture_rect(turret.texture,Rect2(turret.offset,turret.size),false)
	draw_set_transform(Vector2.ZERO)
	if CampaignVehicles.firing(world) and world.muzzle_flashing():
		var muzzle := at(world.player+world.armed_muzzle())
		CampaignProjectileArt.draw_muzzle(self,muzzle,aim,kind,Color("b4eee6"))


func boarding_progress() -> float:
	var progress := clampf(world.mount_transition_time/world.mount_transition_duration,0.,1.)
	return 1.-progress if world.mount_transition=="exit" else progress


func draw_embark() -> void:
	var progress := boarding_progress()
	if progress >= ForgeVehicleArt.PILOT_INSIDE: return
	var direction := vehicle_draw_facing()
	var lip := vehicle_draw_position()+ForgeVehicleArt.hatch_lip(CampaignVehicles.kind(world),hero_reference_height()*2.)*Vector2(direction,1.)
	var outside: Vector2 = world.mount_transition_to if world.mount_transition=="exit" else world.mount_transition_from
	var standing: Dictionary = m1_heroes.pose(world.character,"idle_fire",0)
	var body := ForgeVehicleArt.embark_body(outside,lip,float(standing.height),progress)
	if progress >= ForgeVehicleArt.BOARD_OVER_LIP:
		# The part below the near metal rim is already inside the sealed cockpit.
		var pixels: Vector2 = standing.texture.get_size()
		var scale_value := Vector2(standing.size)/pixels
		var local := Vector2(standing.offset)
		var visible_height := clampf((at(lip).y-at(body).y-local.y)/scale_value.y,0.,pixels.y)
		if visible_height<=0.: return
		var visible := Vector2(pixels.x,visible_height)
		draw_set_transform(at(body),0.,Vector2(direction,1.))
		draw_texture_rect_region(standing.texture,Rect2(local,visible*scale_value),Rect2(Vector2.ZERO,visible))
		draw_set_transform(Vector2.ZERO)
	elif progress>.025:
		var frame := clampi(int(progress/ForgeVehicleArt.BOARD_OVER_LIP*6.),0,5)
		var climb: Dictionary = m1_heroes.pose(world.character,"air_fire",frame)
		var correction := Vector2(standing.face_local)-Vector2(climb.face_local)
		draw_pose(climb,body+correction*Vector2(direction,1.),direction)
	else: draw_pose(standing,body,direction)


const FRAGARIA := preload("res://assets/fragaria-strawberry.png")
static var berry_texture: Texture2D

## The hidden strawberry: the Fragaria drawing, prepared once at 128 px wide
## (the Mission 1 minimum) and drawn small. One already in the profile is dimmed.
func draw_item_shadow(p: Vector2) -> void:
	var surface: float=world.floor_at(p.x)
	for deck: Rect2 in world.platforms:
		if p.x<deck.position.x or p.x>=deck.end.x or world.disabled_platforms.has(deck.position.x):continue
		if deck.position.y>=p.y:surface=minf(surface,deck.position.y)
	if not CampaignGround.has_floor(surface) or surface<p.y or surface-p.y>94.:return
	var center:=at(Vector2(p.x,surface))
	var half:=roundf(12.-(surface-p.y)*.06)
	draw_rect(Rect2(center+Vector2(-half,0.),Vector2(2.*half,2.)),Color("21172977"))
	draw_rect(Rect2(center+Vector2(3.-half,2.),Vector2(2.*half-6.,1.)),Color("21172950"))

func draw_berry(p: Vector2,known: bool) -> void:
	if berry_texture==null:
		var image:=FRAGARIA.get_image()
		if image.is_compressed():image.decompress()
		image.resize(128,roundi(128.*image.get_height()/image.get_width()),Image.INTERPOLATE_LANCZOS)
		berry_texture=ImageTexture.create_from_image(image)
	var bob: float=0. if host.options.reduced_motion or not host.motion_enabled else sin(world.time*3.)*3.
	var size:=Vector2(34.,34.*berry_texture.get_height()/berry_texture.get_width())
	draw_texture_rect(berry_texture,Rect2(at(p)+Vector2(-size.x*.5,-size.y*.5+bob),size),false,Color(1,1,1,.45 if known else 1.))

const CHAIN_INK := [Color("fff2d4"),Color("ffe7b0"),Color("ffd77f"),Color("ffc35a"),Color("ffad3d")]

## The host's chosen visual style; hosts without one draw the original look.
func cosmetic() -> String:
	var id=host.get("cosmetic") if host!=null else null
	return str(id) if id is String else CampaignCosmetics.DEFAULT

func chain_inks() -> Array:
	return CampaignCosmetics.chain_ink(cosmetic(),CHAIN_INK)

## World positions of a few sparks behind the hero while sprinting on foot;
## empty without a trail style or with reduced motion. They come from the
## distance walked, so nothing is stored and nothing is simulated.
func sprint_sparkles() -> Array[Vector2]:
	var points: Array[Vector2]=[]
	if CampaignCosmetics.trail(cosmetic()).a<=0. or host.options.reduced_motion or not host.motion_enabled:return points
	if not world.boost_held or bool(world.mount.ridden) or world.state!="playing" or not world.grounded() or absf(world.velocity.x)<=1.:return points
	var behind: float=-1. if world.velocity.x>0. else 1.
	var phase: float=fposmod(world.walk_distance,36.)
	for i in 4:
		points.append(world.player+Vector2(behind*(34.+i*24.+phase*.6),-(22.+float((i*37)%4)*12.)))
	return points

func draw_sprint_sparkles() -> void:
	var ink:=CampaignCosmetics.trail(cosmetic())
	var outline:=Color("2a1b2e")
	var points:=sprint_sparkles()
	for i in points.size():
		var p:=at(points[i])
		var fade: float=1.-float(i)*.2
		var arm: float=7. if i%2==0 else 5.
		# A small four-point glint with a dark rim, readable on sky and stone.
		var bars:=[Rect2(p.x-arm,p.y-1.,arm*2.,2.),Rect2(p.x-1.,p.y-arm,2.,arm*2.)]
		for bar in bars:draw_rect(bar.grow(1.),Color(outline,.7*fade))
		for bar in bars:draw_rect(bar,Color(ink,.95*fade))
		draw_rect(Rect2(p-Vector2(2.,2.),Vector2(4.,4.)),Color(Color.WHITE,.9*fade))

## The live chain above the hero: count, and a bar for the time left to extend it.
func draw_chain_badge() -> void:
	if world.chain<2 or world.state!="playing":return
	var tier: int=clampi(world.chain-2,0,4)
	var pulse: float=0. if host.options.reduced_motion or not host.motion_enabled else world.chain_pulse/CampaignStyle.PULSE_SECONDS
	var size: int=host.font_size(24+tier*2+roundi(pulse*7.))
	var label: String=host.t("chain_badge")%world.chain
	var width: float=font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x if font!=null else 60.
	var head: Vector2=at(world.player+Vector2(0,-124.))
	var left:=clampf(head.x-width*.5,8.,scene_w-width-8.)
	var top:=Vector2(left,maxf(host.world_hud_bottom(left,left+width)+size+8.,head.y))
	var outline:=Color("2a1b2e")
	for offset in [Vector2(-1,0),Vector2(1,0),Vector2(0,-1),Vector2(0,1)]:caption(label,top+offset*2.,size,outline)
	var inks:=chain_inks()
	caption(label,top,size,inks[mini(tier+1,4)])
	var bar:=Rect2(top+Vector2(0,6),Vector2(width,5))
	draw_rect(bar,outline)
	draw_rect(Rect2(bar.position+Vector2(1,1),Vector2((bar.size.x-2.)*clampf(world.chain_time/CampaignStyle.CHAIN_WINDOW,0.,1.),3)),inks[mini(tier+1,4)])

## A phone-legible caption centred on x with a dark backing; returns its baseline.
func boxed_caption(value: String,center_x: float,top: float,size: int) -> float:
	if font==null:return top
	var width:=font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var x:=clampf(center_x-width*.5,10.,scene_w-width-10.)
	var baseline:=maxf(top,host.world_hud_bottom(x-8.,x+width+8.)+size+8.)
	draw_rect(Rect2(Vector2(x-6.,baseline-size),Vector2(width+12.,size+8.)),Color("261f2acc"))
	draw_string(font,Vector2(x,baseline),value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color("fff2d4"))
	return baseline

func caption(value: String,p: Vector2,size: int,ink: Color=Color("fff2d4")) -> void:
	if font!=null: draw_string(font,p,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,ink)

func draw_handoff(npc: Dictionary, pose: Dictionary, growth: float, facing: int, age: float) -> void:
	var reach:=smoothstep(CampaignRescue.PRESENT_GIFT-.18,CampaignRescue.PRESENT_GIFT,age)
	var release:=CampaignRescue.PRESENT_GIFT
	var travel:=clampf(inverse_lerp(release,CampaignRescue.DROP_GIFT,age),0.,1.)
	var base:=Vector2(npc.x,npc.y)
	var hand: Vector2=pose.offset+Vector2(pose.size)*PALMS[int(npc.variant)]
	var scale_xy:=Vector2(facing,1.)*growth
	var lift:=Vector2(-15.,-7.)
	var wrist:=base+scale_xy*hand
	var palm:=wrist+scale_xy*lift*reach*(1.-smoothstep(0.,.44,travel))
	# Extend the gloved hand from the existing cuff and withdraw after release.
	if wrist.distance_to(palm)>3.:
		var start:=at(wrist)
		var end:=at(palm)
		draw_line(start,end,Color("391f27"),6.*growth)
		draw_line(start,end,Color("be7e52"),4.*growth)
		draw_circle(end,4.*growth,Color("391f27"))
		draw_circle(end,2.8*growth,Color("ffe0a7"))
		draw_line(end+Vector2(-2,-1),end+Vector2(2,-1),Color("fff1ca"),growth)
	var raised:=base+scale_xy*(hand+lift+Vector2(-2.,-9.))
	# The wide coupler rests across the extended palm. Its size is fixed
	# in world pixels, independent of the technician's body scale.
	if str(npc.gift)=="relay_part":
		raised=wrist+scale_xy*lift+Vector2(-15.*facing,-5.)
	var origin:=wrist.lerp(raised,reach)
	var gift:=CampaignRescue.gift_arc(origin,CampaignRescue.gift_landing(world,npc),travel)
	if str(npc.gift)=="relay_part":
		if reach>.35:CampaignRoutes.draw_part(self,gift)
	elif reach>.05:
		draw_pose(item_bank.pose(str(npc.gift)),gift,1,lerpf(.72,1.,travel)*reach)

func draw_jump_meter() -> void:
	var anchor:=at(world.player+Vector2(-32.,-106.))
	anchor.x=clampf(anchor.x,4.,scene_w-68.)
	var ratio:=world.jump_meter()
	var ink:=Color("241c30")
	var fill:=Color("ffdc99") if world.charging else Color("e5ccbc")
	if ratio>=1.:fill=Color("95efdc")
	draw_rect(Rect2(anchor,Vector2(64,10)),ink)
	for i in 4:
		var origin:=anchor+Vector2(3+15*i,2)
		draw_rect(Rect2(origin,Vector2(13,6)),Color("57465b"))
		var length:=floorf(clampf(ratio*4.-i,0.,1.)*13.)
		if length>0.:draw_rect(Rect2(origin,Vector2(length,6)),fill)
	if ratio>=1.:
		var tip:=anchor+Vector2(32,-9)
		for i in 3:
			draw_rect(Rect2(tip+Vector2(-2*i,2*i),Vector2(2+i*4,2)),ink)
			draw_rect(Rect2(tip+Vector2(-2*i+1,2*i+1),Vector2(i*4,2)),fill)

func small_health(p: Vector2,width: float,ratio: float) -> void:
	draw_rect(Rect2(p,Vector2(width,7)),Color("332638"))
	draw_rect(Rect2(p+Vector2(1,1),Vector2((width-2.)*clampf(ratio,0,1),5)),Color("e9ba7e"))

func draw_npcs(mounted_front: bool) -> void:
	for npc in world.npcs:
		if float(npc.x)<camera_x-150. or float(npc.x)>camera_x+scene_w+150.:continue
		if str(npc.secret)!="" and not world.discovered.has(str(npc.secret)):continue
		var phase: String=str(npc.get("phase","free" if bool(npc.freed) else "bound"))
		if (bool(world.mount.ridden) and phase=="thanks")!=mounted_front:continue
		var age: float=float(npc.get("thank_age",0.))
		if phase=="departed" and age>CampaignRescue.DEPART_END:continue
		var animated: bool=host.motion_enabled and not host.options.reduced_motion
		var frame: int=posmod(int(world.time*2.),2) if animated else 0
		if phase in ["free","departed"]:
			frame=CampaignRescue.walk_frame(npc,animated)
			if CampaignRescue.clip_name(npc)=="rescue_react":
				frame=3 if animated and float(npc.free_age)>=.11 else 2
		elif phase=="thanks":frame=3 if age>CampaignRescue.DEPART_AT-.12 else 4
		var landing_step:=phase=="thanks" and animated and age<.09 and npc.has("contact_frame")
		if landing_step:frame=int(npc.contact_frame)
		var gift_beat: int=CampaignRescue.gift_gesture(age,animated) if phase=="thanks" else -1
		var npc_pose: Dictionary=catalogue.gift_pose(int(npc.variant),gift_beat) if gift_beat>=0 else catalogue.pose("rescue-npcs",int(npc.variant),frame)
		var growth: float=npc_growth(int(npc.variant))
		if str(npc.gift)=="relay_part":growth*=TECHNICIAN_HEIGHT_RATIO/NPC_HEIGHT_RATIO
		var npc_direction: int=npc_draw_direction(int(npc.get("facing",-1))) if phase!="bound" else 1
		if landing_step:npc_direction=npc_draw_direction(int(npc.contact_facing))
		draw_pose(npc_pose,Vector2(float(npc.x),float(npc.y)),npc_direction,growth)
		if phase=="thanks" and animated and gift_beat>=0 and age<CampaignRescue.DROP_GIFT:
			draw_handoff(npc,npc_pose,growth,npc_direction,age)
		var p := at(Vector2(float(npc.x),float(npc.y)))
		var label_top: float=maxf(46.,p.y+minf(-90.,float(npc_pose.offset.y)*growth-12.))
		if phase=="thanks" and age<2.4:
			var thanks_size: int=host.font_size(17)
			var thanks_at:=boxed_caption(host.t("thanks"),p.x,label_top,thanks_size)
			if age>CampaignRescue.DROP_GIFT:
				var kind:=str(npc.gift)
				var supply:=str(ForgeItemBank.SUPPLY_LABELS.get(kind,""))
				var gift_label: String=host.t(kind) if supply.is_empty() else CampaignFieldUI.text(host,supply)
				# Stack under the thanks box (its bottom is thanks_at+8) with a 4px gap.
				var gift_size: int=host.font_size(16)
				boxed_caption(gift_label,p.x,thanks_at+12.+gift_size,gift_size)
