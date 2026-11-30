class_name CampaignRoutes
extends RefCounted

## Physical junctions: no choice state or dialog owns route selection.
## Each junction uses a different physical idea, read from the world itself:
## - fork_one (shore): a low crawlway passes under the solid pier house.
##   Beyond it, a stair reaches the middle causeway flag. The lower flag is
##   reached along the wet floor or through a drained service tunnel.
##   The raised roof and upper deck are reached from the entry walkways.
## - fork_two (canopy): the lower root channel is closed by a root-locked hatch.
##   Breaking its lock mechanism opens the floor. The upper service path has a
##   failing middle span that collapses a few seconds after it is stepped on.
## Rules live here; the view only draws these same rectangles (art-replaceable).
const FORKS := ["fork_one","fork_two"]
const DROP_X := 650.
const LOWER_FLOOR := 90.
const UPPER_FLOOR := -195.
const EXIT_X := 1480.
const WALKWAYS := [Rect2(280.,-65.,240.,20.),Rect2(510.,-130.,260.,20.),Rect2(740.,UPPER_FLOOR,1040.,22.)]
const MIDDLE_FLOOR := 0.
const MIDDLE_WALKWAYS := [Rect2(1214.,44.,130.,16.),Rect2(1370.,MIDDLE_FLOOR,390.,20.)]
const DRY_START := 1410.
const DRY_FLOOR := 162.
const DRY_EXIT_X := 1700.
const DRY_CACHE_DECK := Rect2(1520.,104.,132.,16.)
const DRY_RETURN_STEP := Rect2(1600.,49.,122.,16.)
const DRY_KEEPER_ID := "fork_one:pump:keeper"
const DRY_KEEPER_VARIANT := 6
const PUMP_X := 1360.
const PUMP_ID := "fork_one:pump"
const TECHNICIAN_ID := "fork_one:technician"
const TECHNICIAN_CAGE_ID := "fork_one:technician:cage"
const PUMP_PART_ID := "fork_one:technician:relay_part"
const DRY_SUPPLY_ID := "fork_one:pump:service-supply"
const DRY_CACHE_ID := "fork_one:pump:maintenance-cache"
const LIFT_DOCK := Rect2(142.,-24.,130.,16.)
const LIFT_TOP := -138.
const LIFT_PERIOD := 5.2
const LIFT_CANOPY := Rect2(133.,LIFT_TOP-105.,148.,12.)
const UPPER_CROW_APPROACH := 420.
const QUAY_CURRENT := Vector2(DROP_X,1188.)
const UPPER_CROW_INDEX := 803
const UPPER_LAUNCHER := {"id":"fork_one:lift:launcher","x":1042.,"y":UPPER_FLOOR-32.,"kind":"rocket"}
const CAUSEWAY_CAGE := "causeway:tactic:0"
const CAUSEWAY_BEETLE := "causeway:enemy:300"
const UPPER_SUPPLY := [
	{"id":"fork_one:upper:ammo","x":930.,"y":UPPER_FLOOR-32.,"kind":"pistol_ammo"},
	{"id":"fork_one:upper:grenades","x":1280.,"y":UPPER_FLOOR-32.,"kind":"grenade"},
]
const CAUSEWAY_PATROL := "causeway_relay_approach"
const CAUSEWAY_REWARD_ID := "causeway:patrol-bonus"
const CAUSEWAY_BONUS := 450
const ROOF_DEFLECTION_SECONDS := .30
const NOTICE_SECONDS := 2.8
const SHORE_WATCH_FRUIT := {"id":"shore:watch:fruit","x":5350.,"y":-147.,"kind":"fruit_3"}
const QUAY_DISPATCH_ROOF := Rect2(8536.,-139.,182.,18.)
const QUAY_DISPATCH_AMMO := {"id":"quay:dispatch:ammo","x":8625.,"y":-170.,"kind":"pistol_ammo"}
const APPROACH_BOARDS := {
	"shore":[5080.,"shore_roof_route","shore_below_route"],
	"quay":[8046.,"quay_roof_route","quay_below_route"],
	"relay":[3928.,"relay_roof_route","relay_below_route"],
}
const SHELTERS := {
	"shore":[Rect2(1010.,-106.,138.,18.),Rect2(2960.,-68.,180.,18.),Rect2(5220.,-116.,260.,18.)],
	"quay":[Rect2(2890.,-134.,260.,18.),QUAY_DISPATCH_ROOF],
	"fork_one":[LIFT_CANOPY,Rect2(850.,-286.,150.,17.)],
	"canopy":[Rect2(1030.,-99.,180.,18.)],
	"causeway":[Rect2(1515.,-204.,190.,18.)],
	"roots":[Rect2(7240.,-108.,180.,18.)],
	"relay":[Rect2(3930.,-160.,200.,18.)],
}
# fork_one pier house: solid from its roof (the upper deck) down to the crawl ceiling.
const PIER := Rect2(780.,UPPER_FLOOR,400.,230.)
const CRAWL_CEILING := 35.
const STAND_HEIGHT := 74.
const CROUCH_HEIGHT := 40.
const MOUNTED_HEIGHT := 132.
const BODY_HALF_WIDTH := 16.
# fork_two: a different stair rhythm; the middle span is a failing service bridge.
const SERVICE_WALKWAYS := [Rect2(360.,-80.,150.,20.),Rect2(540.,-140.,200.,18.),Rect2(720.,UPPER_FLOOR,1060.,22.)]
const SERVICE_BRIDGE_X := 540.
const SERVICE_BRIDGE_SECONDS := 2.4
const SERVICE_SUPPORT := Rect2(538.,-98.,69.,20.)
const HATCH_ID := "fork_two:root_lock"
const HATCH_LOCK_X := 820.
const HATCH_X := 900.
const YARD_END_X := 1400.

static func is_fork(section: String) -> bool:
	return section in FORKS

static func hatch_open(w) -> bool:
	return w.activated.has(HATCH_ID)

static func pump_open(w) -> bool:
	return w.activated.has(PUMP_ID)

static func pickup_exposed(w,item: Dictionary) -> bool:
	if str(item.id) in [DRY_SUPPLY_ID,DRY_CACHE_ID]:return pump_open(w)
	return w.section!="fork_two" or hatch_open(w) or float(item.y)<=floor_height(w,float(item.x))

static func lower_start(w) -> float:
	return HATCH_X if str(w.section)=="fork_two" else DROP_X

## y is the actor's support query height; the default asks for the lowest floor.
static func floor_height(w,x: float,y: float=1e9) -> float:
	if str(w.section)=="fork_two":
		return LOWER_FLOOR if hatch_open(w) and x>=HATCH_X else 0.
	if x<DROP_X:return 0.
	# The pier house roof is solid: nothing above it falls into the crawlway.
	if x>=PIER.position.x and x<=PIER.end.x and y<=CRAWL_CEILING:return UPPER_FLOOR
	return DRY_FLOOR if x>=DRY_START and pump_open(w) else LOWER_FLOOR

