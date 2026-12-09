class_name CampaignContent
extends RefCounted

## Draft game-content identities, not new approved AIONIA canon.
const REGIONS := {"water":["leech","hopper","siphon"],"terrace":["kite","mirror","vine"],"roots":["burrow","conductor","mimic"]}
const HEAVIES := ["sweeper","glider","borer","patrol"]
const NEW_ENEMIES := {
	"leech":{"family":"canal","atlas":"water-enemies","row":0,"radius":30.,"range":140.,"speed":120.,"flying":false},
	"hopper":{"family":"canal","atlas":"water-enemies","row":4,"radius":28.,"range":260.,"speed":110.,"flying":false},
	"siphon":{"family":"canal","atlas":"water-enemies","row":8,"radius":28.,"range":360.,"speed":65.,"flying":true},
	"kite":{"family":"garden","atlas":"garden-enemies","row":0,"radius":32.,"range":440.,"speed":105.,"flying":true},
	"mirror":{"family":"garden","atlas":"garden-enemies","row":4,"radius":32.,"range":300.,"speed":45.,"flying":false},
	"vine":{"family":"garden","atlas":"garden-enemies","row":8,"radius":35.,"range":230.,"speed":0.,"flying":false},
	"burrow":{"family":"roots","atlas":"root-enemies","row":0,"radius":30.,"range":230.,"speed":90.,"flying":false},
	"conductor":{"family":"roots","atlas":"root-enemies","row":4,"radius":32.,"range":400.,"speed":35.,"flying":false},
	"mimic":{"family":"roots","atlas":"root-enemies","row":8,"radius":34.,"range":180.,"speed":140.,"flying":false}
}
const SCENES := {"water":["moss_water","deep_channel","sunken_station"],"terrace":["hanging_gardens","wind_terraces","glass_greenhouse"],"roots":["root_corridor","crystal_hollow","drill_chamber"]}
const OBJECTS := ["planks","gate","lamp","relay","bridge","current","updraft","rock","surprise","cage","turret","panel"]
const TURRET_CYCLE := 3.
const TURRET_WARNING := .8
const TURRET_SAFE_RANGE := 140.
const TURRET_RANGE := 500.
const TURRET_HIT_TIME := .18
const TURRET_RECOIL_TIME := .22
const TURRET_HULL := Rect2(-38.,-77.,81.,41.)
const TURRET_PIVOT := Rect2(-23.,-36.,46.,17.)
const TURRET_WRECK_AGE := 2.
const RELAY_DRONE := "relay:enemy:312"
const RELAY_SCOUT := "relay:enemy:313"
const RELAY_GRATE := "relay:basin:grate"
const RELAY_GRATE_AMMO := "relay:basin:ammo"
const ROOT_COVER := "roots:hollow:cover"
const ROOT_COVER_X := 7700.
const RELAY_COVERS := [Rect2(4480.,60.,96.,36.),Rect2(4749.,-124.,96.,36.)]
const QUAY_COVERS := [Rect2(8178.,-36.,96.,36.),Rect2(8580.,-36.,96.,36.)]
const CAUSEWAY_COVERS := [Rect2(803.,34.,96.,36.),Rect2(2280.,-90.,96.,36.)]
const WATER_COVERS := [Rect2(5930.,-4.,96.,36.),Rect2(5990.,172.,96.,36.)]
const TERRACE_COVERS := [Rect2(7560.,-94.,96.,36.)]
const HOLLOW_COVER := Rect2(7820.,40.,96.,36.)

