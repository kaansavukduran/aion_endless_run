class_name CampaignGround
extends RefCounted

const VOID_HEIGHT := 1000.
const REVISION := 4
const ARENA_WALKWAYS := [Rect2(1840.,-55.,130.,20.),Rect2(2020.,-125.,160.,20.)]
const RELAY_WALKWAYS := [Rect2(4214.,-102.,145.,18.),Rect2(4385.,-132.,120.,18.),
	Rect2(4530.,-145.,175.,18.),Rect2(4745.,-88.,185.,18.)]
const RELAY_AMMO := "relay:roof:ammo"
const GARDEN_DRAFT_PERIOD := 2.6
const GARDEN_DRAFT_WARNING := .65
const GARDEN_DRAFT_END := 2.05
const RELAY_FRUIT := {"relay:arc-fruit:1:0":Vector2(4430.,-170.),
	"relay:arc-fruit:1:1":Vector2(4666.,-183.),"relay:arc-fruit:1:2":Vector2(4540.,58.)}
const BRANCH_WALKWAYS := {
	"water":[Rect2(5350.,38.,190.,18.),Rect2(5590.,12.,220.,18.),Rect2(5860.,32.,220.,18.),
		Rect2(6130.,62.,180.,18.),Rect2(6360.,20.,150.,18.)],
	"terrace":[Rect2(7490.,-117.,190.,18.),Rect2(7730.,-175.,200.,18.),
		Rect2(7980.,-199.,210.,18.),Rect2(8240.,-165.,180.,18.)],
	"roots":[Rect2(7460.,-54.,190.,18.),Rect2(7700.,-96.,195.,18.),
		Rect2(7940.,-125.,190.,18.),Rect2(8170.,-82.,155.,18.)],
}
const BRANCH_ZONES := {
	"terrace":{"id":"terrace:garden-draft","kind":"updraft","x":7490.,"width":430.,"ceiling":-326.},
	"roots":{"id":"roots:hollow-shade","kind":"dark","x":7740.,"width":410.,"ground_only":true},
}
const BASIN_CURRENT := {"id":"water:basin-flow","kind":"current","x":5520.,"width":830.,"speed":118.}
const BASIN_SLUICE := {"id":"water:basin:sluice","kind":"sluice","x":6054.,"clock":0.,"phase":0.,"warn":false}
const GARDEN_LIFT_DECK := Rect2(7825.,-279.,165.,18.)
const GARDEN_LIFT_SUPPLY := {"id":"terrace:lift:beam","x":7970.,"y":-311.,"kind":"beam"}
const BASIN_UPPER_AMMO := {"id":"water:basin:upper-ammo","x":6045.,"y":15.,"kind":"pistol_ammo"}
const BRANCH_SUPPLIES := {
	"water":{"id":"water:basin:points","x":6005.,"y":176.,"kind":"points"},
	"terrace":{"id":"terrace:roof:grenade","x":8070.,"y":-231.,"kind":"grenade"},
	"roots":{"id":"roots:hollow:ammo","x":7830.,"y":44.,"kind":"pistol_ammo"},
}
const OLD_RELAY := [Vector2(3780.,0.),Vector2(4050.,-48.),Vector2(4230.,-48.),
	Vector2(4480.,22.),Vector2(4660.,22.),Vector2(4860.,-42.),Vector2(5120.,0.)]