static func populate(w) -> void:
	# Clear the procedural corridor generated by older checkpoints. Everything
	# below is real geometry/loot; no invisible 'choose high/low' trigger at entry.
	w.enemies.clear();w.gates.clear();w.pits.clear();w.platforms.clear()
	w.pickups.clear();w.crates.clear();w.npcs.clear();w.objects.clear()
	w.zones.clear();w.rooms.clear();w.hazards.clear();w.encounters.clear()
	var second: bool=w.section=="fork_two"
	for surface in (SERVICE_WALKWAYS if second else WALKWAYS):w.platforms.append(surface)
	# The first channel opens into the pump and rescue, while the hatch yard
	# keeps its lower sentry.
	w.spawn_enemy("mirror" if second else "seed",1230.,UPPER_FLOOR,w.enemies.size())
	if second:
		w.spawn_enemy("conductor",1380.,LOWER_FLOOR,w.enemies.size())
		w.objects.append({"id":HATCH_ID,"kind":"relay","x":HATCH_LOCK_X,"y":0.,"hp":4,"active":hatch_open(w),"secret":""})
	var upper := [Vector2(400.,-115.),Vector2(470.,-115.),Vector2(600.,-175.),Vector2(700.,-175.)] if second else [Vector2(330.,-100.),Vector2(450.,-100.),Vector2(560.,-165.),Vector2(680.,-165.)]
	upper+=[Vector2(860.,-230.),Vector2(1000.,-230.),Vector2(1180.,-230.),Vector2(1380.,-230.)]
	# Lower loot marks the passage itself: a lit line through the crawlway, or
	# the root channel beneath the hatch once it opens.
	var lower := [Vector2(1000.,55.),Vector2(1120.,55.),Vector2(1260.,55.)] if second else [Vector2(860.,62.),Vector2(980.,62.),Vector2(1100.,62.)]
	var positions: Array=upper+lower
	for i in positions.size():
		var id: String=w.section+":route-fruit:"+str(i)
		if not w.taken.has(id):w.pickups.append({"id":id,"x":positions[i].x,"y":positions[i].y,"kind":"fruit_"+str(i%8)})
	# The harder lower passage pays out a usable supply where it ends.
	var supply: String=w.section+":passage-supply"
	if not w.taken.has(supply):
		w.pickups.append({"id":supply,"x":1300. if second else 1240.,"y":55.,"kind":"heal" if second else "grenade"})
	if not second:install_first_fork(w)

static func install_first_fork(w) -> void:
	for deck in MIDDLE_WALKWAYS:
		if deck not in w.platforms:w.platforms.append(deck)
	install_shelters(w)
	install_lift(w)
	install_fork_crow(w)
	for supply in UPPER_SUPPLY:install_pickup(w,supply)
	install_pickup(w,UPPER_LAUNCHER)
	if pump_open(w):install_dry_alcove(w)
	var freed: bool=w.rescued.has(TECHNICIAN_ID)
	var shown_gift: bool=w.gift_drops.has(TECHNICIAN_ID)
	var claimed: bool=w.taken.has(TECHNICIAN_ID+":supply") or w.awarded.has(TECHNICIAN_ID+":gift")
	if not w.objects.any(func(o):return str(o.id)==TECHNICIAN_CAGE_ID):
		w.objects.append({"id":TECHNICIAN_CAGE_ID,"kind":"cage","x":1250.,"y":LOWER_FLOOR,
			"hp":1,"active":freed or w.activated.has(TECHNICIAN_CAGE_ID),"secret":""})
	if not w.npcs.any(func(n):return str(n.id)==TECHNICIAN_ID):
		var phase: String="bound"
		if freed:phase="departed" if claimed or shown_gift else ("thanks" if w.greeted.has(TECHNICIAN_ID) else "free")
		var npc: Dictionary={"id":TECHNICIAN_ID,"x":1250.,"home_x":1250.,"y":LOWER_FLOOR,"freed":freed,
			"variant":2,"role":"technician","gift":"relay_part","phase":phase,"roam_clock":0.,"facing":-1,
			"free_age":99. if shown_gift or claimed else 0.,"thank_age":99. if shown_gift or claimed else 0.,
			"secret":"","cage":TECHNICIAN_CAGE_ID}
		npc.clip=CampaignRescue.clip_name(npc)
		w.npcs.append(npc)
	if shown_gift and not claimed and not w.pickups.any(func(item):return str(item.id)==TECHNICIAN_ID+":supply"):
		var drop: Dictionary=Dictionary(w.gift_drops[TECHNICIAN_ID]).duplicate(true)
		drop.age=0.
		w.pickups.append(drop)

static func install_pickup(w, item: Dictionary) -> void:
	if not w.taken.has(item.id) and not w.pickups.any(func(existing):return existing.id==item.id):
		w.pickups.append(item.duplicate())

static func install_dry_alcove(w) -> void:
	if DRY_CACHE_DECK not in w.platforms:w.platforms.append(DRY_CACHE_DECK)
	if DRY_RETURN_STEP not in w.platforms:w.platforms.append(DRY_RETURN_STEP)
	install_pickup(w,{"id":DRY_SUPPLY_ID,"x":1455.,"y":DRY_FLOOR-31.,"kind":"pistol_ammo"})
	install_pickup(w,{"id":DRY_CACHE_ID,"x":1588.,"y":DRY_CACHE_DECK.position.y-30.,"kind":"points"})
	if w.npcs.any(func(n):return n.id==DRY_KEEPER_ID):return
	var freed: bool=w.rescued.has(DRY_KEEPER_ID)
	var delivered: bool=w.awarded.has(DRY_KEEPER_ID+":gift") or w.gift_drops.has(DRY_KEEPER_ID)
	var phase: String="bound" if not freed else ("departed" if delivered else ("thanks" if w.greeted.has(DRY_KEEPER_ID) else "free"))
	var npc: Dictionary={"id":DRY_KEEPER_ID,"x":1600.,"home_x":1600.,"y":DRY_FLOOR,"freed":freed,
		"variant":DRY_KEEPER_VARIANT,"role":"keeper","gift":"points","phase":phase,"roam_clock":0.,"facing":-1,
		"free_age":99. if delivered else 0.,"thank_age":99. if delivered else 0.,"secret":""}
	npc.clip=CampaignRescue.clip_name(npc)
	w.npcs.append(npc)
	if w.gift_drops.has(DRY_KEEPER_ID) and not w.taken.has(DRY_KEEPER_ID+":supply"):
		install_pickup(w,w.gift_drops[DRY_KEEPER_ID])

static func lift_deck(clock: float) -> Rect2:
	var beat:=fposmod(clock,LIFT_PERIOD)
	var ascent:=smoothstep(1.,2.6,beat)-smoothstep(3.6,LIFT_PERIOD,beat)
	return Rect2(Vector2(LIFT_DOCK.position.x,lerpf(LIFT_DOCK.position.y,LIFT_TOP,ascent)),LIFT_DOCK.size)

static func is_lift(deck: Rect2) -> bool:
	return deck.position.x==LIFT_DOCK.position.x and deck.size==LIFT_DOCK.size

static func install_lift(w) -> void:
	if not w.platforms.any(is_lift):w.platforms.append(lift_deck(w.time))

