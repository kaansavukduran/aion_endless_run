class_name CampaignRescue
extends RefCounted

## The gun action becomes a short, non-combat knife interaction near a captive.
## Authored coordinates and stable reward IDs survive retry and save/resume.
const COUNTS := {"shore":3,"quay":2,"canopy":0,"causeway":1,"water":9,"terrace":10,"roots":11,"relay":4,"arena":4}
const ROLES := ["keeper","technician","courier","gardener","observer","archivist"]
const REGIONAL_ROLES := {"shore":["keeper","technician","courier"],"quay":["technician","keeper"],"causeway":["keeper"],"water":["observer","keeper","technician","courier"],"terrace":["gardener","keeper","courier","technician"],"roots":["archivist","technician","keeper","courier"],"relay":["technician","archivist","keeper","courier"],"arena":["keeper","technician","courier","archivist"]}
const GIFTS := ["heavy","repair","beam","shield","scatter","points","arc","grenade","seeker","haste","power","reveal","magnet","disc","harpoon","spore","rocket","nova"]
const CUT_SECONDS := .6
const CONTACT := .3
const CUT_SWING := [-.20, -.56, -.30, 0., .42, .28]
const CUT_BLADE := [Vector2(1,-2),Vector2(21,-2),Vector2(25,0),Vector2(1,2)]
## The belt ropes in both bound cels, relative to each registered atlas origin.
const ROPE_BANDS := [
	Rect2(-32,-41,50,10), Rect2(-25,-41,43,8),
	Rect2(-26,-39,51,8), Rect2(-27,-38,48,8),
	Rect2(-21,-37,44,8), Rect2(-22,-39,45,8),
	Rect2(-18,-36,43,8), Rect2(-21,-39,46,8),
]
const WALK_FRAMES := [6,7,8,9,10,11,12,13,14,15,16,17]
const WALK_CYCLE_DISTANCE := 56.
const BALANCED_FRAME := 9
const WALK_SPEED := 52.
const WALK_START_TIME := .16
const DEPART_AT := 1.7
const DEPART_END := 4.8
const PRESENT_GIFT := .45
const DROP_GIFT := .90
## Explicit NPC animation/state contract for runtime & Sol 6.2 art handoff.
const NPC_ANIM_SPEC := {
	"idle_bound":{"phase":"bound","frames":[0,1],"loop":true,"foot":[0,0],"body":[0,-40],"event":"cut_or_shot"},
	"rescue_react":{"phase":"free","frames":[2],"loop":false,"until":0.18,"foot":[0,0],"body":[0,-40],"event":"rescue"},
	"free_roam":{"phase":"free","frames":WALK_FRAMES,"loop":true,"foot":[0,0],"body":[0,-40],"event":"npc_contact"},
	"salute_thanks":{"phase":"thanks","frames":[4],"loop":false,"until":PRESENT_GIFT,"foot":[0,0],"body":[0,-40],"event":"npc_contact"},
	"drop_gift":{"phase":"thanks","frames":[5],"loop":false,"from":PRESENT_GIFT,"until":DEPART_AT,"foot":[0,0],"body":[0,-40],"event":"gift_drop"},
	"depart_walk":{"phase":"departed","frames":WALK_FRAMES,"loop":true,"until":DEPART_END,"foot":[0,0],"body":[0,-40],"event":"courier_cover"}
}

static func clip_name(n: Dictionary) -> String:
	var phase: String=str(n.get("phase","free" if bool(n.get("freed",false)) else "bound"))
	if phase=="bound":return "idle_bound"
	if phase=="free":return "rescue_react" if float(n.get("free_age",0.))<.18 else "free_roam"
	if phase=="thanks":return "salute_thanks" if float(n.get("thank_age",0.))<PRESENT_GIFT else "drop_gift"
	return "depart_walk"