## Handcrafted 8-encounter arcs per leaf route (0.31.0).
## Each beat pairs a clear cue -> player decision -> counterplay -> reward,
## replacing equal-interval 5-enemy blobs and monotonous geometry wallpaper.
const LEAF_PLANS := {
	"water": [
		{"ratio":0.10,"role":"teach_leech","enemies":[["leech",0.,0.],["leech",210.,0.]],"platforms":[[60.,-72.,165.]],"crate":340.,"fruit":[40.,-112.,3]},
		{"ratio":0.20,"role":"teach_hopper","enemies":[["hopper",0.,0.],["hopper",240.,0.],["slime",410.,0.]],"platforms":[[120.,-75.,150.],[340.,-120.,145.]],"pit":[165.,255.],"fruit":[175.,-115.,3]},
		{"ratio":0.29,"role":"teach_siphon","enemies":[["siphon",60.,-125.],["leech",250.,0.],["siphon",440.,-135.]],"platforms":[[0.,-68.,155.],[280.,-95.,175.]],"crate":490.},
		{"ratio":0.40,"role":"current_combo","enemies":[["leech",0.,0.],["hopper",195.,0.],["siphon",465.,-125.]],"platforms":[[455.,-72.,150.],[120.,-85.,155.]],"pit":[230.,325.],"fruit":[235.,-125.,3]},
		{"ratio":0.52,"role":"channel_ambush","enemies":[["hopper",0.,0.],["siphon",165.,-130.],["beetle",320.,0.],["leech",470.,0.]],"platforms":[[70.,-78.,170.],[310.,-132.,165.]],"crate":560.},
		{"ratio":0.63,"role":"heavy_sweeper","enemies":[["siphon",90.,-130.],["leech",260.,0.],["hopper",450.,0.]],"platforms":[[40.,-75.,160.],[290.,-125.,165.]],"crate":-120.,"fruit":[70.,-118.,3]},
		{"ratio":0.76,"role":"sluice_gauntlet","enemies":[["hopper",0.,0.],["siphon",180.,-135.],["leech",340.,0.],["drone",490.,-125.]],"platforms":[[95.,-80.,165.],[345.,-78.,170.]],"pit":[220.,310.],"crate":580.},
		{"ratio":0.87,"role":"water_exam","enemies":[["leech",0.,0.],["hopper",165.,0.],["siphon",315.,-130.]],"platforms":[[120.,-78.,165.],[360.,-128.,175.]],"crate":-140.,"fruit":[145.,-118.,4]}
	],
	"terrace": [
		{"ratio":0.10,"role":"teach_kite","enemies":[["kite",40.,-125.],["kite",260.,-135.]],"platforms":[[80.,-75.,165.],[265.,-135.,155.]],"crate":360.,"fruit":[95.,-115.,3]},
		{"ratio":0.20,"role":"teach_mirror","enemies":[["mirror",80.,0.],["crow",290.,-120.]],"platforms":[[0.,-72.,155.],[210.,-132.,160.]],"pit":[135.,230.],"fruit":[145.,-112.,3]},
		{"ratio":0.29,"role":"teach_vine","enemies":[["vine",110.,0.],["kite",285.,-130.],["vine",450.,0.]],"platforms":[[40.,-82.,165.],[275.,-138.,170.]],"crate":520.},
		{"ratio":0.40,"role":"updraft_combo","enemies":[["kite",120.,-135.],["mirror",310.,0.],["vine",460.,0.]],"platforms":[[90.,-78.,160.],[270.,-142.,170.]],"pit":[205.,295.],"fruit":[215.,-175.,3]},
		{"ratio":0.52,"role":"garden_vantage","enemies":[["mirror",0.,0.],["kite",185.,-135.],["seed",350.,-75.],["vine",495.,0.]],"platforms":[[295.,-75.,155.],[85.,-132.,165.]],"crate":570.},
		{"ratio":0.63,"role":"heavy_glider","enemies":[["kite",110.,-135.],["vine",290.,0.],["mirror",470.,0.]],"platforms":[[55.,-78.,165.],[260.,-138.,175.]],"crate":-120.,"fruit":[75.,-120.,3]},
		{"ratio":0.76,"role":"gust_gauntlet","enemies":[["vine",0.,0.],["kite",175.,-135.],["mirror",345.,0.],["drone",500.,-125.]],"platforms":[[105.,-78.,165.],[310.,-140.,165.]],"pit":[220.,315.],"crate":585.},
		{"ratio":0.87,"role":"terrace_exam","enemies":[["kite",0.,-130.],["mirror",170.,0.],["vine",330.,0.]],"platforms":[[90.,-78.,165.],[300.,-138.,180.]],"crate":-140.,"fruit":[115.,-118.,4]}
	],
	"roots": [
		{"ratio":0.10,"role":"teach_burrow","enemies":[["burrow",40.,0.],["burrow",275.,0.]],"platforms":[[110.,-72.,165.]],"crate":370.,"fruit":[130.,-112.,3]},
		{"ratio":0.20,"role":"teach_conductor","enemies":[["conductor",150.,0.],["beetle",320.,0.],["burrow",460.,0.]],"platforms":[[60.,-75.,160.],[285.,-122.,155.]],"fruit":[85.,-115.,3]},
		{"ratio":0.29,"role":"teach_mimic","enemies":[["mimic",70.,0.],["burrow",260.,0.],["wisp",430.,-120.]],"platforms":[[130.,-76.,165.],[340.,-120.,155.]],"crate":510.},
		{"ratio":0.40,"role":"dark_combo","enemies":[["burrow",0.,0.],["conductor",345.,0.],["mimic",495.,0.]],"platforms":[[460.,-72.,150.],[125.,-82.,160.]],"fruit":[150.,-122.,3]},
		{"ratio":0.52,"role":"hollow_ambush","enemies":[["mimic",0.,0.],["burrow",175.,0.],["conductor",350.,0.],["slime",490.,0.]],"platforms":[[85.,-76.,165.],[305.,-126.,165.]],"crate":565.},
		{"ratio":0.63,"role":"heavy_borer","enemies":[["conductor",100.,0.],["burrow",290.,0.],["mimic",470.,0.]],"platforms":[[45.,-78.,165.],[270.,-128.,170.]],"crate":-120.,"fruit":[65.,-120.,3]},
		{"ratio":0.76,"role":"crystal_gauntlet","enemies":[["burrow",0.,0.],["mimic",185.,0.],["conductor",365.,0.],["wisp",515.,-125.]],"platforms":[[100.,-76.,165.],[325.,-124.,170.]],"crate":590.},
		{"ratio":0.87,"role":"roots_exam","enemies":[["burrow",0.,0.],["conductor",175.,0.],["mimic",335.,0.]],"platforms":[[115.,-76.,165.],[345.,-126.,180.]],"crate":-140.,"fruit":[135.,-118.,4]}
	]
}