static func step_lift(w) -> void:
	for i in w.platforms.size():
		var deck: Rect2=w.platforms[i]
		if not is_lift(deck):continue
		var next:=lift_deck(w.time)
		var contact:=foot(w)
		if not bool(w.mount.ridden) and w.drop_through_time<=0. and contact.x>=deck.position.x-9. and contact.x<=deck.end.x+9.:
			if absf(w.velocity.y)<1. and absf(contact.y-deck.position.y)<.1:
				w.player.y=next.position.y
			elif w.velocity.y>=0. and contact.y<=deck.position.y and contact.y>=next.position.y:
				w.player.y=next.position.y;w.velocity.y=0.
		w.platforms[i]=next
		return

static func install_fork_crow(w) -> void:
	var id: String="fork_one:enemy:"+str(UPPER_CROW_INDEX)
	if w.player.x>760. or w.awarded.has(id) or w.enemies.any(func(e):return e.id==id):return
	w.spawn_enemy("crow",728.,-328.,UPPER_CROW_INDEX)

static func channel_current(w) -> float:
	if bool(w.mount.ridden) or w.player.y!=LOWER_FLOOR:return 0.
	return 54. if w.player.x>=QUAY_CURRENT.x and w.player.x<QUAY_CURRENT.y else 0.

static func reward_causeway_patrol(w, defeated_id: String) -> void:
	if w.section!="causeway" or w.awarded.has(CAUSEWAY_REWARD_ID):return
	for encounter in w.encounters:
		if encounter.role!=CAUSEWAY_PATROL or defeated_id not in encounter.enemies:continue
		if encounter.enemies.all(func(id):return w.awarded.has(id)):
			w.award(CAUSEWAY_REWARD_ID,CAUSEWAY_BONUS)
			var before:=CampaignWeapons.sidearm_stock(w)
			CampaignWeapons.grant_sidearm(w,18)
			w.pending_events.append("mechanism")
			notify(w,"arc_route_patrol_clear" if CampaignWeapons.sidearm_stock(w)>before else "arc_route_patrol_points")
		return

static func install_shelters(w) -> void:
	for deck in SHELTERS.get(w.section,[]):
		if deck not in w.platforms:w.platforms.append(deck)
	if w.section=="shore":install_pickup(w,SHORE_WATCH_FRUIT)
	if w.section=="quay":install_pickup(w,QUAY_DISPATCH_AMMO)

static func clear_open_route_locks(w) -> void:
	# Kept in the encounter schema to read old saves, never restored as active locks.
	w.gates.clear()
	if w.section in ["quay","causeway"]:
		w.objects.assign(w.objects.filter(func(o):return o.kind!="gate"))

static func after_restore(w) -> void:
	# Exact older snapshots replace authored arrays after loading the section.
	# Add only new stable records, retaining visited paths and claimed pickups.
	if w.section=="fork_one":
		w.enemies.assign(w.enemies.filter(func(e):return e.id!="fork_one:enemy:1"))
		install_first_fork(w)
	clear_open_route_locks(w)
	install_shelters(w)

static func is_shelter(section: String,deck: Rect2) -> bool:
	return deck in SHELTERS.get(section,[])

## The rendered roof slab is real ballistic cover too. Sweep every edge so
## a fast shot cannot tunnel through it; openings below it remain unobstructed.
static func cover_contact(w,from: Vector2,to: Vector2) -> Vector2:
	var best:=Vector2.INF
	for roof: Rect2 in SHELTERS.get(w.section,[]):
		if roof not in w.platforms or w.disabled_platforms.has(roof.position.x):continue
		if maxf(from.x,to.x)<roof.position.x or minf(from.x,to.x)>roof.end.x:continue
		if roof.has_point(from):return from
		var previous:=Vector2(roof.position.x,roof.end.y)
		for corner: Vector2 in [roof.position,Vector2(roof.end.x,roof.position.y),roof.end,Vector2(roof.position.x,roof.end.y)]:
			var hit: Variant=Geometry2D.segment_intersects_segment(from,to,previous,corner)
			if hit is Vector2 and from.distance_squared_to(hit)<from.distance_squared_to(best):best=hit
			previous=corner
	return best

static func crow_sheltered(w,contact: Vector2) -> bool:
	for roof: Rect2 in SHELTERS.get(w.section,[]):
		if contact.x>roof.position.x+10. and contact.x<roof.end.x-10. and contact.y-74.>=roof.end.y-1.:
			if not w.disabled_platforms.has(roof.position.x):return true
	return false

static func crow_roof_hit(w,from: Vector2,to: Vector2) -> bool:
	return crow_roof_contact(w,from,to).is_finite()

static func crow_roof_contact(w,from: Vector2,to: Vector2) -> Vector2:
	if to.y<=from.y:return Vector2.INF
	var first := Vector2.INF
	for roof: Rect2 in SHELTERS.get(w.section,[]):
		var top:=roof.position.y-14.
		if from.y>top or to.y<top or roof.position.y>=first.y:continue
		var hit_x:=lerpf(from.x,to.x,inverse_lerp(from.y,to.y,top))
		if hit_x>=roof.position.x and hit_x<=roof.end.x and not w.disabled_platforms.has(roof.position.x) and roof in w.platforms:
			first=Vector2(hit_x,roof.position.y)
	return first

static func stop_crow_dive_at_roof(w,enemy: Dictionary,to: Vector2) -> bool:
	var contact:=crow_roof_contact(w,Vector2(enemy.get("dive_last",enemy.dive_start)),to)
	if not contact.is_finite():return false
	enemy.roof_deflection=contact
	enemy.roof_deflection_age=float(enemy.age)
	return true

static func nearby_open_cage(w) -> Dictionary:
	for o in w.objects:
		if str(o.kind)!="cage" or not bool(o.active):continue
		if absf(float(o.x)-w.player.x)>62. or absf(float(o.y)-w.player.y)>28.:continue
		var id: String=str(o.id)
		if w.activated.has(id+":trap-set") or w.activated.has(id+":trap-spent"):continue
		if w.npcs.any(func(n):return str(n.get("cage",""))==id and not bool(n.freed)):continue
		return o
	return {}

static func context_action(w) -> String:
	if w.state!="playing" or bool(w.mount.ridden) or not w.grounded():return ""
	if w.section=="fork_one" and not pump_open(w) and absf(w.player.x-PUMP_X)<50. and absf(w.player.y-LOWER_FLOOR)<28.:
		return "arc_run_pump" if w.activated.has(PUMP_PART_ID) else "arc_inspect_pump"
	return "arc_arm_cage" if not nearby_open_cage(w).is_empty() else ""

static func notify(w,message: String) -> void:
	w.notice=message
	w.notice_time=NOTICE_SECONDS

static func use_context(w) -> bool:
	match context_action(w):
		"arc_run_pump":
			w.activated[PUMP_ID]=true
			install_dry_alcove(w)
			w.pending_events.append("mechanism")
			notify(w,"arc_route_pump_open")
			return true
		"arc_inspect_pump":
			notify(w,"arc_route_pump_hint")
			return true
		"arc_arm_cage":
			var cage:=nearby_open_cage(w)
			w.activated[str(cage.id)+":trap-set"]=true
			w.pending_events.append("mechanism")
			notify(w,"arc_route_cage_bait" if cage.id==CAUSEWAY_CAGE else "arc_route_cage_armed")
			return true
	return false

static func collect_item(w,item: Dictionary) -> bool:
	if str(item.kind)!="relay_part":return false
	w.activated[PUMP_PART_ID]=true
	w.pending_events.append("mechanism")
	notify(w,"arc_route_part_found")
	return true

