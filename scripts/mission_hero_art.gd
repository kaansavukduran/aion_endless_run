class_name MissionHeroArt
extends RefCounted

## Original Armadillo/Frog sheets, independent of existing hero silhouettes.
## A single fixed scale per animal is used for every action and every frame.
const DATA=preload("res://assets/MISSION-HEROES-PROVENANCE.json")
const HEROES := ["armadillo","frog"]
static var images: Dictionary={}
static var cache: Dictionary={}

static func has(hero: String) -> bool:return hero in HEROES
static func owns(hero: String) -> bool:return has(hero)

static func actions(hero: String) -> Array:
	var result: Array=[]
	for action in DATA.data.clips:
		if str(DATA.data.clips[action].get("hero",hero))==hero:result.append(action)
	return result

static func clip_spec(hero: String,action: String) -> Dictionary:
	assert(has(hero),"Unknown Mission hero: "+hero)
	var name: String=action if DATA.data.clips.has(action) else "idle"
	var clip: Dictionary=DATA.data.clips[name]
	return {"frames":int(clip.frames),"fps":float(clip.fps),"loop":bool(clip.loop)}

static func metrics(hero: String,action: String,frame: int=0) -> Dictionary:
	assert(has(hero),"Unknown Mission hero: "+hero)
	var name: String=action if DATA.data.clips.has(action) else "idle"
	var row: int=int(DATA.data.clips[name].row)
	var atlas_key: String=str(DATA.data.clips[name].get("atlas",hero)) if str(DATA.data.clips[name].get("hero",hero))==hero else hero
	frame=clampi(frame,0,5)
	var authored_frame: int=frame
	var overrides: Dictionary=DATA.data.get("runtime_overrides",{}).get(hero,{})
	if overrides.has(name):
		var override: Dictionary=overrides[name]
		atlas_key=str(override.atlas);row=int(override.row);authored_frame=int(override.order[frame])
	var atlas: Dictionary=DATA.data.atlases[atlas_key]
	var f: Dictionary=atlas.rows[row][authored_frame]
	var rect: Array=f.rect;var scale: float=float(atlas.scale)
	var origin:=Vector2(float(f.origin[0]),float(f.origin[1]))
	var offset: Vector2=(Vector2(float(rect[0])-2.,float(rect[1])-2.)-origin)*scale
	var mouth:=Vector2(float(f.mouth[0]),float(f.mouth[1]))
	# These two stationary atlas rows used the face edge as a proxy for the
	# jaw. Move the cast socket onto the painted tongue in the open cels.
	if hero=="frog" and name=="skill" and frame in [2,3,4]:
		mouth+=[Vector2(-11,-10),Vector2(-12,-9),Vector2(-13,-10)][frame-2]
	if hero=="frog" and name=="skill_crouch" and frame in [2,4]:
		mouth+=Vector2(-13,-8) if frame==2 else Vector2(-19,-8)
	var result: Dictionary={"offset":offset,"size":Vector2(float(rect[2])+4.,float(rect[3])+4.)*scale,"grip_local":(Vector2(float(f.grip[0]),float(f.grip[1]))-origin)*scale,"face_local":(mouth-origin)*scale,"height":float(rect[3])*scale,"source_key":"mission-hero-"+atlas_key,"atlas_key":atlas_key,"source_row":row,"source_frame":authored_frame,"source_scale":scale,"ground_contact":bool(f.ground_contact),"gun_embedded":false,"body_only":true}
	if f.has("grenade_hand"):
		result.grenade_hand_local=(Vector2(float(f.grenade_hand[0]),float(f.grenade_hand[1]))-origin)*scale
		result.grenade_embedded=false
	return result