## Handcrafted main-path encounters (0.35.0 -> 0.45.0) for shore, quay, canopy, and relay.
## Replaces uniform platform/crate/fruit grid wallpaper with readable sightline,
## flank, mechanism, and move-and-shoot encounters. Shore avoids x 5780..6490
## to keep the required ravine crossing clear.
const MAIN_PLANS := {
	"shore": [
		{"x":1850.,"role":"shore_priority","enemies":[["gnome",0.,0.],["lantern_scout",220.,0.],["gnome",360.,0.]],"platforms":[[110.,-70.,175.]],"crate":420.,"fruit":[130.,-112.,3]},
		{"x":3150.,"role":"shore_vertical","enemies":[["crow",60.,-120.],["gnome",210.,0.],["cap_lobber",390.,0.],["crow",500.,-130.]],"platforms":[[40.,-72.,165.],[240.,-135.,170.]],"prop":["bridge",180.],"fruit":[65.,-112.,3]},
		{"x":4450.,"role":"shore_pre_bridge","enemies":[["beetle",0.,0.],["seed",215.,0.],["crow",350.,-125.],["beetle",495.,0.]],"platforms":[[120.,-75.,170.],[340.,-128.,160.]],"prop":["turret",320.],"crate":560.,"fruit":[140.,-115.,3]},
		{"x":6680.,"role":"shore_finish","enemies":[["beetle",0.,0.],["seed",190.,0.],["crow",330.,-120.],["seed",470.,0.]],"platforms":[[90.,-75.,175.]],"crate":530.,"fruit":[115.,-115.,3]}
	],
	"quay": [
		{"x":2150.,"role":"quay_skimmer_intro","enemies":[["gnome",0.,0.],["drone",190.,-120.],["gnome",350.,0.]],"platforms":[[120.,-82.,170.]],"crate":430.,"fruit":[145.,-122.,3]},
		{"x":4100.,"role":"quay_armour_air","enemies":[["beetle",0.,0.],["drone",180.,-125.],["beetle",350.,0.],["drone",510.,-120.]],"platforms":[[95.,-84.,175.],[310.,-136.,165.]],"crate":580.,"fruit":[115.,-124.,3]},
		{"x":6250.,"role":"quay_crossfire","enemies":[["seed",0.,0.],["beetle",205.,0.],["drone",355.,-125.],["seed",505.,0.]],"platforms":[[140.,-82.,175.],[360.,-138.,165.]],"prop":["turret",315.],"crate":565.,"fruit":[380.,-178.,3]},
		{"x":7950.,"role":"quay_approach","enemies":[["drone",40.,-125.],["beetle",200.,0.],["lantern_scout",348.,0.],["beetle",490.,0.]],"platforms":[[120.,-84.,175.],[355.,-132.,170.]],"crate":-130.,"fruit":[145.,-124.,3]}
	],
	"canopy": [
		{"x":1250.,"role":"canopy_high_entry","enemies":[["crow",0.,-120.],["seed",210.,0.],["crow",380.,-130.]],"platforms":[[70.,-74.,165.],[265.,-136.,165.]],"crate":440.,"fruit":[90.,-114.,3]},
		{"x":2350.,"role":"canopy_gauntlet","enemies":[["moth",0.,-125.],["drone",195.,-125.],["seed",365.,0.],["crow",515.,-120.]],"platforms":[[80.,-76.,165.],[285.,-138.,175.]],"prop":["updraft",160.],"crate":575.,"fruit":[300.,-178.,3]}
	],
	"causeway": [
		{"x":900.,"role":"causeway_low_approach","enemies":[["beetle",228.,0.],["gnome",340.,0.]],"platforms":[[40.,-45.,130.],[205.,-92.,140.]],"prop":["cage",90.],"vacant_cage":true,"crate":410.,"fruit":[55.,-84.,3]},
		{"x":1550.,"role":"causeway_cover","enemies":[["lantern_scout",180.,0.],["beetle",390.,0.]],"platforms":[[75.,-74.,152.],[249.,-116.,178.]],"prop":["turret",410.],"crate":-75.,"fruit":[265.,-155.,3]},
		{"x":2330.,"role":"causeway_relay_approach","enemies":[["gnome",95.,0.],["seed",280.,0.],["beetle",510.,0.]],"platforms":[[35.,-128.,150.],[232.,-89.,164.],[426.,-48.,153.]],"crate":640.,"fruit":[255.,-128.,3]}
	],
	"relay": [
		{"x":2050.,"role":"relay_rejoin","enemies":[["drone",0.,-120.],["beetle",195.,0.],["seed",375.,0.],["drone",520.,-125.]],"platforms":[[110.,-76.,170.],[320.,-132.,165.]],"crate":585.,"fruit":[130.,-116.,3]},
		{"x":4150.,"role":"relay_lanes","enemies":[["seed",0.,0.],["gnome",180.,0.],["drone",330.,-125.],["lantern_scout",720.,-88.],["gnome",610.,0.]],"prop":["planks",220.],"fruit":[405.,-180.,3]},
		{"x":6250.,"role":"relay_patrol_support","enemies":[["beetle",0.,0.],["drone",210.,-125.],["beetle",390.,0.],["drone",540.,-120.]],"platforms":[[95.,-78.,170.],[310.,-132.,170.]],"crate":590.,"fruit":[115.,-118.,3]},
		{"x":8200.,"role":"relay_breach","enemies":[["drone",0.,-125.],["beetle",175.,0.],["seed",335.,0.],["beetle",490.,0.],["drone",615.,-125.]],"platforms":[[105.,-78.,175.],[330.,-134.,175.]],"prop":["turret",310.],"crate":-130.,"fruit":[125.,-118.,3]}
	]
}

static func flying(kind: String) -> bool:
	return kind in ["crow","moth","drone","wisp","glider",CampaignHive.KIND] or (NEW_ENEMIES.has(kind) and bool(NEW_ENEMIES[kind].flying))

static func relay_opening_blocked(w,e: Dictionary) -> bool:
	if w.section!="relay" or str(e.id) not in [RELAY_DRONE,RELAY_SCOUT]:return false
	var partner_id:=RELAY_DRONE if e.id==RELAY_SCOUT else RELAY_SCOUT
	for partner in w.enemies:
		if partner.id==partner_id and not bool(partner.defeated):
			return float(partner.windup)>0. or float(partner.get("flash",0.))>0. or float(partner.get("recover",0.))>0.
	return false