static func step_cage(w,o: Dictionary) -> void:
	var id: String=str(o.id)
	if not w.activated.has(id+":trap-set") or w.activated.has(id+":trap-spent"):return
	for e in w.enemies:
		if bool(e.defeated) or bool(e.mini) or bool(e.get("heavy",false)) or CampaignEnemies.hidden(e) or CampaignContent.flying(str(e.kind)):continue
		if id==CAUSEWAY_CAGE and str(e.id)!=CAUSEWAY_BEETLE:continue
		if absf(float(e.x)-float(o.x))>42. or absf(float(e.y)-float(o.y))>39.:continue
		w.activated[id+":trap-spent"]=true
		e.x=o.x
		e.y=o.y
		e.armour=0
		if id==CAUSEWAY_CAGE:
			e.trapped=true
			o.caught=true
		w.damage_enemy(e,int(e.hp),"cage")
		w.pending_events.append("mechanism")
		notify(w,"arc_route_cage_caught")
		return

static func foot(w) -> Vector2:
	var offset:=0.
	if bool(w.mount.ridden):offset=42.-(24. if float(w.mount.get("dive",0.))>0. else 0.)
	return Vector2(w.player)+Vector2(0,offset)

## True while the hero is inside the fork_one crawlway under its real ceiling.
static func low_ceiling(w,at_x: float=INF) -> bool:
	if str(w.section)!="fork_one" or bool(w.mount.ridden):return false
	var contact: Vector2=foot(w)
	if is_finite(at_x):contact.x=at_x
	return contact.y>CRAWL_CEILING and contact.x>=PIER.position.x-BODY_HALF_WIDTH+2. and contact.x<=PIER.end.x+BODY_HALF_WIDTH-2.

static func body_height(w,at_x: float=INF) -> float:
	if bool(w.mount.ridden):return MOUNTED_HEIGHT
	var crouched: bool=w.grounded() and (w.move_axis.y>.55 or low_ceiling(w,at_x))
	return CROUCH_HEIGHT if crouched else STAND_HEIGHT

static func clamp_horizontal(w,from_x: float,to_x: float) -> float:
	if not is_fork(str(w.section)):return to_x
	var contact: Vector2=foot(w)
	# A visible lower ledge is solid from below. Walking back into it cannot use
	# the generic landing snap to teleport onto its upper floor.
	var ledge: float=lower_start(w)
	if (str(w.section)=="fork_one" or hatch_open(w)) and from_x>=ledge and to_x<ledge and contact.y>1.:return ledge
	if str(w.section)=="fork_one":
		if pump_open(w) and from_x>=DRY_START and to_x<DRY_START and contact.y>LOWER_FLOOR+.5:return DRY_START
		# The pier house is a wall for any body taller than the crawl clearance.
		# Posture is judged where the move starts; the new x is not yet reached.
		var top: float=contact.y-body_height(w,from_x)
		if top<CRAWL_CEILING and contact.y>UPPER_FLOOR+.5:
			var left: float=PIER.position.x-BODY_HALF_WIDTH
			var right: float=PIER.end.x+BODY_HALF_WIDTH
			if from_x<=left and to_x>left:return left
			if from_x>=right and to_x<right:return right
	elif not hatch_open(w) and contact.y>UPPER_FLOOR+40. and to_x>YARD_END_X:
		# The closed hatch yard ends at a tall fence below the upper deck.
		return YARD_END_X
	return to_x

static func blocked_entry(w) -> bool:
	# A standing hero pressing into the crawl mouth: show the posture hint once.
	if str(w.section)!="fork_one" or bool(w.mount.ridden) or low_ceiling(w):return false
	var contact: Vector2=foot(w)
	return contact.y>CRAWL_CEILING and absf(contact.x-(PIER.position.x-BODY_HALF_WIDTH))<1. and w.move_axis.x>.3

static func solid_at(w,p: Vector2) -> bool:
	return str(w.section)=="fork_one" and PIER.has_point(p)

static func camera_y(w,default_y: float) -> float:
	if not is_fork(str(w.section)):return default_y
	var contact: Vector2=foot(w)
	# Look up with a climber and follow a true descent. A glimpse of the next
	# landing starts near the lip, in the same coordinate space as the hero.
	if contact.y<-58.:return minf(default_y,contact.y+58.)
	if w.section=="fork_one" and contact.y>=0.:
		if contact.x>=580. and contact.x<DROP_X:
			return maxf(contact.y,28.*smoothstep(580.,DROP_X,contact.x))
		if pump_open(w) and contact.y>=LOWER_FLOOR-.5 and contact.x>=DRY_START-70. and contact.x<DRY_START:
			return maxf(contact.y,LOWER_FLOOR+28.*smoothstep(DRY_START-70.,DRY_START,contact.x))
	if contact.y>0.:return minf(contact.y,DRY_FLOOR if w.section=="fork_one" and pump_open(w) else LOWER_FLOOR)
	return default_y

static func choice_at(w) -> String:
	if not is_fork(str(w.section)) or w.state!="playing" or not w.grounded():return ""
	var contact: Vector2=foot(w)
	if contact.x<EXIT_X:return ""
	if absf(contact.y-UPPER_FLOOR)<1.:return "canopy" if w.section=="fork_one" else "terrace"
	if w.section=="fork_one" and absf(contact.y-MIDDLE_FLOOR)<1.:return "causeway"
	var lower: float=floor_height(w,contact.x)
	if lower>0. and absf(contact.y-lower)<1.:
		if w.section=="fork_two":return "roots"
		if not pump_open(w) or contact.x>=DRY_EXIT_X:return "water"
	return ""

static func step(w) -> void:
	if str(w.section)=="fork_two" and float(w.bridge_timers.get(SERVICE_BRIDGE_X,1.))<=0. and SERVICE_SUPPORT not in w.platforms:
		# The collapsed planks expose the near-side support. Even a regular
		# jump can recover the upper route without a charged hero ability.
		w.platforms.append(SERVICE_SUPPORT)
	if str(w.section)=="fork_two" and w.grounded() and not w.bridge_timers.has(SERVICE_BRIDGE_X):
		var contact: Vector2=foot(w)
		var span: Rect2=SERVICE_WALKWAYS[1]
		if contact.x>=span.position.x and contact.x<=span.end.x and absf(contact.y-span.position.y)<.1:
			w.bridge_timers[SERVICE_BRIDGE_X]=SERVICE_BRIDGE_SECONDS;w.notice="arc_bridge_warning";w.notice_time=2.
	if blocked_entry(w) and not w.notice=="arc_crawl_hint":
		w.notice="arc_crawl_hint";w.notice_time=2.2
	var destination: String=choice_at(w)
	if destination.is_empty():return
	if not w.route.has(destination):w.route.append(destination)
	w.begin_travel(destination)