# Heights are foot coordinates in the existing Godot world, increasing down.
# This section lowers the approach under the lantern bridge, then rises to
# an exposed firing shelf. The original one-way decks remain higher routes.
const LEGACY_V3_PROFILES := {
	"shore":[Vector2(2780.,0.),Vector2(3040.,56.),Vector2(3230.,56.),
		Vector2(3500.,-58.),Vector2(3670.,-58.),Vector2(3920.,24.),
		Vector2(4010.,24.),Vector2(4180.,0.)],
	"quay":[Vector2(3720.,0.),Vector2(4010.,-62.),Vector2(4260.,-62.),
		Vector2(4560.,38.),Vector2(4790.,38.),Vector2(5110.,0.)],
	"canopy":[Vector2(1840.,0.),Vector2(2080.,-56.),Vector2(2280.,-56.),
		Vector2(2460.,-96.),Vector2(2660.,-96.),Vector2(2970.,0.)],
	"causeway":[Vector2(625.,0.),Vector2(800.,70.),Vector2(1000.,70.),
		Vector2(1260.,-20.),Vector2(1410.,-20.),Vector2(1610.,0.),
		Vector2(2100.,0.),Vector2(2250.,-54.),Vector2(2480.,-54.),
		Vector2(2600.,-16.),Vector2(2840.,50.),Vector2(3000.,50.),Vector2(3250.,0.)],
	"water":[Vector2(5020.,0.),Vector2(5520.,88.),Vector2(5840.,208.),
		Vector2(6100.,208.),Vector2(6350.,132.),Vector2(6600.,0.)],
	"terrace":[Vector2(7250.,0.),Vector2(7530.,-58.),Vector2(7810.,-58.),
		Vector2(8100.,-114.),Vector2(8340.,-114.),Vector2(8680.,0.)],
	"roots":[Vector2(7480.,0.),Vector2(7740.,76.),Vector2(7920.,76.),
		Vector2(8180.,-36.),Vector2(8400.,-36.),Vector2(8780.,0.)],
	"relay":[Vector2(3780.,0.),Vector2(4050.,-48.),Vector2(4230.,-48.),
		Vector2(4480.,96.),Vector2(4660.,96.),Vector2(4860.,-42.),Vector2(5120.,0.)],
	"arena":[Vector2(1520.,0.),Vector2(1700.,26.),Vector2(1850.,26.),
		Vector2(2040.,-40.),Vector2(2200.,-40.),Vector2(2370.,0.),
		Vector2(2580.,0.),Vector2(2710.,-26.),Vector2(2850.,-26.),Vector2(2980.,0.)]
}

# Each grade is shared by collision, scenery placement and the material view.
# Flat shelves interrupt descents before the next hazard; upper decks are an
# optional route, never a required character-specific ability check.
const PROFILES := {
	"shore":[Vector2(2780.,0.),Vector2(3040.,56.),Vector2(3230.,56.),
		Vector2(3500.,-58.),Vector2(3670.,-58.),Vector2(3920.,24.),
		Vector2(4010.,24.),Vector2(4180.,0.),Vector2(5150.,0.),
		Vector2(5320.,36.),Vector2(5460.,36.),Vector2(5630.,0.),Vector2(5750.,0.),
		Vector2(5800.,-40.),Vector2(6470.,-40.),Vector2(6690.,0.)],
	"quay":[Vector2(2700.,0.),Vector2(2900.,36.),Vector2(3070.,36.),
		Vector2(3280.,0.),Vector2(3720.,0.),Vector2(4010.,-62.),Vector2(4260.,-62.),
		Vector2(4560.,38.),Vector2(4790.,38.),Vector2(5110.,0.),Vector2(5500.,0.),
		Vector2(5740.,-40.),Vector2(5970.,-40.),Vector2(6210.,0.)],
	"canopy":[Vector2(780.,0.),Vector2(980.,38.),Vector2(1140.,38.),
		Vector2(1380.,-26.),Vector2(1530.,-26.),Vector2(1710.,0.),Vector2(1840.,0.),
		Vector2(2080.,-56.),Vector2(2280.,-56.),Vector2(2460.,-96.),Vector2(2660.,-96.),
		Vector2(2970.,0.),Vector2(3160.,0.),Vector2(3300.,32.),Vector2(3380.,32.),Vector2(3440.,0.)],
	"causeway":[Vector2(625.,0.),Vector2(800.,70.),Vector2(1000.,70.),
		Vector2(1260.,-20.),Vector2(1410.,-20.),Vector2(1610.,0.),
		Vector2(2100.,0.),Vector2(2250.,-54.),Vector2(2480.,-54.),
		Vector2(2600.,-16.),Vector2(2840.,50.),Vector2(3000.,50.),Vector2(3250.,0.)],
	"water":[Vector2(3300.,0.),Vector2(3500.,42.),Vector2(3680.,42.),
		Vector2(3890.,-24.),Vector2(4050.,-24.),Vector2(4270.,0.),Vector2(5020.,0.),
		Vector2(5520.,88.),Vector2(5600.,88.),Vector2(5840.,208.),
		Vector2(6100.,208.),Vector2(6350.,132.),Vector2(6600.,0.)],
	"terrace":[Vector2(4900.,0.),Vector2(5070.,32.),Vector2(5240.,32.),
		Vector2(5480.,-32.),Vector2(5660.,-32.),Vector2(5880.,0.),Vector2(7250.,0.),
		Vector2(7530.,-58.),Vector2(7810.,-58.),Vector2(8100.,-114.),Vector2(8340.,-114.),Vector2(8680.,0.)],
	"roots":[Vector2(5100.,0.),Vector2(5320.,42.),Vector2(5490.,42.),
		Vector2(5720.,-28.),Vector2(5900.,-28.),Vector2(6120.,0.),Vector2(7480.,0.),
		Vector2(7740.,76.),Vector2(7920.,76.),Vector2(8180.,-36.),Vector2(8400.,-36.),Vector2(8780.,0.)],
	"relay":[Vector2(2700.,0.),Vector2(2920.,42.),Vector2(3070.,42.),
		Vector2(3300.,-26.),Vector2(3480.,-26.),Vector2(3640.,0.),Vector2(3780.,0.),
		Vector2(4050.,-48.),Vector2(4230.,-48.),Vector2(4480.,96.),
		Vector2(4660.,96.),Vector2(4860.,-42.),Vector2(5120.,0.)],
	"arena":LEGACY_V3_PROFILES.arena,
}
# These short approach decks join the existing authored upper routes. Their
# low lane remains continuous below them. Roof records equal SHELTERS so the
# same rectangle draws, catches feet and intercepts attacks.
const ROUTE_WALKWAYS := {
	"shore":[Rect2(5100.,-60.,100.,18.),Rect2(5220.,-116.,260.,18.),Rect2(5520.,-60.,180.,18.)],
	"quay":[Rect2(2750.,-60.,100.,18.),Rect2(2890.,-134.,260.,18.),Rect2(3230.,-62.,145.,18.)],
	"canopy":[Rect2(850.,-43.,150.,18.),Rect2(1030.,-99.,180.,18.),Rect2(1320.,-74.,165.,18.),
		Rect2(1515.,-136.,165.,18.),Rect2(1720.,-80.,170.,18.)],
	"causeway":[Rect2(1290.,-148.,185.,18.),Rect2(1515.,-204.,190.,18.)],
	"terrace":[Rect2(6600.,-48.,180.,18.),Rect2(6820.,-104.,200.,18.),Rect2(7060.,-160.,190.,18.),Rect2(7290.,-104.,160.,18.)],
	"roots":[Rect2(7040.,-52.,160.,18.),Rect2(7240.,-108.,180.,18.)],
	"relay":[Rect2(3500.,-52.,160.,18.),Rect2(3700.,-106.,190.,18.),Rect2(3930.,-160.,200.,18.)],
}