static func populate(w) -> void:
	for i in int(COUNTS.get(w.section,0)):
		var id: String = w.section+":keeper"+("" if i==0 else ":"+str(i))
		var count: int=COUNTS[w.section]
		var x: float=lerpf(550.,w.length()-900.,float(i)/maxf(1.,count-1))
		if i==0:x=w.length()*.55 # Keep the original keeper's location and ID.
		if w.section=="arena" and i==2:x=w.length()*.46 # Leave clear silhouettes and independent approach space.
		var y:=0.
		var secret: String=""
		if w.section in ["water","terrace","roots"] and i in [count-2,count-1]:
			secret=w.section+":secret:"+str(i-(count-2));x=w.length()*(.30 if i==count-2 else .68);y=-140.
			w.platforms.append(Rect2(x-100.,y,200.,18.));w.platforms.append(Rect2(x-220.,-70.,140.,18.))
		for pit in w.pits:
			if x>pit.x-45. and x<pit.y+45.:x=pit.x-65.
		if secret.is_empty():y=w.floor_at(x)
		var index: int=abs(w.section.hash())+i
		var freed: bool=w.rescued.has(id)
		var claimed: bool=w.awarded.has(id+":gift") or w.taken.has(id+":supply")
		var dropped: bool=w.gift_drops.has(id)
		var roles: Array=REGIONAL_ROLES.get(w.section,ROLES)
		var role: String=str(roles[posmod(i,roles.size())])
		if secret!="":role={"water":"observer","terrace":"gardener","roots":"archivist"}[w.section]
		var npc_entry: Dictionary={"id":id,"x":x,"home_x":x,"y":y,"freed":freed,"variant":posmod(index,8),"role":role,"gift":GIFTS[posmod(index,GIFTS.size())] if i>0 else "heavy","free_age":99. if freed and (claimed or dropped) else 0.,"phase":("departed" if claimed or dropped else ("thanks" if w.greeted.has(id) else "free")) if freed else "bound","thank_age":99. if claimed or dropped else 0.,"facing":-1,"roam_clock":0.,"secret":secret}
		npc_entry.clip=clip_name(npc_entry)
		w.npcs.append(npc_entry)
	for n in w.npcs:
		var id: String=str(n.id)
		if w.gift_drops.has(id) and not w.taken.has(id+":supply"):
			var item: Dictionary=Dictionary(w.gift_drops[id]).duplicate(true)
			item.kind=CampaignWeapons.canonical_kind(str(item.kind))
			item.age=0. # A resumed gift remains visible before contact can claim it.
			w.pickups.append(item)
	# A cage protects an actual captive, rather than being an unrelated prop.
	for o in w.objects:
		if o.kind!="cage" or bool(o.get("vacant",false)) or w.npcs.is_empty():continue
		var candidates: Array=w.npcs.filter(func(n):return str(n.secret)=="" and not n.has("cage"))
		candidates.sort_custom(func(a,b):return absf(float(a.x)-float(o.x))<absf(float(b.x)-float(o.x)))
		if not candidates.is_empty():
			var n: Dictionary=candidates[0];o.x=n.x;o.y=n.y;n.cage=str(o.id)
			if bool(n.freed):o.active=true

static func cut_frame(remaining: float) -> int:
	# Preserve the contact cel when substeps land on the boundary of a frame.
	return clampi(int((CUT_SECONDS-remaining+.000001)*10.),0,5)

static func knife_reachable_state(w) -> bool:
	return w.state=="playing" and w.grounded() and not w.crouching() and not bool(w.mount.ridden) \
		and w.mount_transition=="" and w.hurt_time<=0. and not MissionHeroAbilities.active(w) and w.grenade_throw.is_empty()

static func rope_band(n: Dictionary) -> Rect2:
	var row:=int(n.get("variant",0))
	var atlas: Dictionary=CampaignCatalog.DATA.data.atlases["rescue-npcs"]
	var body: Array=atlas.frames[row][6].body_bounds
	var ratio:=1.6 if n.get("gift","")=="relay_part" else 1.75
	var scale:=float(M1HeroArt.metrics("aion","idle_fire",0).height)*ratio/float(body[3]-body[1])
	var band: Rect2=ROPE_BANDS[row]
	return Rect2(Vector2(float(n.x),float(n.y))+band.position*scale,band.size*scale)

static func bound_rope_available(w,n: Dictionary) -> bool:
	if bool(n.freed) or (str(n.secret)!="" and not w.discovered.has(str(n.secret))):return false
	return not w.objects.any(func(o):return str(o.id)==str(n.get("cage","")) and not bool(o.active))

static func blade_pose(w,body: Dictionary,n: Dictionary,swing: float) -> Dictionary:
	var face:=int(body.mirror)
	var pose:=M1HeroArt.metrics(str(body.hero),str(body.action),int(body.frame))
	var origin: Vector2=w.player+Vector2(pose.grip_local)*Vector2(face,1)
	var angle:=swing
	if not n.is_empty() and (float(n.x)-w.player.x)*face>=0.:
		var band:=rope_band(n)
		# The tip reaches the first visible strand ahead of the wrist from
		# either side. Keep a little blade in front when silhouettes overlap.
		var target_x:=clampf(origin.x+face*6.,band.position.x+2.,band.end.x-2.)
		var cut:=Vector2((target_x-origin.x)*face,band.get_center().y-origin.y)
		angle+=clampf(cut.angle(),-1.25,1.25)
	var direction:=Vector2(face,0).rotated(angle*face)
	return {"origin":origin,"angle":angle*face,"mirror":face,"root":origin+direction,"tip":origin+direction*CUT_BLADE[2].x}