static func draw_floor(v) -> bool:
	if not is_fork(str(v.world.section)):return false
	var w=v.world
	var second: bool=str(w.section)=="fork_two"
	# The material surface is exactly the collision surface. The lower channel
	# is not a hole painted over flat ground or a hidden portal.
	var start_lower: float=lower_start(w)
	var right: float=maxf(float(w.length()),v.camera_x+v.scene_w)
	var drained: bool=not second and pump_open(w)
	var segments: Array=[Vector3(0.,right,0.)] if second and not hatch_open(w) else [Vector3(0.,start_lower,0.),Vector3(start_lower,DRY_START if drained else right,LOWER_FLOOR)]
	if drained:segments.append(Vector3(DRY_START,right,DRY_FLOOR))
	for segment in segments:
		var start: float=maxf(float(segment.x),v.camera_x)
		var end: float=minf(float(segment.y),v.camera_x+v.scene_w)
		if end<=start:continue
		var y: float=v.ground+segment.z
		var height: float=maxf(0.,minf(192.,v.scene_h-y))
		var kind:=4 if segment.z==0. else (3 if segment.z==DRY_FLOOR else 2)
		var colours: Array[Color]=v.terrain.palette(kind)
		v.draw_rect(Rect2(start-v.camera_x,y,end-start,maxf(0.,v.scene_h-y)),colours[6])
		var x:=start
		while x<end:
			var length: float=minf(minf(128.,end-x),2048.-fposmod(x,2048.))
			var source_x: float=fposmod(x,2048.)*.5
			v.draw_texture_rect_region(v.terrain.tile(kind,0),Rect2(x-v.camera_x,y,length,height),Rect2(source_x,0,length*.5,height*.5))
			x+=length
	if not second or hatch_open(w):
		var edge: Vector2=v.at(Vector2(start_lower,0))
		v.draw_rect(Rect2(edge,Vector2(8,LOWER_FLOOR)),Color("625140"))
		v.draw_rect(Rect2(edge+Vector2(1,0),Vector2(3,LOWER_FLOOR)),Color("b99565"))
	if not second:draw_wet_passage(v,DRY_START if drained else right)
	if drained:draw_dry_passage(v,right)
	if second:draw_hatch(v)
	elif PIER.end.x>=v.camera_x and PIER.position.x<=v.camera_x+v.scene_w:draw_pier(v)
	return true

static func draw_wet_passage(v,right: float) -> void:
	var start: float=maxf(DROP_X,v.camera_x)
	var end: float=minf(right,v.camera_x+v.scene_w)
	if end<=start:return
	var surface: Vector2=v.at(Vector2(start,LOWER_FLOOR-12.))
	v.draw_rect(Rect2(surface,Vector2(end-start,13)),Color("294b5988"))
	var animated: bool=v.host.motion_enabled and not v.host.options.reduced_motion
	var phase:=float(posmod(floori(v.world.time*12.),72)) if animated else 0.
	for i in range(floori((start-DROP_X)/72.)-1,ceili((end-DROP_X)/72.)+1):
		var x:=DROP_X+i*72.+phase
		var span_start:=maxf(start,x)
		var span_end:=minf(end,x+18.+posmod(i,3)*9.)
		if span_end<=span_start:continue
		var p: Vector2=v.at(Vector2(span_start,LOWER_FLOOR-9.+posmod(i,3)*2.))
		v.draw_rect(Rect2(p,Vector2(span_end-span_start,2)),Color("6fafb399"))
		v.draw_rect(Rect2(p+Vector2(0,4),Vector2((span_end-span_start)*.6,1)),Color("84bbad75"))
	if not animated:return
	var flowing_end:=minf(end,QUAY_CURRENT.y)
	var flow:=fposmod(v.world.time*54.,104.)
	for i in range(floori((start-DROP_X)/104.)-1,ceili((flowing_end-DROP_X)/104.)+1):
		var x:=DROP_X+i*104.+flow
		if x<start or x+12.>flowing_end:continue
		var point: Vector2=v.at(Vector2(x,LOWER_FLOOR-6.))
		v.draw_line(point,point+Vector2(12.,0.),Color("a3e2dcaa"),2.)
		v.draw_line(point+Vector2(8.,-3.),point+Vector2(12.,0.),Color("a3e2dcaa"),1.)

static func draw_dry_passage(v,right: float) -> void:
	var ledge: Vector2=v.at(Vector2(DRY_START,LOWER_FLOOR))
	var drop: float=DRY_FLOOR-LOWER_FLOOR
	v.draw_rect(Rect2(ledge-Vector2(7,0),Vector2(10,drop)),Color("322d31"))
	v.draw_rect(Rect2(ledge-Vector2(5,0),Vector2(3,drop)),Color("b47852"))
	for y in range(4,int(drop),12):
		v.draw_rect(Rect2(ledge+Vector2(-6,y),Vector2(6,2)),Color("dcaf72"))
	var start: float=maxf(DRY_START,v.camera_x)
	var end: float=minf(right,v.camera_x+v.scene_w)
	if end<=start:return
	var top: Vector2=v.at(Vector2(start,DRY_FLOOR-88.))
	v.draw_rect(Rect2(top,Vector2(end-start,88.)),Color("251e29a8"))
	for x in range(int(DRY_START)+28,int(end)+110,110):
		if float(x)<start-32.:continue
		var p: Vector2=v.at(Vector2(float(x),DRY_FLOOR))
		v.draw_rect(Rect2(p+Vector2(-14,-88),Vector2(9,84)),Color("343240"))
		v.draw_rect(Rect2(p+Vector2(-12,-86),Vector2(3,83)),Color("74616a"))
		v.draw_rect(Rect2(p+Vector2(-18,-85),Vector2(17,4)),Color("bc9068"))
		v.draw_rect(Rect2(p+Vector2(-14,-58),Vector2(7,10)),Color("e0b780"))
		v.draw_rect(Rect2(p+Vector2(-20,-5),Vector2(22,5)),Color("77655a"))