static func install_relay_grate(w) -> void:
	if w.section!="relay":return
	var open: bool=w.activated.has(RELAY_GRATE)
	if not w.objects.any(func(o):return o.id==RELAY_GRATE):
		var x:=4626.
		w.objects.append({"id":RELAY_GRATE,"kind":"copper_grate","x":x,"y":w.floor_at(x),
			"hp":0 if open else 2,"active":open,"secret":""})
	if open:release_relay_ammo(w)

static func release_relay_ammo(w) -> void:
	if w.taken.has(RELAY_GRATE_AMMO) or w.pickups.any(func(item):return item.id==RELAY_GRATE_AMMO):return
	var x:=4644.
	w.pickups.append({"id":RELAY_GRATE_AMMO,"kind":"pistol_ammo","x":x,"y":w.floor_at(x)-35.})

static func install_root_cover(w,supply: Dictionary) -> void:
	# Legacy visits could find the copy or take this ammo before a cover existed.
	var opened: bool=w.activated.has(ROOT_COVER) or w.taken.has(supply.id) or w.discovered.has("story:roots_secret")
	if opened:w.activated[ROOT_COVER]=true
	if not w.objects.any(func(o):return o.id==ROOT_COVER):
		w.objects.append({"id":ROOT_COVER,"kind":"copper_grate","x":ROOT_COVER_X,"y":w.floor_at(ROOT_COVER_X),
			"hp":0 if opened else 2,"active":opened,"secret":""})
	if opened:
		CampaignRoutes.install_pickup(w,supply)
	else:
		w.pickups=w.pickups.filter(func(item):return item.id!=supply.id)

static func field_covers(section: String) -> Array:
	match section:
		"quay":return QUAY_COVERS
		"causeway":return CAUSEWAY_COVERS
		"water":return WATER_COVERS
		"terrace":return TERRACE_COVERS
		"roots":return [HOLLOW_COVER]
		"relay":return RELAY_COVERS
	return []

static func cover_contact(w,from: Vector2,to: Vector2) -> Vector2:
	var best:=CampaignRoutes.cover_contact(w,from,to)
	for cover: Rect2 in field_covers(w.section):
		if maxf(from.x,to.x)<cover.position.x or minf(from.x,to.x)>cover.end.x:continue
		if cover.has_point(from):return from
		var ne:=Vector2(cover.end.x,cover.position.y)
		var sw:=Vector2(cover.position.x,cover.end.y)
		var previous:=sw
		for corner: Vector2 in [cover.position,ne,cover.end,sw]:
			var hit: Variant=Geometry2D.segment_intersects_segment(from,to,previous,corner)
			if hit is Vector2 and from.distance_squared_to(hit)<from.distance_squared_to(best):best=hit
			previous=corner
	return best