static func pose(hero: String,action: String,frame: int=0) -> Dictionary:
	var spec:=metrics(hero,action,frame)
	var key: String=str(spec.atlas_key)
	var id:=key+":"+str(spec.source_row)+":"+str(spec.source_frame)
	if cache.has(id):return cache[id]
	if cache.size()>=48:cache.erase(cache.keys()[0])
	var atlas: Dictionary=DATA.data.atlases[key]
	var sheet_image: Image=RunnerSourcePixels.sheet("res://"+str(atlas.path))
	var f: Dictionary=atlas.rows[int(spec.source_row)][int(spec.source_frame)]
	var rect: Array=f.rect
	var crop:=Image.create_empty(int(rect[2])+4,int(rect[3])+4,false,Image.FORMAT_RGBA8)
	for run in RunnerSourcePixels.runs(f):
		crop.blit_rect(sheet_image,Rect2i(int(rect[0])+int(run[1]),int(rect[1])+int(run[0]),int(run[2]),1),Vector2i(int(run[1])+2,int(run[0])+2))
	spec.texture=MissionCostumeArt.texture(hero,spec,crop);cache[id]=spec
	return spec

# Light's two closed-eye drawings are a single blink. Giving both the
# normal 200 ms hold made the character look asleep for a third of idle.
static func idle_frame(hero: String, seconds: float) -> int:
	if hero != "frog":return posmod(int(seconds*5.), 6)
	var beat := fposmod(seconds, 3.6)
	if beat < 1.4:return 0
	if beat < 1.72:return 1
	if beat < 1.78:return 2
	if beat < 1.84:return 3
	if beat < 2.12:return 4
	return 5

static func body_spec(w,throw_elapsed: float=-1.) -> Dictionary:
	var action: String="idle";var frame: int=idle_frame(w.character,w.time)
	var face: int=MissionHeroAbilities.body_facing(w)
	var confined: bool=CampaignRoutes.low_ceiling(w)
	if w.state in ["dying","dead","respawn_pending","continue_offer"]:
		action="death";frame=CampaignLives.collapse_frame(w)
		if not confined and w.state=="dying" and w.death_time<CampaignLives.impact_duration(w.death_cause):
			action="hurt";frame=clampi(int(w.death_time/CampaignLives.impact_duration(w.death_cause)*4.),0,3)
		# Start from the animal's genuinely collapsed source cels under a real
		# roof. Early upright fall cels cannot fit the existing crawl hull.
		if confined:frame=3+clampi(int(w.death_time/.8*3.),0,2)
	elif w.hurt_time>0.:
		# This is an explicit constrained-pose adaptation, not a claim of new
		# low hurt drawings. Existing low blink/flinch + world hurt tint conveys
		# damage while keeping the head inside the actual collision clearance.
		action="crouch_fire" if confined else "hurt";frame=clampi(int((.3-w.hurt_time)*15.),0,5)
	elif not w.grenade_throw.is_empty():
		action="crouch_grenade_throw" if w.crouching() else "grenade_throw"
		frame=CampaignGrenade.frame_at(float(w.grenade_throw.elapsed) if throw_elapsed<0. else throw_elapsed)
		face=int(w.grenade_throw.direction)
	elif MissionHeroAbilities.active(w):
		action="skill"
		var phase: String=str(w.hero_skill.phase);var clock: float=float(w.hero_skill.clock)
		if w.character=="armadillo":
			match phase:
				"windup":frame=clampi(int(clock/MissionHeroAbilities.ROLL_WINDUP*2.),0,1)
				"roll":frame=2+posmod(int(clock*16.),2)
				"brake":frame=4
				_:frame=5
		else:
			match phase:
				"windup":frame=0 if clock<.06 else 1
				"extend","spit":frame=2
				"retract":frame=3 if float(w.hero_skill.extent)>90. else 4
				_:frame=5
			var gait: Dictionary=MissionFrogTongueArt.motion_spec(w,phase,face)
			if not gait.is_empty():
				action=str(gait.action);frame=int(gait.frame)
			elif w.crouching():
				action="skill_crouch"
				if phase=="retract" and frame==3:frame=2
		# Frogs may crouch and jump while attacking. The mouth remains attached
		# to the same body frame used by the renderer and hit segment.
	elif w.rescue_time>0. or (w.melee_time>0. and absf(w.velocity.x)<=1. and w.grounded()):
		# Shared action clocks own the interaction phase, including stationary
		# firing bodies. Locomotion/idle time must never replace a knife/cut cel.
		action="crouch_fire" if w.crouching() else "idle_fire"
		frame=CampaignRescue.cut_frame(w.rescue_time) if w.rescue_time>0. else clampi(int((.28-w.melee_time)/.28*6.),0,5)
	elif w.crouching() or w.charging:
		if w.charging:
			action="crouch_fire";frame=clampi(int(w.charge_ratio()*6.),0,5)
		elif absf(w.velocity.x)>1.:
			action="crouch_walk_back" if w.velocity.x*face<0. else "crouch_walk"
			frame=posmod(int(w.walk_distance/110.*6.),6)
		else:action="crouch_fire";frame=clampi(int((.18-w.shot_flash)/.18*6.),0,5) if w.shot_flash>0. else posmod(int(w.time*5.),6)
	elif not w.grounded():
		action="air_fire";frame=RunnerWorld.flight_frame_for(w.velocity.y,w.air_time,6)
	elif absf(w.velocity.x)>1.:
		action="walk_back" if w.velocity.x*face<0. else "walk"
		frame=posmod(int(w.walk_distance/174.*6.),6)
	elif w.shot_flash>0.:
		action="idle_fire";frame=clampi(int((.18-w.shot_flash)/.18*6.),0,5)
	if not w.pose_motion_enabled and w.grenade_throw.is_empty():frame=0
	else:frame=M1CombatArt.backstep_frame(action,frame)
	return {"hero":w.character,"action":action,"frame":frame,"mirror":face,"key":"mission-hero"}