static func draw_pier(v) -> void:
	# Native timber pixels share the existing bridge/crate material. The entire
	# facade stays within PIER; its roof and underside are the collision edges.
	var origin: Vector2=v.at(PIER.position)
	var size: Vector2=PIER.size
	v.draw_rect(Rect2(origin,size),Color("302d30"))
	# Recessed, staggered siding. Every source pixel remains one world pixel;
	# the final board is cropped, never stretched to fit the building.
	for y in range(24,220,16):
		for x in range(8,392,32):
			var width: int=mini(32,392-x)
			var height: int=mini(13,220-y)
			var variant: int=posmod(x/32+y/16,3)
			CampaignTimberArt.piece(v,Rect2(48+variant*32,6,width,height),origin+Vector2(x,y))
		if y+13<220:v.draw_rect(Rect2(origin+Vector2(8,y+13),Vector2(384,2)),Color("433638"))
	# Mortised vertical beams, iron straps and small directional bolt glints.
	for x in [0,126,262,388]:
		for y in range(12,220,32):
			CampaignTimberArt.piece(v,Rect2(152,0,12,mini(32,220-y)),origin+Vector2(x,y))
		for y in [26,126,200]:
			v.draw_rect(Rect2(origin+Vector2(x+1,y),Vector2(10,8)),Color("343b3f"))
			v.draw_rect(Rect2(origin+Vector2(x+2,y),Vector2(7,1)),Color("74807c"))
			v.draw_rect(Rect2(origin+Vector2(x+3,y+3),Vector2(2,2)),Color("b4b69a"))
	# Two deep workshop windows, with stepped metal frames and six warm panes.
	# They are facade details inside the solid house, never extra entry points.
	for x in [29.,292.]:
		var p: Vector2=origin+Vector2(x,47.)
		v.draw_rect(Rect2(p+Vector2(2,5),Vector2(80,70)),Color("30282a"))
		var edge:=PackedVector2Array([Vector2(0,7),Vector2(7,0),Vector2(69,0),Vector2(76,7),Vector2(76,57),Vector2(69,64),Vector2(7,64),Vector2(0,57)])
		for i in edge.size():edge[i]+=p
		v.draw_polygon(edge,PackedColorArray([Color("4b5353")]))
		v.draw_line(p+Vector2(8,1),p+Vector2(68,1),Color("9ca38c"),1.)
		v.draw_line(p+Vector2(1,8),p+Vector2(1,55),Color("79847d"),1.)
		for row in 3:
			var pane: Color=[Color("e5b975"),Color("bd884f"),Color("8d5c3b")][row]
			v.draw_rect(Rect2(p+Vector2(8,8+row*16),Vector2(60,14)),pane)
			v.draw_rect(Rect2(p+Vector2(10,9+row*16),Vector2(20,1)),pane.lightened(.16))
		v.draw_rect(Rect2(p+Vector2(36,7),Vector2(4,50)),Color("49463f"))
		v.draw_rect(Rect2(p+Vector2(36,8),Vector2(1,48)),Color("b1a17e"))
		for dx in [8,62]:
			CampaignTimberArt.piece(v,Rect2(48,0,16,7),p+Vector2(dx,64))
	# A closed ventilation/pump bay breaks the siding rhythm without inventing
	# a door, pickup, ladder, or another traversable surface.
	var vent: Vector2=origin+Vector2(158,43)
	v.draw_rect(Rect2(vent,Vector2(84,58)),Color("32373b"))
	v.draw_rect(Rect2(vent+Vector2(2,2),Vector2(80,54)),Color("6a7370"))
	v.draw_rect(Rect2(vent+Vector2(6,6),Vector2(72,46)),Color("29343a"))
	for y in range(8,49,7):
		v.draw_rect(Rect2(vent+Vector2(8,y),Vector2(68,3)),Color("545f60"))
		v.draw_rect(Rect2(vent+Vector2(8,y),Vector2(68,1)),Color("858d7e"))
	for dx in [3,78]:
		for dy in [3,51]:v.draw_rect(Rect2(vent+Vector2(dx,dy),Vector2(2,2)),Color("b6b59c"))
	# Short braces and a weathered service conduit remain entirely in the wall.
	for x in [14.,274.]:
		CampaignTimberArt.piece(v,CampaignTimberArt.BRACE,origin+Vector2(x,155))
		CampaignTimberArt.piece(v,CampaignTimberArt.BRACE_RIGHT,origin+Vector2(x+64,155))
	var pipe: Vector2=origin+Vector2(200,116)
	v.draw_rect(Rect2(pipe+Vector2(-4,0),Vector2(8,88)),Color("373c3d"))
	v.draw_rect(Rect2(pipe+Vector2(-2,0),Vector2(4,88)),Color("8c7660"))
	v.draw_rect(Rect2(pipe+Vector2(-2,1),Vector2(1,86)),Color("b2a080"))
	for y in [8,70]:
		v.draw_rect(Rect2(pipe+Vector2(-6,y),Vector2(12,4)),Color("5a6260"))
		v.draw_rect(Rect2(pipe+Vector2(-5,y),Vector2(9,1)),Color("9c9d86"))
	# A flat, continuous roof cap is the actual -195 walk surface. No raised
	# roof ornaments imply a platform that collision does not provide.
	for x in range(0,400,32):
		CampaignTimberArt.piece(v,Rect2(48+posmod(x/32,3)*32,0,mini(32,400-x),12),origin+Vector2(x,0))
		CampaignTimberArt.piece(v,Rect2(48+posmod(x/32+1,3)*32,6,mini(32,400-x),10),origin+Vector2(x,220))
	v.draw_rect(Rect2(origin+Vector2(0,229),Vector2(400,1)),Color("242e31"))
	# The entire 55px crawl opening stays visibly empty. Existing bridge posts
	# are background supports; this layer adds no posts or hanging obstacles.
	var passage: Vector2=v.at(Vector2(PIER.position.x,CRAWL_CEILING))
	v.draw_rect(Rect2(passage,Vector2(size.x,LOWER_FLOOR-CRAWL_CEILING)),Color("101d23",.65))
	# Small wall-mounted bulkhead lights end above the exact underside edge.
	for x in [20.,364.]:
		var lamp: Vector2=origin+Vector2(x,199)
		v.draw_rect(Rect2(lamp,Vector2(16,21)),Color("343a3b"))
		v.draw_rect(Rect2(lamp+Vector2(2,2),Vector2(12,17)),Color("94704a"))
		v.draw_rect(Rect2(lamp+Vector2(4,4),Vector2(8,12)),Color("f3c778"))
		v.draw_rect(Rect2(lamp+Vector2(5,4),Vector2(3,10)),Color("ffe7a8"))
		v.draw_rect(Rect2(lamp+Vector2(2,9),Vector2(12,2)),Color("635343"))
	# Reflected light and water sit on the route floor, with no flat glow panel.
	var mouth: Vector2=v.at(Vector2(PIER.position.x-60.,LOWER_FLOOR-8.))
	for i in 3:v.draw_rect(Rect2(mouth+Vector2(i*22.,-i*3.),Vector2(16,2)),Color("8fd3e8",.75))
	var glow: Vector2=v.at(Vector2(PIER.end.x-54.,LOWER_FLOOR-4.))
	for i in 3:v.draw_rect(Rect2(glow+Vector2(i*14.,-i*3.),Vector2(22-i*3,2)),Color("d8b46c",.48-i*.08))

static func draw_hatch(v) -> void:
	var w=v.world
	CampaignLockArt.root_hatch(v,v.at(Vector2(HATCH_X,0.)),YARD_END_X-HATCH_X,-UPPER_FLOOR-40.,hatch_open(w))

static func lantern_positions(w) -> Array[Vector2]:
	var positions: Array[Vector2]=[Vector2(1060.,UPPER_FLOOR),Vector2(1530.,UPPER_FLOOR)]
	var x: float=SERVICE_SUPPORT.get_center().x if w.section=="fork_two" else 550.
	# The same approach lantern sits on the service span and its exposed
	# replacement. A disabled span cannot support scenery.
	for deck in w.platforms:
		if deck.position.x<=x and x<=deck.end.x and not w.disabled_platforms.has(deck.position.x):
			positions.push_front(Vector2(x,deck.position.y))
			break
	var lower_y:=floor_height(w,1530.)
	if lower_y>0.:positions.append(Vector2(1530.,lower_y))
	if w.section=="fork_one":positions.append(Vector2(1568.,MIDDLE_FLOOR))
	return positions

static func exit_flag_positions(w) -> Array[Vector2]:
	var positions: Array[Vector2]=[Vector2(EXIT_X,UPPER_FLOOR)]
	var lower_x:=DRY_EXIT_X if w.section=="fork_one" and pump_open(w) else EXIT_X
	var lower_y:=floor_height(w,lower_x)
	if lower_y>0.:positions.append(Vector2(lower_x,lower_y))
	if w.section=="fork_one":positions.append(Vector2(EXIT_X,MIDDLE_FLOOR))
	return positions