static func cut_blade(w,body: Dictionary) -> Dictionary:
	for n in w.npcs:
		if str(n.id)==w.rescue_target:
			return blade_pose(w,body,n,CUT_SWING[int(body.frame)] if w.pose_motion_enabled else 0.)
	return blade_pose(w,body,{},CUT_SWING[int(body.frame)] if w.pose_motion_enabled else 0.)

static func blade_reaches(blade: Dictionary,n: Dictionary) -> bool:
	return crosses_rect(blade.root,blade.tip,rope_band(n))

static func nearest(w) -> Dictionary:
	if not knife_reachable_state(w):return {}
	var closest: Dictionary={}
	var distance:=INF
	var face:=M1CombatArt.body_facing(w)
	var action: String="rescue_cut" if M1HeroActionArt.supports(w.character,"rescue_cut") else "idle_fire"
	var body: Dictionary={"hero":w.character,"action":action,"frame":3 if w.pose_motion_enabled else 0,"mirror":face}
	for n in w.npcs:
		var dx: float=(float(n.x)-w.player.x)*face
		if dx<0. or dx>=minf(distance,90.) or absf(float(n.y)-w.player.y)>=25.:continue
		if not bound_rope_available(w,n) or not blade_reaches(blade_pose(w,body,n,0.),n):continue
		closest=n;distance=dx
	return closest

static func cut_target(w) -> Dictionary:
	if absf(w.aim_direction.y)>=.25 or not w.close_enemy().is_empty() or MissionHeroAbilities.compact(w):
		return {}
	return nearest(w)

static func begin(w) -> bool:
	if w.rescue_time>0. or w.rescue_latched:return false
	var n:=cut_target(w)
	if n.is_empty():return false
	w.rescue_target=str(n.id);w.rescue_time=CUT_SECONDS;w.rescue_contact=false;w.rescue_latched=true
	w.fire_held=false;w.shot_flash=0.;w.melee_time=0.;w.velocity.x=0.;w.fire_time=CUT_SECONDS
	w.charging=false;w.charge_time=0.;w.jump_held=false;w.waiting_to_charge=false;w.jump_hold_before_charge=0.
	w.pending_events.append("cut")
	return true

## A shot may free the rope even when the player is too far away to use a
## knife. The contact test uses the whole travelled segment, including beams.
static func hit_rope(w,from: Vector2,to: Vector2) -> bool:
	for n in w.npcs:
		if bool(n.freed):continue
		# Cheap swept-segment test first; secrecy/cage lookups only for a real crossing.
		var rope:=Rect2(float(n.x)-25.,float(n.y)-120.,50.,100.)
		if not crosses_rect(from,to,rope):continue
		if str(n.secret)!="" and not w.discovered.has(str(n.secret)):continue
		if w.objects.any(func(o):return str(o.id)==str(n.get("cage","")) and not bool(o.active)):continue
		w.rescue(n)
		return true
	return false

## Area attacks use the same secrecy/cage protection as travelling bullets.
static func blast_ropes(w,centre: Vector2,radius: float) -> void:
	for n in w.npcs:
		if bool(n.freed):continue
		var nearest:=Vector2(clampf(centre.x,float(n.x)-25.,float(n.x)+25.),clampf(centre.y,float(n.y)-120.,float(n.y)-20.))
		if centre.distance_to(nearest)>radius:continue
		if str(n.secret)!="" and not w.discovered.has(str(n.secret)):continue
		if w.objects.any(func(o):return str(o.id)==str(n.get("cage","")) and not bool(o.active)):continue
		w.rescue(n)

static func crosses_rect(from: Vector2,to: Vector2,rect: Rect2) -> bool:
	if maxf(from.x,to.x)<rect.position.x or minf(from.x,to.x)>rect.end.x or maxf(from.y,to.y)<rect.position.y or minf(from.y,to.y)>rect.end.y:return false
	if rect.has_point(from) or rect.has_point(to):return true
	var corners: Array[Vector2]=[rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]
	for i in 4:
		if Geometry2D.segment_intersects_segment(from,to,corners[i],corners[(i+1)%4])!=null:return true
	return false