static func height(section: String,x: float) -> float:
	return profile_height(PROFILES.get(section,[]),x)

static func garden_draft_active(time: float) -> bool:
	var cycle:=fposmod(time,GARDEN_DRAFT_PERIOD)
	return cycle>=GARDEN_DRAFT_WARNING and cycle<GARDEN_DRAFT_END

static func profile_height(points: Array,x: float) -> float:
	if points.is_empty() or x<points.front().x or x>points.back().x:return 0.
	for i in range(1,points.size()):
		var a: Vector2=points[i-1]
		var b: Vector2=points[i]
		if x<=b.x:return lerpf(a.y,b.y,inverse_lerp(a.x,b.x,x))
	return 0.

static func has_floor(value: float) -> bool:
	return value<VOID_HEIGHT

static func fell_into_pit(w,point: Vector2) -> bool:
	if has_floor(w.floor_at(point.x,point.y)):return false
	var lip:=0.
	for pit in w.pits:
		if point.x>pit.x and point.x<pit.y:
			lip=maxf(w.floor_at(pit.x),w.floor_at(pit.y))
			break
	return point.y>lip+180.

static func return_to_lip(w) -> void:
	for pit in w.pits:
		if w.player.x>pit.x and w.player.x<pit.y:
			var left: bool=w.player.x-pit.x<=pit.y-w.player.x
			var x: float=pit.x-14. if left else pit.y+14.
			if not has_floor(w.floor_at(x)):x=pit.y+14. if left else pit.x-14.
			w.player.x=x
			w.player.y=w.floor_at(x)-(42. if bool(w.mount.ridden) else 0.)
			w.velocity=Vector2.ZERO
			return

static func normal(w,x: float) -> Vector2:
	var left: float=w.floor_at(x-3.)
	var right: float=w.floor_at(x+3.)
	if not has_floor(left) or not has_floor(right):return Vector2.UP
	return Vector2(right-left,-6.).normalized()