## Three small earth chips arc backward from the actual shell contact point.
static func draw_shell_contacts(view) -> void:
	for contact in view.world.shell_contacts:
		var progress: float=clampf((view.world.time-float(contact.born))/MissionHeroAbilities.SHELL_CONTACT_LIFE,0.,1.)
		var center: Vector2=view.at(Vector2(contact.point))
		var direction: float=float(contact.direction)
		for i in 3:
			var offset:=Vector2(-direction*(3.+i*4.+progress*(8.+i*5.)),-3.-sin(progress*PI)*(4.+i*2.))
			var pixel: Vector2=(center+offset).round()
			var alpha: float=(1.-progress)*.78
			view.draw_rect(Rect2(pixel,Vector2(4.,3.)),Color(.38,.30,.24,alpha))
			view.draw_rect(Rect2(pixel,Vector2(3.,1.)),Color(.83,.69,.49,alpha))

const SPRINT_FIRE=preload("res://assets/m1-sprint-fire.png")
const SPRINT_CELL := Vector2i(128,72)
const SPRINT_RECT := Rect2(-84.,-68.,128.,72.)
const SPRINT_FRAMES := 8
const TONGUE_LENGTHS := [24,64,124,188,240]
const TONGUE_COLUMNS := [0,32,104,240,440]

static func draw_tongue(view) -> void:
	var w=view.world
	if w.character!="frog" or w.state not in ["playing","paused"] or w.hero_skill.is_empty() or float(w.hero_skill.get("extent",0.))<1.:return
	var retracting: bool = str(w.hero_skill.phase) == "retract" and w.pose_motion_enabled
	draw_tongue_segment(view,view.at(MissionHeroAbilities.mouth(w)),view.at(MissionHeroAbilities.tongue_tip(w)),retracting)