static func populate(w) -> void:
	w.encounters.clear();w.objects.clear();w.zones.clear();w.rooms.clear();w.hazards.clear()
	var regional: Array=REGIONS.get(w.section,[])
	var is_leaf: bool=not regional.is_empty()
	if not is_leaf and w.section!="arena":regional=["gnome","seed","crow"] if w.section!="quay" else ["drone","beetle","gnome"]
	if is_leaf:
		var plans: Array=LEAF_PLANS.get(w.section,[])
		var rhythm_rng:=RandomNumberGenerator.new();rhythm_rng.seed=w.run_seed+abs(w.section.hash())+1703
		var crate_index:=0
		for i in plans.size():
			var plan: Dictionary=plans[i]
			var x: float=clampf(w.length()*float(plan.ratio),1350.,w.length()-1650.)
			var variant: int=rhythm_rng.randi_range(0,2)
			if i>0 and i<plans.size()-1:x+=rhythm_rng.randf_range(-90.,90.)
			if plan.has("pit"):
				var pit_spec: Array=plan.pit
				var px: float=x+float(pit_spec[0]);var px_end: float=x+float(pit_spec[1])
				w.pits.append(Vector2(px,px_end))
				w.platforms.append(Rect2(px+10.,-56.,maxf(68.,px_end-px-20.),18.))
			for plat in plan.get("platforms",[]):
				w.platforms.append(Rect2(x+float(plat[0]),float(plat[1]),float(plat[2]),18.))
			var ids: Array[String]=[]
			var roster: Array=plan.get("enemies",[])
			var jitter: float=[-18.,0.,22.][variant]
			for k in roster.size():
				var entry: Array=roster[k]
				var kind: String=str(entry[0])
				var ex: float=x+float(entry[1])+(jitter if k>0 else 0.)
				var ey: float=float(entry[2])
				w.spawn_enemy(kind,ex,ey,300+i*10+k)
				ids.append(w.section+":enemy:"+str(300+i*10+k))
			if plan.has("crate"):
				var cx: float=x+float(plan.crate)
				if CampaignGround.has_floor(w.floor_at(cx)):
					var cid: String=w.section+":crate:"+str(crate_index)
					if not w.taken.has(cid):w.crates.append({"id":cid,"x":cx,"y":0.,"kind":"heavy","hp":1})
					crate_index+=1
			if plan.has("fruit"):
				var fspec: Array=plan.fruit
				for j in int(fspec[2]):
					var fid: String=w.section+":arc-fruit:"+str(i)+":"+str(j)
					if not w.taken.has(fid):w.pickups.append({"id":fid,"x":x+float(fspec[0])+j*46.,"y":float(fspec[1]),"kind":"fruit_"+str((i+j)%8)})
			w.encounters.append({"id":w.section+":encounter:"+str(i),"x":x,"variant":variant,"role":str(plan.role),"scene":SCENES[w.section][clampi(int(i*3/plans.size()),0,2)],"enemies":ids})
	elif MAIN_PLANS.has(w.section):
		var plans: Array=MAIN_PLANS[w.section]
		var rhythm_rng:=RandomNumberGenerator.new();rhythm_rng.seed=w.run_seed+abs(w.section.hash())+1703
		var main_crate_index:=0
		for i in plans.size():
			var plan: Dictionary=plans[i]
			var x: float=float(plan.x)
			var variant: int=rhythm_rng.randi_range(0,2)
			var jitter: float=[-16.,0.,18.][variant]
			for plat in plan.get("platforms",[]):
				w.platforms.append(Rect2(x+float(plat[0]),float(plat[1]),float(plat[2]),18.))
			if plan.has("prop"):
				var pspec: Array=plan.prop
				var pkind: String=str(pspec[0]);var px: float=x+float(pspec[1])
				if CampaignGround.has_floor(w.floor_at(px)):
					var pid: String=w.section+":tactic:"+str(i)
					var vacant: bool=bool(plan.get("vacant_cage",false))
					w.objects.append({"id":pid,"kind":pkind,"x":px,"y":0.,"hp":2,"active":vacant or w.activated.has(pid),"secret":"","vacant":vacant})
					if pkind=="planks":w.platforms.append(Rect2(px-80.,-55.,160.,18.))
			var ids: Array[String]=[]
			var roster: Array=plan.get("enemies",[])
			for k in roster.size():
				var entry: Array=roster[k]
				var kind: String=str(entry[0])
				var perch: bool=plan.role=="relay_lanes" and kind=="lantern_scout"
				w.spawn_enemy(kind,x+float(entry[1])+(jitter if k>0 and not perch else 0.),float(entry[2]),300+i*10+k)
				if perch:
					var scout: Dictionary=w.enemies.back()
					scout.roof_perch=true
					scout.wait=1.35
				ids.append(w.section+":enemy:"+str(300+i*10+k))
			if plan.has("crate"):
				var cx: float=x+float(plan.crate)
				if CampaignGround.has_floor(w.floor_at(cx)):
					var cid: String=w.section+":crate:"+str(main_crate_index)
					if not w.taken.has(cid):w.crates.append({"id":cid,"x":cx,"y":0.,"kind":"heavy","hp":1})
					main_crate_index+=1
			if plan.has("fruit"):
				var fspec: Array=plan.fruit
				for j in int(fspec[2]):
					var fid: String=w.section+":arc-fruit:"+str(i)+":"+str(j)
					if not w.taken.has(fid):w.pickups.append({"id":fid,"x":x+float(fspec[0])+j*46.,"y":float(fspec[1]),"kind":"fruit_"+str((i+j)%8)})
			w.encounters.append({"id":w.section+":encounter:"+str(i),"x":x,"variant":variant,"role":str(plan.role),"scene":w.section,"enemies":ids})
	if is_leaf:
		for i in 2:
			var x: float=w.length()*(.30 if i==0 else .68)
			var id: String=w.section+":secret:"+str(i)
			w.rooms.append({"id":id,"x":x,"y":-140.,"width":270.,"opened":w.discovered.has(id)})
			w.objects.append({"id":id+":door","kind":"rock" if w.section=="roots" else "panel","x":x-175.,"y":0.,"hp":2,"active":w.discovered.has(id),"secret":id})
			for j in 2:
				w.platforms.append(Rect2(x-290.+j*155.,-65.-j*75.,145.,18.))
			for j in 3:w.pickups.append({"id":id+":loot:"+str(j),"x":x-65.+j*65.,"y":-178.,"kind":["magnet","reveal","points"][j],"secret":id})
		var heavy: String={"water":"sweeper","terrace":"glider","roots":"borer"}[w.section]
		w.spawn_enemy(heavy,w.length()*.63,-90. if heavy=="glider" else 0.,700)
		w.mount={"available":true,"ridden":false,"x":560.,"hp":CampaignVehicles.MAX_HP,"type":{"water":"shell","terrace":"wind","roots":"drill"}[w.section],"hurt":0.,"wreck_age":0.}
		# Two signature environmental zones synced with mid & late encounters.
		var zone_kind: String="current" if w.section=="water" else ("updraft" if w.section=="terrace" else "dark")
		w.zones.append({"id":w.section+":flow","kind":zone_kind,"x":w.length()*.38,"width":1050.})
		w.zones.append({"id":w.section+":flow:late","kind":zone_kind,"x":w.length()*.73,"width":1100.})
		for i in 3:
			var hkind: String=("electric" if i%2==0 else "sluice") if w.section=="water" else (("vines" if i%2==0 else "gust") if w.section=="terrace" else ("claw" if i%2==0 else "crystal"))
			w.hazards.append({"id":w.section+":hazard:"+str(i),"kind":hkind,"x":clear_of_pits(w,w.length()*(.41+i*.19)),"clock":float(i)*1.3,"phase":0.,"warn":false})
	if w.section=="relay":w.spawn_enemy("patrol",w.length()*.65,0.,700)
	if w.section!="arena":
		var prop_count: int=5 if is_leaf else 6
		for i in prop_count:
			var kind: String=OBJECTS[(i+abs(w.section.hash()))%OBJECTS.size()]
			var x: float=lerpf(620.,w.length()-820.,float(i)/maxf(1.,prop_count-1))
			if not CampaignGround.has_floor(w.floor_at(x)):continue
			w.objects.append({"id":w.section+":object:"+str(i),"kind":kind,"x":x,"y":0.,"hp":2,"active":w.activated.has(w.section+":object:"+str(i)),"secret":""})
			if kind=="planks":w.platforms.append(Rect2(x-80.,-55.,160.,18.))
		# The first coast lamps establish a visible change, not a tutorial modal.
		if w.section=="shore":
			for i in 2:w.objects.append({"id":"shore:lamp:"+str(i),"kind":"lamp","x":720.+i*600.,"y":0.,"hp":1,"active":w.activated.has("shore:lamp:"+str(i)),"secret":""})
	if w.section=="shore":
		w.pickups.append({"id":"shore:owl_feather","kind":"owl_feather","x":1200.,"y":-35.})
	elif w.section=="quay":
		w.pickups.append({"id":"quay:wolf_charm","kind":"wolf_charm","x":1650.,"y":-35.})
	for i in w.crates.size():w.crates[i].kind=(CampaignWeapons.SPECIAL+["heal","shield","grenade","repair","haste","power","reveal","magnet","owl_feather","wolf_charm"])[i%20]
	for e in w.enemies:
		if bool(e.mini):
			e.mini_role={"water":"current_guard","terrace":"terrace_guard","roots":"drill_guard"}.get(w.section,"current_guard")
			if e.mini_role=="drill_guard":e.armour=2
	for p in w.pickups:
		if p.kind=="repair" and w.section not in ["water","quay","terrace","roots"]:p.kind="grenade"
	for o in w.objects:
		if bool(o.active):apply_surface(w,o)
	CampaignRoutes.install_shelters(w)