static func supported_height(w,n: Dictionary,x: float) -> float:
	var y:=float(n.y)
	if str(n.get("secret","")).is_empty():
		var floor_y: float=w.floor_at(x,y)
		# Follow grades on this level. A discrete drop to another floor is a ledge.
		if CampaignGround.has_floor(floor_y) and absf(floor_y-y)<=absf(x-float(n.x))+1.:
			return floor_y
	for platform in w.platforms:
		if w.disabled_platforms.has(platform.position.x):continue
		if absf(platform.position.y-y)<.1 and x>=platform.position.x+4. and x<=platform.end.x-4.:
			return platform.position.y
	return CampaignGround.VOID_HEIGHT

static func handover(w,n: Dictionary) -> void:
	var id: String=str(n.id)
	if w.awarded.has(id+":gift") or w.taken.has(id+":supply") or w.gift_drops.has(id):return
	# A visible bag extraction produces a real item. Thanks/contact alone is
	# not a weapon/ammunition grant; only touching this pickup claims it.
	var landing:=gift_landing(w,n)
	var item: Dictionary={"id":id+":supply","kind":str(n.gift),"x":landing.x,"y":landing.y,"rescue_id":id,"role":str(n.role),"age":0.,"from_bag":true}
	w.gift_drops[id]=item.duplicate(true);w.pickups.append(item)
	w.pending_events.append("gift_drop")

static func gift_landing(w,n: Dictionary) -> Vector2:
	var direction: int=int(n.get("facing",-1))
	for reach in [100.,75.]:
		var x:=float(n.x)+direction*float(reach)
		var floor_y:=supported_height(w,n,x)
		if CampaignGround.has_floor(floor_y):return Vector2(x,floor_y-25.)
	return Vector2(float(n.x),float(n.y)-25.)

static func gift_arc(bag: Vector2,landing: Vector2,progress: float) -> Vector2:
	var t:=clampf(progress,0.,1.)
	return bag.lerp(landing,t)-Vector2(0.,56.*t*(1.-t))

static func on_gift_collected(w,item: Dictionary) -> void:
	var id: String=str(item.rescue_id)
	if w.awarded.has(id+":gift"):return
	w.award(id+":gift",0);w.gift_drops.erase(id)
	w.supply(id+":supply",1)
	if w.character=="sheep":w.flock=mini(AionCampaignWorld.MAX_FLOCK,w.flock+1)
	var route_part: bool=item.get("kind")=="relay_part"
	if not route_part and (not str(w.notice).begins_with("story_") or w.notice_time<=0.):
		w.notice="arc_maintenance" if item.get("role","")=="archivist" else "arc_thanks";w.notice_time=2.
	w.pending_events.append("rescue_gift")
	if item.get("role","")=="technician":
		w.supply(id+":technician",1)
		if not route_part:
			for o in w.objects:
				if o.kind=="gate" and absf(float(o.x)-float(item.x))<400.:o.active=true;w.activated[str(o.id)]=true

static func valid_gift(kind: String) -> bool:
	return CampaignWeapons.canonical_kind(kind) in GIFTS or kind=="relay_part"

## Hand opens the satchel on PRESENT_GIFT, the same instant the pickup leaves.
## Negative selects the existing folded-hands salute. Beat 2 is the release key.
static func gift_gesture(age: float, animated: bool) -> int:
	if not animated:return -1 if age<PRESENT_GIFT else 2
	if age<PRESENT_GIFT-.18:return -1
	if age<PRESENT_GIFT-.13:return 0
	if age<PRESENT_GIFT-.09:return 5
	if age<PRESENT_GIFT-.045:return 1
	if age<PRESENT_GIFT:return 6
	if age<PRESENT_GIFT+.12:return 2
	if age<DROP_GIFT-.15:return 3
	if age<DROP_GIFT:return 7
	if age>DEPART_AT-.18:return -1
	return 4

static func walk_frame(n: Dictionary, animated: bool) -> int:
	if not animated or bool(n.get("gait_stopped",false)):return BALANCED_FRAME
	var travel:=float(n.get("stride_distance",0.))-float(n.get("stride_origin",0.))
	var fraction:=fposmod(travel,WALK_CYCLE_DISTANCE)/WALK_CYCLE_DISTANCE
	return WALK_FRAMES[floori(fraction*WALK_FRAMES.size())]


## Integral of a linear start, so touch and desktop cover the same distance.
static func departure_distance(age: float) -> float:
	var t:=clampf(age-DEPART_AT,0.,DEPART_END-DEPART_AT)
	if t<WALK_START_TIME:return WALK_SPEED*t*t/(2.*WALK_START_TIME)
	return WALK_SPEED*(t-WALK_START_TIME*.5)