static func touches_ground(w,from: Vector2,to: Vector2) -> bool:
	# Keep the established flat-lane shot behavior outside authored profiles.
	# Within a profile, sample the full swept segment so a fast beam or pellet
	# cannot pass through the intervening raised shelf.
	var points: Array=PROFILES.get(w.section,[])
	if points.is_empty() or maxf(from.x,to.x)<points.front().x or minf(from.x,to.x)>points.back().x:return false
	var steps:=maxi(1,ceili(from.distance_to(to)/8.))
	for i in range(1,steps+1):
		var point:=from.lerp(to,float(i)/steps)
		var floor: float=w.floor_at(point.x,point.y)
		if has_floor(floor) and point.y>floor+.5:return true
	return false

static func guarded(w,deck: Rect2) -> bool:
	for enemy in w.enemies:
		if absf(float(enemy.y)-deck.position.y)<2. and float(enemy.x)>=deck.position.x and float(enemy.x)<=deck.end.x:return true
	return false

static func align_world(w) -> void:
	if not PROFILES.has(w.section):return
	for enemy in w.enemies:
		var floor: float=w.floor_at(float(enemy.x))
		if not has_floor(floor):continue
		if CampaignContent.flying(str(enemy.kind)):
			enemy.y=float(enemy.y)+floor
			var home: Vector2=enemy.home
			enemy.home=Vector2(home.x,home.y+floor)
		elif absf(float(enemy.y))<.01:
			enemy.y=floor;enemy.home=Vector2(float(enemy.x),floor)
	# Lower existing walkways and their higher loot toward a deep basin.
	# Secret rooms and the shore's original failing bridge are outside it.
	for i in w.platforms.size():
		var deck: Rect2=w.platforms[i]
		if deck.position.y> -8. or CampaignRoutes.is_shelter(w.section,deck):continue
		var floor: float=w.floor_at(deck.get_center().x)
		if has_floor(floor) and floor<0. and deck.position.y>floor-6. and not guarded(w,deck):
			# An empty deck authored for flat ground keeps its height above a
			# hill instead of being drawn inside it. A guarded deck stays put:
			# moving its guard would change who can shoot it.
			deck.position.y+=floor
			w.platforms[i]=deck
		elif has_floor(floor) and floor>45.:
			deck.position.y+=floor*.60
			w.platforms[i]=deck
	for list in [w.crates,w.objects]:
		for obj in list:
			if absf(float(obj.y))>.01:continue
			var floor: float=w.floor_at(float(obj.x))
			if has_floor(floor):obj.y=floor
	for item in w.pickups:
		if item.has("rescue_id") or item.has("secret"):continue
		var floor: float=w.floor_at(float(item.x))
		if not has_floor(floor):continue
		if float(item.y)>=-56.:item.y=float(item.y)+floor
		elif floor>45.:item.y=float(item.y)+floor*.60

static func lift_flat_save(w) -> void:
	if not PROFILES.has(w.section):return
	align_world(w)
	for npc in w.npcs:
		if str(npc.get("secret","")).is_empty() and absf(float(npc.y))<.01:
			var floor: float=w.floor_at(float(npc.x))
			if has_floor(floor):npc.y=floor
	for item in w.pickups:
		if not item.has("rescue_id") or float(item.y)<-72.:continue
		var floor: float=w.floor_at(float(item.x))
		if has_floor(floor):
			item.y=float(item.y)+floor
			if w.gift_drops.has(str(item.rescue_id)):w.gift_drops[str(item.rescue_id)].y=item.y
	var support: float=w.floor_at(w.player.x)
	var saddle: float=42. if bool(w.mount.ridden) else 0.
	if has_floor(support) and (absf(w.player.y+saddle)<.1 or w.player.y+saddle>support):
		w.player.y=support-saddle

static func restore_revision(w,revision: int) -> void:
	if revision<1 or (revision<2 and w.section=="arena"):lift_flat_save(w)
	if revision<2 and w.section=="arena":
		for deck in ARENA_WALKWAYS:
			if deck not in w.platforms:w.platforms.append(deck)
		w.boss.y=w.floor_at(float(w.boss.x))
	if revision>=REVISION:
		install_branch_beats(w)
		return
	if w.section=="relay" and revision>=1 and revision<3:migrate_relay_support(w)
	if revision>=1 and not (w.section=="relay" and revision<3):migrate_profile_support(w)
	install_walkways(w)
	# Unclaimed legacy drops used an absolute Y. The saved object keeps their identity.
	for item in w.pickups:
		if item.kind!="points" or not str(item.id).ends_with(":gift"):continue
		for o in w.objects:
			if str(o.id)+":gift"==item.id and o.kind in ["surprise","planks","rock"]:
				item.y=float(o.y)-35.
				break