static func apply_surface(w,o: Dictionary) -> void:
	# Persistent machinery must restore its collision geometry, too.
	if o.kind=="bridge":
		var surface:=Rect2(float(o.x)-130.,-55.,260.,18.)
		if not w.platforms.has(surface):w.platforms.append(surface)
	elif o.kind=="planks":w.platforms=w.platforms.filter(func(p):return not is_equal_approx(p.position.x,float(o.x)-80.))

static func hit_object(w,p: Vector2,damage: int,from: Vector2=Vector2.INF,check_turrets: bool=true) -> bool:
	var swept:=from.is_finite()
	var low:=(minf(p.x,from.x) if swept else p.x)-45.
	var high:=(maxf(p.x,from.x) if swept else p.x)+45.
	for o in w.objects:
		var x:=float(o.x)
		if x<low or x>high or bool(o.active):continue
		if o.id==CampaignStory.LANTERN_ID:continue
		if o.kind=="current" or o.kind=="updraft":continue
		if o.kind=="turret":
			if check_turrets:
				var contact:=turret_contact(o,from if swept else p,p)
				if contact.is_finite():
					damage_turret(w,o,damage,contact)
					return true
			continue
		var target:=Vector2(x,float(o.y)-35.)
		var nearest:=Geometry2D.get_closest_point_to_segment(target,from,p) if swept else p
		if nearest.distance_squared_to(target)>45.*45.:continue
		o.hp=int(o.hp)-damage
		if int(o.hp)<=0:
			o.active=true;w.activated[str(o.id)]=true;w.pending_events.append("mechanism")
			o.changed=0.
			if str(o.secret)!="":
				w.discovered[str(o.secret)]=true;w.award(str(o.secret),250);w.notice="arc_secret";w.notice_time=2.;w.pending_events.append("secret")
			if o.kind in ["lamp","panel","relay"] and not w.awarded.has(str(o.id)+":power"):
				w.buffs["power"]=maxf(6.,float(w.buffs.get("power",0.)));w.award(str(o.id)+":power",0)
			if o.kind in ["surprise","planks","rock"]:w.pickups.append({"id":str(o.id)+":gift","x":o.x,"y":float(o.y)-35.,"kind":"points"})
			if str(o.id)==RELAY_GRATE:release_relay_ammo(w)
			if str(o.id)==ROOT_COVER:CampaignRoutes.install_pickup(w,CampaignGround.BRANCH_SUPPLIES.roots)
			apply_surface(w,o)
			if o.kind=="relay":w.notice="arc_maintenance";w.notice_time=3.
		return true
	return false

static func turret_bounds(o: Dictionary) -> Rect2:
	var hull:=TURRET_HULL
	if int(o.get("facing",1))<0:hull.position.x=-hull.end.x
	hull.position+=Vector2(float(o.x),float(o.y))
	return hull

static func projectile_rect_contact(from: Vector2,to: Vector2,rect: Rect2) -> Vector2:
	var enter:=0.
	var leave:=1.
	var direction:=to-from
	for axis in 2:
		if is_zero_approx(direction[axis]):
			if from[axis]<rect.position[axis] or from[axis]>rect.end[axis]:return Vector2.INF
			continue
		var a: float=(rect.position[axis]-from[axis])/direction[axis]
		var b: float=(rect.end[axis]-from[axis])/direction[axis]
		enter=maxf(enter,minf(a,b))
		leave=minf(leave,maxf(a,b))
		if enter>leave:return Vector2.INF
	return from+direction*enter

static func turret_contact(o: Dictionary,from: Vector2,to: Vector2,radius: float=0.) -> Vector2:
	var hull:=turret_bounds(o)
	var pivot:=Rect2(Vector2(float(o.x),float(o.y))+TURRET_PIVOT.position,TURRET_PIVOT.size)
	var body:=projectile_rect_contact(from,to,hull.grow(radius))
	var base:=projectile_rect_contact(from,to,pivot.grow(radius))
	return body if from.distance_squared_to(body)<from.distance_squared_to(base) else base