static func draw_platform(v,deck: Rect2) -> bool:
	if v.world.section=="fork_one" and deck==LIFT_CANOPY:return true # The lift rig draws its shared roof.
	if v.world.section=="fork_one" and is_lift(deck):
		draw_lift(v,deck)
		return true
	var first_fork: bool=v.world.section=="fork_one"
	if is_shelter(str(v.world.section),deck):
		# The upper shelter stands on the pier roof instead of the canal underneath.
		MissionJunctionArt.draw_steel_deck(v,deck,UPPER_FLOOR if first_fork else INF)
		return true
	if not first_fork or (deck not in MIDDLE_WALKWAYS and deck!=DRY_CACHE_DECK and deck!=DRY_RETURN_STEP):return false
	MissionJunctionArt.draw_steel_deck(v,deck)
	return true

static func draw_lift(v,deck: Rect2) -> void:
	var at_stop := is_equal_approx(deck.position.y,LIFT_DOCK.position.y) or is_equal_approx(deck.position.y,LIFT_TOP)
	MissionJunctionArt.draw_lift(v,deck,LIFT_CANOPY,at_stop)

static func draw_part(v,p: Vector2) -> void:
	var at: Vector2=v.at(p).round()
	var edge:=PackedVector2Array([at+Vector2(-11,-7),at+Vector2(7,-7),at+Vector2(12,-1),at+Vector2(12,6),at+Vector2(8,9),at+Vector2(-10,9),at+Vector2(-13,5),at+Vector2(-13,-4)])
	v.draw_colored_polygon(edge,Color("372833"))
	v.draw_rect(Rect2(at+Vector2(-10,-5),Vector2(18,11)),Color("bc7c4f"))
	v.draw_rect(Rect2(at+Vector2(-8,-3),Vector2(13,9)),Color("4f4e5c"))
	v.draw_rect(Rect2(at+Vector2(-6,-1),Vector2(10,5)),Color("aad4bb"))
	v.draw_rect(Rect2(at+Vector2(-5,0),Vector2(3,2)),Color("f0f0b9"))
	v.draw_rect(Rect2(at+Vector2(8,-2),Vector2(3,6)),Color("e6bc7b"))
	for x in [-7,-3,1,5]:v.draw_rect(Rect2(at+Vector2(x,6),Vector2(2,3)),Color("e6b779"))

static func draw_pump(v) -> void:
	if PUMP_X+48.<v.camera_x or PUMP_X-48.>v.camera_x+v.scene_w:return
	var w=v.world
	var animated: bool=v.host.motion_enabled and not v.host.options.reduced_motion
	CampaignForgePropArt.draw(v,"water_pump",v.at(Vector2(PUMP_X,LOWER_FLOOR)),pump_frame(w,animated))
	if animated and w.notice=="arc_route_pump_open" and w.notice_time>NOTICE_SECONDS-.8:
		var progress:=clampf((NOTICE_SECONDS-float(w.notice_time))/.8,0.,1.)
		var edge: Vector2=v.at(Vector2(DRY_START+2.,LOWER_FLOOR))
		for i in 4:
			var drop:=Vector2(4.+i*6.,-7.+float(i%2)*4.+progress*60.)
			v.draw_rect(Rect2((edge+drop).round(),Vector2(3.,9.+i*2.)),Color("a4e0d3",1.-progress))

static func pump_frame(w,animated: bool) -> int:
	if pump_open(w):return 2+posmod(floori(w.time*5.),2) if animated else 2
	return int(w.activated.has(PUMP_PART_ID))

static func draw_crow_deflections(v) -> void:
	var animated: bool=v.host.motion_enabled and not v.host.options.reduced_motion
	for crow: Dictionary in v.world.enemies:
		if crow.kind!="crow" or bool(crow.defeated) or not crow.has("roof_deflection"):continue
		var age:=float(crow.age)-float(crow.roof_deflection_age)
		if age>=ROOF_DEFLECTION_SECONDS:continue
		var point: Vector2=v.at(crow.roof_deflection)
		if point.x< -28. or point.x>v.scene_w+28.:continue
		var progression:=age/ROOF_DEFLECTION_SECONDS if animated else .35
		var offset:=Vector2(4.+progression*18.,7.+progression*17.)
		for side in [-1.,1.]:
			var spark: Vector2=(point+Vector2(side*offset.x,-offset.y)).round()
			v.draw_rect(Rect2(spark-Vector2(3.,2.),Vector2(8.,4.)),Color("6c4637",1.-progression))
			v.draw_rect(Rect2(spark-Vector2(1.,1.),Vector2(4.,2.)),Color("ffe2a1",1.-progression))
		v.draw_rect(Rect2(point-Vector2(7.,3.),Vector2(14.,3.)),Color("f5c486",1.-progression))

static func draw_route_sign(v,position: Vector2,vertical: float) -> void:
	if position.x+16.<v.camera_x or position.x-16.>v.camera_x+v.scene_w:return
	var p: Vector2=v.at(position).round()
	var wood:=Color("70523f")
	var ink:=Color("f3d590") if vertical==0. else Color("a2d3cc")
	v.draw_rect(Rect2(p+Vector2(-3,-41),Vector2(6,41)),Color("433945"))
	v.draw_rect(Rect2(p+Vector2(-1,-38),Vector2(2,37)),wood)
	v.draw_rect(Rect2(p+Vector2(-16,-49),Vector2(32,18)),Color("322c36"))
	v.draw_rect(Rect2(p+Vector2(-14,-47),Vector2(28,14)),wood)
	v.draw_rect(Rect2(p+Vector2(-13,-46),Vector2(26,1)),Color("b18c61"))
	var end: Vector2=p+Vector2(8,-40+vertical*4.)
	v.draw_line(p+Vector2(-8,-40-vertical*4.),end,ink,2.)
	v.draw_line(end-Vector2(5,1.+vertical*5.),end,ink,2.)
	v.draw_line(end-Vector2(5,-4.+vertical*5.),end,ink,2.)

static func draw_junction_board(v) -> void:
	const LEFT := 233.
	const WIDTH := 400.
	const ROW_HEIGHT := 33.
	const TOP_ABOVE_DECK := 222.
	if v.world.player.x>540. or v.world.player.y<LIFT_DOCK.position.y-44.:return
	if LEFT+WIDTH<v.camera_x or LEFT>v.camera_x+v.scene_w:return
	var p: Vector2=v.at(Vector2(LEFT,WALKWAYS[0].position.y-TOP_ABOVE_DECK)).round()
	var post_top:=ROW_HEIGHT*3.-3.
	var post_height:=TOP_ABOVE_DECK-post_top
	for x in [64.,264.]:
		v.draw_rect(Rect2(p+Vector2(x,post_top),Vector2(9.,post_height)),Color("494044"))
		v.draw_rect(Rect2(p+Vector2(x+2.,post_top+1.),Vector2(2.,post_height-2.)),Color("a68160"))
	var labels := ["fork_reward_upper","fork_reward_middle","fork_reward_lower"]
	var arrows := [Vector2.UP,Vector2.RIGHT,Vector2.DOWN]
	var colors := [Color("f2cf86"),Color("e5a777"),Color("a5dfd3")]
	v.draw_rect(Rect2(p-Vector2(2,2),Vector2(WIDTH+4.,ROW_HEIGHT*3.+4.)),Color("342c35"))
	for i in labels.size():
		var row: Vector2=p+Vector2(0.,i*ROW_HEIGHT)
		v.draw_rect(Rect2(row,Vector2(WIDTH,ROW_HEIGHT-1.)),Color("765844"))
		v.draw_rect(Rect2(row+Vector2(2,2),Vector2(WIDTH-4.,ROW_HEIGHT-5.)),Color("352f39"))
		var direction: Vector2=arrows[i]
		var tip: Vector2=row+Vector2(18,16)+direction*7.
		var corner: Vector2=direction.orthogonal()*5.
		v.draw_line(tip-direction*14.,tip,colors[i],2.)
		v.draw_line(tip-direction*5.+corner,tip,colors[i],2.)
		v.draw_line(tip-direction*5.-corner,tip,colors[i],2.)
		v.caption(CampaignFieldUI.text(v.host,labels[i]),row+Vector2(39,23),23)