static func plant_feet(n: Dictionary,stopped: bool) -> void:
	n.stride_origin=float(n.get("stride_distance",0.))
	n.gait_stopped=stopped

static func walk_to(w,n: Dictionary,x: float,facing: int) -> bool:
	var y:=supported_height(w,n,x)
	if not CampaignGround.has_floor(y):return false
	# Stop at a wall or a low ceiling, as at a ledge, instead of walking into it.
	if CampaignRoutes.solid_at(w,Vector2(x,y-60.)):return false
	var travel:=Vector2(x-float(n.x),y-float(n.y)).length()
	n.stride_distance=float(n.get("stride_distance",0.))+travel
	n.x=x
	n.y=y
	n.facing=facing
	n.gait_stopped=false
	return true

static func step(w,dt: float) -> void:
	if w.rescue_time>0.:
		w.rescue_time=maxf(0.,w.rescue_time-dt)
		if not w.rescue_contact and w.rescue_time<=CUT_SECONDS-CONTACT+.000001:
			w.rescue_contact=true
			for n in w.npcs:
				if str(n.id)!=w.rescue_target or not knife_reachable_state(w) or not bound_rope_available(w,n):continue
				var body:=M1CombatArt.body_spec(w)
				if (float(n.x)-w.player.x)*int(body.mirror)>=0. and blade_reaches(cut_blade(w,body),n):w.rescue(n)
				break
	for n in w.npcs:
		if not bool(n.freed):continue
		n.free_age=float(n.free_age)+dt
		var phase: String=str(n.get("phase","free"))
		if phase=="free":
			if float(n.free_age)<.18:continue
			var walk_dt:=minf(dt,float(n.free_age)-.18)
			n.roam_clock=float(n.get("roam_clock",0.))+walk_dt
			var facing: int=int(n.get("facing",-1))
			var approach:=1.
			var gap: float=(w.player.x-float(n.x))*facing
			if gap>0. and absf(w.player.y-float(n.y))<30.:
				approach=lerpf(.7,1.,clampf((gap-48.)/32.,0.,1.))
			var step_x:=facing*WALK_SPEED*walk_dt*approach
			var next:=float(n.x)+step_x
			var limit: bool=absf(next-float(n.get("home_x",n.x)))>90. or next<35. or next>w.length()-90.
			if limit or float(n.roam_clock)>1.5+float(int(n.variant)%3)*.25 or not walk_to(w,n,next,facing):
				var can_turn:=CampaignGround.has_floor(supported_height(w,n,float(n.x)-step_x))
				if can_turn:n.facing=-facing
				plant_feet(n,not can_turn)
				n.roam_clock=0.
			if w.state=="playing" and float(n.free_age)>.2 and w.touches_npc(n):
				n.contact_frame=walk_frame(n,true)
				n.contact_facing=n.facing
				n.phase="thanks";n.thank_age=0.;n.facing=1 if w.player.x>float(n.x) else -1
				plant_feet(n,true)
				w.greeted[str(n.id)]=true;w.pending_events.append("npc_contact")
		elif phase in ["thanks","departed"]:
			n.thank_age=float(n.get("thank_age",0.))+dt
			if phase=="thanks" and float(n.thank_age)>=DROP_GIFT:handover(w,n)
			if phase=="thanks" and float(n.thank_age)>=DEPART_AT:
				n.phase="departed"
				n.facing=-1
				plant_feet(n,false)
			if str(n.phase)=="departed" and float(n.thank_age)-dt<DEPART_END:
				var distance:=departure_distance(float(n.thank_age))-departure_distance(float(n.thank_age)-dt)
				if distance>0. and not walk_to(w,n,float(n.x)-distance,-1):
					plant_feet(n,true)
			if n.role=="courier" and w.awarded.has(str(n.id)+":gift") and float(n.thank_age)>1.3 and float(n.thank_age)<4.2:
				if int(float(n.thank_age)*2.)!=int((float(n.thank_age)-dt)*2.):
					var origin:=Vector2(float(n.x),float(n.y)-40.)
					var aim:=Vector2(w.facing,0.)
					var best_d:=520.
					for e in w.enemies:
						if bool(e.defeated) or CampaignEnemies.hidden(e):continue
						var ep:=Vector2(float(e.x),float(e.y)-30.)
						var d: float=origin.distance_to(ep)
						if d<best_d:best_d=d;aim=(ep-origin).normalized()
					w.bullets.append({"p":origin,"v":aim*600.,"owner":"hero","age":0.,"kind":"helper","damage":1,"pierce":0,"hit":[]})
		n.clip=clip_name(n)