static func trace_turret(w,from: Vector2,to: Vector2,radius: float=0.) -> Dictionary:
	var nearest:=Vector2.INF
	var target: Dictionary={}
	var left:=minf(from.x,to.x)-43.-radius
	var right:=maxf(from.x,to.x)+43.+radius
	for o in w.objects:
		if o.get("kind","")!="turret" or bool(o.active) or float(o.x)<left or float(o.x)>right:continue
		var contact:=turret_contact(o,from,to,radius)
		if from.distance_squared_to(contact)<from.distance_squared_to(nearest):
			nearest=contact
			target=o
	return {} if target.is_empty() else {"target":target,"point":nearest}

static func turret_armour_point(o: Dictionary,point: Vector2) -> Vector2:
	var hull:=turret_bounds(o)
	var pivot:=Rect2(Vector2(float(o.x),float(o.y))+TURRET_PIVOT.position,TURRET_PIVOT.size)
	var body:=point.clamp(hull.position,hull.end)
	var base:=point.clamp(pivot.position,pivot.end)
	return body if point.distance_squared_to(body)<=point.distance_squared_to(base) else base

static func damage_turret(w,o: Dictionary,damage: int,contact: Vector2) -> void:
	if bool(o.active) or damage<=0:return
	o.impact=turret_armour_point(o,contact)
	o.hp=maxi(0,int(o.hp)-damage)
	if int(o.hp)>0:
		o.hurt=TURRET_HIT_TIME
		w.pending_events.append("turret_hit")
		return
	o.active=true
	o.changed=0.
	o.hurt=0.
	o.recoil=0.
	o.clock=0.
	o.erase("warning_facing")
	var id:=str(o.id)
	w.activated[id]=true
	if not w.awarded.has(id+":power"):
		w.buffs["power"]=maxf(6.,float(w.buffs.get("power",0.)))
		w.award(id+":power",0)
	w.pending_events.append("turret_break")

static func blast_turret_contact(w,object: Dictionary,point: Vector2,radius: float) -> Vector2:
	if object.get("kind","")!="turret" or bool(object.active) or absf(float(object.x)-point.x)>radius+43.:return Vector2.INF
	var contact:=turret_armour_point(object,point)
	if point.distance_squared_to(contact)>radius*radius:return Vector2.INF
	if point!=contact and cover_contact(w,point,contact).is_finite():return Vector2.INF
	return contact

static func blast_turrets(w,point: Vector2,radius: float,damage: int) -> void:
	for object in w.objects:
		var contact:=blast_turret_contact(w,object,point,radius)
		if contact.is_finite():damage_turret(w,object,damage,contact)

static func restore_turrets(w) -> void:
	for o in w.objects:
		if o.get("kind","")!="turret":continue
		o.erase("impact")
		o.erase("hurt")
		o.erase("recoil")
		o.erase("warning_facing")
		if bool(o.active) or w.activated.has(str(o.id)):
			o.active=true
			o.hp=0
			o.clock=0.
			o.changed=TURRET_WRECK_AGE
		elif turret_warning(o):
			o.clock=TURRET_CYCLE-TURRET_WARNING-.01

static func turret_warning(o: Dictionary) -> bool:
	return not bool(o.active) and fposmod(float(o.get("clock",0.)),TURRET_CYCLE)>=TURRET_CYCLE-TURRET_WARNING

static func turret_muzzle(o: Dictionary) -> Vector2:
	# Barrel opening in the cannon's resting atlas cel, relative to its base.
	return Vector2(float(o.x)+float(o.get("facing",1))*39.,float(o.y)-60.)

static func push_current(w,distance: float) -> void:
	# A started rope cut holds its footing, or the current carries the hero past the keeper.
	if bool(w.mount.ridden) or not w.grounded() or w.rescue_time>0.:return
	var floor: float=w.floor_at(w.player.x)
	if absf(w.player.y-floor)>.1:return
	var next_x: float=w.player.x+distance
	var next_floor: float=w.floor_at(next_x)
	if CampaignGround.has_floor(next_floor):w.player=Vector2(next_x,next_floor)