static func install_walkways(w) -> void:
	for deck: Rect2 in ROUTE_WALKWAYS.get(w.section,[]):
		if deck not in w.platforms:w.platforms.append(deck)
	var decks: Array=RELAY_WALKWAYS if w.section=="relay" else BRANCH_WALKWAYS.get(w.section,[])
	if decks.is_empty():return
	for deck in decks:
		if deck not in w.platforms:w.platforms.append(deck)
	if w.section=="relay":
		for item in w.pickups:
			if RELAY_FRUIT.has(item.id):
				var point: Vector2=RELAY_FRUIT[item.id]
				item.x=point.x;item.y=point.y
	if w.section!="roots":
		var supply: Dictionary={"id":RELAY_AMMO,"x":4608.,"y":-177.,"kind":"pistol_ammo"} if w.section=="relay" else BRANCH_SUPPLIES[w.section]
		CampaignRoutes.install_pickup(w,supply)
	install_branch_beats(w)

static func install_branch_beats(w) -> void:
	var zone: Dictionary=BRANCH_ZONES.get(w.section,{})
	if not zone.is_empty():
		var existing: int=w.zones.find_custom(func(candidate):return candidate.id==zone.id)
		if existing<0:w.zones.append(zone.duplicate())
		else:w.zones[existing].merge(zone,true)
	match w.section:
		"water":
			var current: int=w.zones.find_custom(func(candidate):return candidate.id==BASIN_CURRENT.id)
			if current<0:w.zones.append(BASIN_CURRENT.duplicate())
			else:w.zones[current].merge(BASIN_CURRENT,true)
			if not w.hazards.any(func(hazard):return hazard.id==BASIN_SLUICE.id):w.hazards.append(BASIN_SLUICE.duplicate())
			CampaignRoutes.install_pickup(w,BASIN_UPPER_AMMO)
		"terrace":
			if GARDEN_LIFT_DECK not in w.platforms:w.platforms.append(GARDEN_LIFT_DECK)
			CampaignRoutes.install_pickup(w,GARDEN_LIFT_SUPPLY)
		"roots":
			CampaignContent.install_root_cover(w,BRANCH_SUPPLIES.roots)

static func saved_deck_support(w,x: float,y: float) -> bool:
	for deck: Rect2 in w.platforms:
		if x>=deck.position.x-9. and x<=deck.end.x+9. and absf(y-deck.position.y)<.1 and not w.disabled_platforms.has(deck.position.x):return true
	return false

## Revision 3 had the same landmarks but flat connecting approaches. Apply
## only their floor delta, retaining upper decks, airborne motion, inventories,
## claims and actor IDs. A new raised surface also resolves a foot already
## below it. Stable authored platforms themselves keep their saved positions.
static func migrate_profile_support(w) -> void:
	if not LEGACY_V3_PROFILES.has(w.section) or w.section=="arena":return
	var previous: Array=LEGACY_V3_PROFILES[w.section]
	var foot:=CampaignRoutes.foot(w)
	var old_floor:=profile_height(previous,foot.x)
	var new_floor: float=w.floor_at(foot.x)
	if has_floor(new_floor) and not saved_deck_support(w,foot.x,foot.y) and (absf(foot.y-old_floor)<.1 or foot.y>new_floor):
		w.player.y+=new_floor-foot.y
	for actors in [w.enemies,w.npcs,w.crates,w.objects]:
		for actor: Dictionary in actors:
			if not str(actor.get("secret","")).is_empty():continue
			var x:=float(actor.x)
			var before:=profile_height(previous,x)
			var after: float=w.floor_at(x)
			if not has_floor(after) or is_equal_approx(before,after):continue
			if actor.has("kind") and CampaignContent.flying(str(actor.kind)):
				actor.y=float(actor.y)+after-before
			elif absf(float(actor.y)-before)<.1 and not saved_deck_support(w,x,float(actor.y)):
				actor.y=after
			if actor.get("home") is Vector2:
				var home: Vector2=actor.home
				if (actor.has("kind") and CampaignContent.flying(str(actor.kind))) or absf(home.y-profile_height(previous,home.x))<.1:
					actor.home=Vector2(home.x,home.y+height(w.section,home.x)-profile_height(previous,home.x))
	for item: Dictionary in w.pickups:
		if not str(item.get("secret","")).is_empty():continue
		var x:=float(item.x)
		var before:=profile_height(previous,x)
		var after: float=w.floor_at(x)
		if not has_floor(after) or float(item.y)<before-56.:continue
		item.y=float(item.y)+after-before
		var rescue_id:=str(item.get("rescue_id",""))
		if w.gift_drops.has(rescue_id):w.gift_drops[rescue_id].y=item.y
	if w.mount.has("floor_y"):
		var x:=float(w.mount.x)
		if absf(float(w.mount.floor_y)-profile_height(previous,x))<.1 and has_floor(w.floor_at(x)) and not saved_deck_support(w,x,float(w.mount.floor_y)):
			w.mount.floor_y=w.floor_at(x)