static func draw_tongue_segment(canvas,origin: Vector2,tip: Vector2,retracting: bool=false) -> void:
	var reach := origin.distance_to(tip)
	if reach < 1.:return
	# Choose the nearest longer drawing. The mouth, muscular shaft and gripping pad
	# remain one continuous silhouette, at most one source pixel per world pixel.
	var index := 0
	while index < TONGUE_LENGTHS.size()-1 and reach > float(TONGUE_LENGTHS[index]):
		index += 1
	var width := int(TONGUE_LENGTHS[index])
	var source := Rect2i(int(TONGUE_COLUMNS[index]),224+32*int(retracting),width,32)
	var mirror_y := -1. if tip.x < origin.x else 1.
	canvas.draw_set_transform(origin,(tip-origin).angle(),Vector2(1.,mirror_y))
	canvas.draw_texture_rect(CampaignProjectileArt.action_cel(source),Rect2(0.,-14.,reach,32.),false)
	canvas.draw_set_transform(Vector2.ZERO)

static func draw_sprint_fire(view,front: bool) -> void:
	var w=view.world
	if w.sprint_fire<=0. or bool(w.mount.ridden) or w.state not in ["playing","paused"]:return
	var frame:=posmod(int((MissionHeroAbilities.SPRINT_FIRE_TIME-w.sprint_fire)*16.),SPRINT_FRAMES) if w.pose_motion_enabled else 3
	var direction: float=-1. if w.velocity.x<0. else 1.
	var cell:=Rect2i(Vector2i(frame,int(front))*SPRINT_CELL,SPRINT_CELL)
	view.draw_set_transform(view.at(w.player),0.,Vector2(direction,1.))
	view.draw_texture_rect_region(SPRINT_FIRE,SPRINT_RECT,Rect2(cell))
	view.draw_set_transform(Vector2.ZERO)

static func draw_skill_status(view) -> void:
	var w=view.world
	if w.state!="playing" or bool(w.mount.ridden) or w.mount_transition!="":return
	if w.character=="frog":
		var remaining: float=w.frog_cooldown
		var duration:=MissionHeroAbilities.SWALLOW_COOLDOWN
		var phase: String=w.hero_skill.get("phase","")
		if phase in ["recover","cooldown"] and remaining<=0. and w.frog_meal.is_empty():
			duration=.30+MissionHeroAbilities.TONGUE_COOLDOWN
			var finish: float=.30 if phase=="recover" else 0.
			remaining=MissionHeroAbilities.TONGUE_COOLDOWN+finish-float(w.hero_skill.clock)
		if remaining<=0.:return
		var p: Vector2=view.at(Vector2(w.player)+Vector2(0.,-98.))
		p.y=maxf(p.y,86.)
		if w.charging:p.x+=38.
		draw_cooldown_ring(view,p,remaining,duration)
	elif w.character=="armadillo" and w.roll_charges<MissionHeroAbilities.ROLL_CHARGES:
		var p: Vector2=view.at(Vector2(w.player)+Vector2(0.,-92.))
		if w.roll_cooldown>0.:
			draw_cooldown_ring(view,p,w.roll_cooldown,MissionHeroAbilities.ROLL_COOLDOWN)
		else:
			for i in MissionHeroAbilities.ROLL_CHARGES:
				var corner:=p+Vector2(-16+12*i,-4)
				view.draw_rect(Rect2(corner,Vector2(10,9)),Color("322430"))
				view.draw_rect(Rect2(corner+Vector2(2,2),Vector2(6,5)),Color("ffc36b") if i<w.roll_charges else Color("684650"))

static func draw_cooldown_ring(view,p: Vector2,remaining: float,duration: float) -> void:
	view.draw_circle(p,18.,Color("251d2b"))
	var lit:=clampi(ceili(12.*remaining/duration),0,12)
	for i in 12:
		var at: Vector2=(p+Vector2.UP.rotated(TAU*float(i)/12.)*14.).round()
		view.draw_rect(Rect2(at-Vector2(2,2),Vector2(4,4)),Color("a7e391") if i<lit else Color("5b5365"))
	if view.font!=null and duration>=1.:
		var label:=str(ceili(remaining))
		var width: float=view.font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
		view.draw_string(view.font,p+Vector2(-width*.5,6.),label,HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("fbe9d5"))