static func step(w,dt: float) -> void:
	var active: bool=w.state=="playing"
	for key in w.buffs:w.buffs[key]=maxf(0.,float(w.buffs[key])-dt)
	w.mount.hurt=maxf(0.,float(w.mount.get("hurt",0.))-dt)
	for o in w.objects:
		if bool(o.active):o.changed=float(o.get("changed",9.))+dt
		if active and o.kind=="cage":CampaignRoutes.step_cage(w,o)
		if active and o.kind=="gate" and not bool(o.active) and w.player.y>float(o.y)-80. and w.player.x>float(o.x)-40. and w.player.x<float(o.x)+45.:w.player.x=float(o.x)-40.
		if o.kind=="turret" and not bool(o.active) and (active or w.state=="continue_offer"):
			o.hurt=maxf(0.,float(o.get("hurt",0.))-dt)
			o.recoil=maxf(0.,float(o.get("recoil",0.))-dt)
			var dx: float=w.player.x-float(o.x)
			if absf(dx)<TURRET_SAFE_RANGE or absf(dx)>=TURRET_RANGE:
				o.clock=0.
				o.erase("warning_facing")
			else:
				var warned:=turret_warning(o)
				o.facing=int(o.get("warning_facing",-1 if dx<0. else 1))
				var clock:=fposmod(float(o.get("clock",0.)),TURRET_CYCLE)+dt
				o.clock=fposmod(clock,TURRET_CYCLE)
				if not warned and turret_warning(o):
					o.warning_facing=o.facing
					w.pending_events.append("turret_ready")
				if clock>=TURRET_CYCLE:
					var origin:=turret_muzzle(o)
					o.recoil=TURRET_RECOIL_TIME
					o.erase("warning_facing")
					w.bullets.append({"p":origin,"v":Vector2(float(o.get("facing",1))*200.,0.),"owner":"enemy","age":0.,"kind":"turret_round","damage":1,"pierce":0,"hit":[]})
					w.pending_events.append("turret_fire")
		if active and o.kind in ["current","updraft"] and absf(w.player.x-float(o.x))<110.:
			if o.kind=="current":push_current(w,32.*dt)
			elif o.kind=="updraft" and not w.grounded():w.velocity.y-=1000.*dt
	if not bool(w.mount.available):w.mount.wreck_age=float(w.mount.get("wreck_age",0.))+dt
	for room in w.rooms:
		if w.discovered.has(str(room.id)):room.opened=true
		if active and not bool(room.opened) and absf(w.player.x-float(room.x))<100. and w.player.y < -90.:
			w.discovered[str(room.id)]=true;room.opened=true;w.award(str(room.id),250);w.notice="arc_secret";w.notice_time=2.;w.pending_events.append("secret")
	for h in w.hazards:
		h.clock=float(h.clock)+dt;h.phase=fmod(float(h.clock),4.8);h.warn=float(h.phase)>2.6 and float(h.phase)<3.5
		if float(h.phase)>=3.5 and float(h.phase)<4.1 and int(h.get("last_pulse",-1))!=int(float(h.clock)/4.8):
			h.last_pulse=int(float(h.clock)/4.8)
			var surface: float=w.floor_at(float(h.x))
			if not CampaignGround.has_floor(surface):continue
			if h.kind=="crystal":
				for direction in [-1.,1.]:w.bullets.append({"p":Vector2(float(h.x),surface-115.),"v":Vector2(direction*220.,0.),"owner":"enemy","age":0.,"kind":"crystal","damage":1,"pierce":0,"hit":[]})
			if active and absf(w.player.x-float(h.x))<50.:
				var above: float=surface-w.player.y
				# Like the current, a shove never spoils a rope cut in progress.
				if h.kind=="gust" and above>40.:
					if w.rescue_time<=0.:w.player.x-=70.;w.velocity.y=-180.
				elif h.kind=="sluice" and above<60.:
					if w.rescue_time<=0.:w.player.x-=60.;w.velocity.y=-200.
				elif h.kind not in ["gust","sluice","crystal"] and above<90.:
					if not (h.kind=="electric" and bool(w.mount.ridden) and float(w.mount.get("dive",0.))>0.):w.damage_player("hazard")
	if not w.hazards.is_empty():w.hazards=w.hazards.filter(func(h):return not bool(h.get("once",false)) or float(h.clock)<4.2)
	var current_speed:=0.
	for z in w.zones:
		if not active or w.player.x<float(z.x) or w.player.x>float(z.x)+float(z.width):continue
		if z.kind=="current":current_speed=maxf(current_speed,float(z.get("speed",64. if str(z.id)=="water:flow" else 36.)))
		if z.kind=="updraft" and w.player.y>float(z.get("ceiling",-INF)) and not w.grounded():
			if str(z.id)!="terrace:garden-draft" or CampaignGround.garden_draft_active(w.time):w.velocity.y-=1100.*dt
	if current_speed>0.:push_current(w,current_speed*dt)
	if float(w.buffs.get("magnet",0.))>0.:
		for p in w.pickups:
			if not CampaignRoutes.pickup_exposed(w,p):continue
			var point:=Vector2(float(p.x),float(p.y))
			if point.distance_to(w.player)<250.:point=point.move_toward(w.player,320.*dt);p.x=point.x;p.y=point.y
	w.disabled_platforms.clear()
	for x in w.platform_timers:
		w.platform_timers[x]=maxf(0.,float(w.platform_timers[x])-dt)
		if float(w.platform_timers[x])>0.:w.disabled_platforms[x]=true
	for x in w.bridge_timers:
		w.bridge_timers[x]=maxf(0.,float(w.bridge_timers[x])-dt)
		if float(w.bridge_timers[x])<=0.:w.disabled_platforms[x]=true

## A timed trap on solid ground keeps 90px clear of a pit edge, so a pit
## jump never lands inside it. A trap over a pit stays inert as before.
static func clear_of_pits(w,x: float) -> float:
	if not CampaignGround.has_floor(w.floor_at(x)):return x
	for pit in w.pits:
		if x>pit.x-90. and x<pit.y+90.:
			for candidate in ([pit.x-90.,pit.y+90.] if x<(pit.x+pit.y)*.5 else [pit.y+90.,pit.x-90.]):
				if CampaignGround.has_floor(w.floor_at(candidate)) and not w.pits.any(func(p):return candidate>p.x-90. and candidate<p.y+90.):return candidate
			return x
	return x

## A grounded foe whose body lands inside a field cover can neither be shot
## nor shoot out; it steps to the nearer side of the cover with floor.
static func clear_covers(w) -> void:
	var covers: Array=field_covers(w.section)
	if covers.is_empty():return
	for e in w.enemies:
		if bool(e.defeated) or flying(str(e.kind)):continue
		for cover in covers:
			var grown: Rect2=Rect2(cover).grow(24.)
			if not grown.has_point(Vector2(float(e.x),float(e.y)-30.)):continue
			var sides: Array=[grown.position.x-16.,grown.end.x+16.]
			if float(e.x)>grown.get_center().x:sides.reverse()
			for nx in sides:
				if CampaignGround.has_floor(w.floor_at(nx)) and not covers.any(func(c):return Rect2(c).grow(24.).has_point(Vector2(nx,w.floor_at(nx)-30.))):
					e.x=nx;e.y=w.floor_at(nx);e.home=Vector2(nx,float(e.y));break
			break