static func draw_approach_board(v) -> void:
	const WIDTH := 288.
	const TOP := -219.
	var board: Variant=APPROACH_BOARDS.get(v.world.section)
	if board==null:return
	var x: float=board[0]
	if absf(v.world.player.x-x)>440. or x+WIDTH<v.camera_x or x>v.camera_x+v.scene_w:return
	var p: Vector2=v.at(Vector2(x,v.world.floor_at(x))).round()
	for post in [18.,WIDTH-27.]:
		var height: float=v.world.floor_at(x+post)-v.world.floor_at(x)-(TOP+55.)
		v.draw_rect(Rect2(p+Vector2(post,TOP+55.),Vector2(9.,height)),Color("383036"))
		v.draw_rect(Rect2(p+Vector2(post+2.,TOP+56.),Vector2(2.,height-2.)),Color("997452"))
	for row in 2:
		var top: Vector2=p+Vector2(0,TOP+row*33.)
		var ink := Color("ffdb8d") if row==0 else Color("a1d8d3")
		var dy := -1. if row==0 else 1.
		v.draw_rect(Rect2(top,Vector2(WIDTH,34.)),Color("271f2a"))
		v.draw_rect(Rect2(top+Vector2(2,2),Vector2(WIDTH-4.,30.)),Color("755645"))
		v.draw_rect(Rect2(top+Vector2(4,4),Vector2(WIDTH-8.,26.)),Color("382f37"))
		var tip := top+Vector2(19,16+dy*5.)
		v.draw_line(tip,tip+Vector2(0,-dy*10.),ink,2.)
		v.draw_line(tip+Vector2(-5,-dy*5.),tip,ink,2.)
		v.draw_line(tip+Vector2(5,-dy*5.),tip,ink,2.)
		v.caption(CampaignFieldUI.text(v.host,board[row+1]),top+Vector2(35,24),22)

static func draw_cage_latches(v) -> void:
	var w=v.world
	for o in w.objects:
		if str(o.kind)!="cage" or not bool(o.active) or float(o.x)<v.camera_x-70. or float(o.x)>v.camera_x+v.scene_w+70.:continue
		var id: String=str(o.id)
		var armed: bool=w.activated.has(id+":trap-set")
		if not armed and (absf(float(o.x)-w.player.x)>62. or nearby_open_cage(w)!=o):continue
		var p: Vector2=v.at(Vector2(float(o.x),float(o.y)))
		var spent: bool=w.activated.has(id+":trap-spent")
		if spent:
			if bool(o.get("caught",false)):
				var frame:=posmod(floori(w.time*4.),6) if v.host.motion_enabled and not v.host.options.reduced_motion else 0
				v.existing("creatures",2,frame,Vector2(float(o.x),float(o.y)),-1,.62)
			for x in range(-25,27,8):v.draw_rect(Rect2(p+Vector2(x,-62),Vector2(2,58)),Color("806440"))
			v.draw_rect(Rect2(p+Vector2(-29,-40),Vector2(58,3)),Color("c49962"))
		var lamp:=Color("8f736c") if spent else (Color("b8e1ac") if armed else Color("f0c478"))
		v.draw_rect(Rect2(p+Vector2(19,-46),Vector2(12,12)),Color("3c3038"))
		v.draw_rect(Rect2(p+Vector2(21,-44),Vector2(8,8)),Color("b59061"))
		v.draw_rect(Rect2(p+Vector2(23,-42),Vector2(4,5)),lamp)

static func draw_cage_front(v) -> void:
	if v.world.section!="fork_one":return
	for cage in v.world.objects:
		if cage.id!=TECHNICIAN_CAGE_ID or bool(cage.active):continue
		if float(cage.x)+70.<v.camera_x or float(cage.x)-70.>v.camera_x+v.scene_w:return
		var p: Vector2=v.at(Vector2(float(cage.x),float(cage.y)))
		# Foreground ribs leave enough open space to read her face and rope.
		var roof:=PackedVector2Array([Vector2(-62,-88),Vector2(-62,-101),Vector2(-49,-112),Vector2(-26,-122),Vector2(25,-122),Vector2(49,-112),Vector2(62,-101),Vector2(62,-88)])
		for i in roof.size():roof[i]+=p
		v.draw_polyline(roof,Color("3f2e29"),6.)
		for i in roof.size():roof[i].y-=1.
		v.draw_polyline(roof,Color("b88c56"),2.)
		for x in [-62.,-42.,-20.,4.,26.,46.,59.]:
			var top: float=-119.+floorf(absf(x)*.005*absf(x))
			v.draw_rect(Rect2(p+Vector2(x,top),Vector2(4,-top-5.)),Color("634930"))
			v.draw_rect(Rect2(p+Vector2(x+1.,top),Vector2(1,-top-6.)),Color("c2935b"))
		v.draw_rect(Rect2(p+Vector2(-66,-10),Vector2(132,10)),Color("473c36"))
		v.draw_rect(Rect2(p+Vector2(-65,-11),Vector2(130,4)),Color("b09363"))
		v.draw_rect(Rect2(p+Vector2(-61,-38),Vector2(122,3)),Color("85613d"))
		v.draw_rect(Rect2(p+Vector2(44,-49),Vector2(20,15)),Color("4d392d"))
		v.draw_rect(Rect2(p+Vector2(47,-47),Vector2(14,11)),Color("a47a45"))
		v.draw_rect(Rect2(p+Vector2(52,-45),Vector2(4,6)),Color("f8cb7c"))
		return

static func draw_landmarks(v) -> void:
	draw_cage_latches(v)
	if SHELTERS.has(v.world.section):draw_crow_deflections(v)
	if not is_fork(str(v.world.section)):return
	for p in lantern_positions(v.world):
		v.draw_pose(v.catalogue.pose("environment",2,3),p)
	for p in exit_flag_positions(v.world):
		v.draw_flag(p,.84)
	if v.world.section=="fork_one":
		draw_junction_board(v)
		draw_route_sign(v,Vector2(532.,0.),-1.)
		draw_route_sign(v,Vector2(619.,0.),1.)
		draw_route_sign(v,Vector2(1286.,MIDDLE_WALKWAYS[0].position.y),-1.)
		draw_route_sign(v,Vector2(1440.,MIDDLE_FLOOR),0.)
		draw_pump(v)