## A read-only landing landmark for camera framing. The caller supplies the
## grounded foot and signed look-ahead distance; this never moves an actor.
## Follow a whole contiguous descent to its first real shelf, not a mid-slope
## sample. An upper one-way deck and a void cannot masquerade as that shelf.
static func camera_drop_preview(w,foot: Vector2,lead: float) -> Vector2:
	if absf(lead)<1.:return Vector2.INF
	var support: float=w.floor_at(foot.x,foot.y)
	if not has_floor(support) or absf(foot.y-support)>.5:return Vector2.INF
	var direction:=signf(lead)
	if CampaignRoutes.is_fork(str(w.section)):
		if direction<0. or foot.y<-.5:return Vector2.INF
		var lip:=CampaignRoutes.HATCH_X if w.section=="fork_two" else CampaignRoutes.DROP_X
		var landing:=CampaignRoutes.LOWER_FLOOR
		if w.section=="fork_two" and not CampaignRoutes.hatch_open(w):return Vector2.INF
		if w.section=="fork_one" and CampaignRoutes.pump_open(w) and foot.x>CampaignRoutes.DROP_X:
			lip=CampaignRoutes.DRY_START;landing=CampaignRoutes.DRY_FLOOR
		if lip>=foot.x and lip-foot.x<=absf(lead):return Vector2(lip+40.,landing)
		return Vector2.INF
	var points: Array=PROFILES.get(w.section,[]).duplicate()
	if direction<0.:points.reverse()
	for i in range(1,points.size()):
		var from: Vector2=points[i-1]
		var to: Vector2=points[i]
		if to.y<=from.y+.5 or (to.x-foot.x)*direction<0.:continue
		if (from.x-foot.x)*direction>absf(lead):break
		var landing:=to
		for next in range(i+1,points.size()):
			var point: Vector2=points[next]
			if point.y<=landing.y+.5:break
			landing=point
		if landing.y<=foot.y+10.:continue
		var clear:=true
		for pit: Vector2 in w.pits:
			if maxf(foot.x,landing.x)>pit.x and minf(foot.x,landing.x)<pit.y:
				clear=false;break
		if clear:return landing
	return Vector2.INF

static func migrate_relay_support(w) -> void:
	var foot: Vector2=CampaignRoutes.foot(w)
	var old_floor:=profile_height(OLD_RELAY,foot.x)
	var new_floor: float=w.floor_at(foot.x)
	if has_floor(new_floor) and (absf(foot.y-old_floor)<.1 or foot.y>new_floor):
		w.player.y+=new_floor-foot.y
	for actors in [w.enemies,w.npcs,w.crates,w.objects]:
		for actor in actors:
			var x:=float(actor.x)
			var floor: float=w.floor_at(x)
			if has_floor(floor) and absf(float(actor.y)-profile_height(OLD_RELAY,x))<.1:actor.y=floor
	for item in w.pickups:
		var x:=float(item.x)
		var old_support:=profile_height(OLD_RELAY,x)
		var floor: float=w.floor_at(x)
		if has_floor(floor) and float(item.y)>=old_support-56.:item.y=float(item.y)+floor-old_support
	if w.mount.has("floor_y"):
		var x:=float(w.mount.x)
		if absf(float(w.mount.floor_y)-profile_height(OLD_RELAY,x))<.1:w.mount.floor_y=w.floor_at(x)
