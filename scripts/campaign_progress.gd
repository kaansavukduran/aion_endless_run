class_name CampaignProgress
extends RefCounted

## 0.68.0 optional goals. None of them changes score, rank, stock or the route:
## the Route of the Day fixes a seed and a hero for a calendar day, section
## medals record how a section was played, and one hidden Fragaria strawberry
## rests on a high single-jump platform in each listed section. Earned medals
## and strawberries are kept in the profile across missions.

const MEDAL_SECTIONS := ["shore","quay","canopy","causeway","water","terrace","roots","relay","arena"]
const MEDALS := ["clean","chain","keepers"]
const CHAIN_MEDAL := 4
## Sections that start with captives (checked against populate by a test).
const KEEPER_SECTIONS := ["shore","quay","causeway","water","terrace","roots","relay","arena"]
## Sections with a reachable high platform for the strawberry (tested).
const BERRY_SECTIONS := ["shore","quay","canopy","causeway","water","terrace","roots","relay"]
## Highest platform top above its floor that every hero reaches in one jump
## (jump 620 px/s against 1700 px/s² gravity rises about 113 px).
const SINGLE_JUMP := 95.
const DAILY_KEEP := 30

static func daily_key(date: Dictionary=Time.get_date_dict_from_system()) -> String:
	return "%04d-%02d-%02d"%[int(date.year),int(date.month),int(date.day)]

static func daily_seed(key: String) -> int:
	return 1+absi(key.hash())%1999999999

static func daily_hero(key: String) -> String:
	return str(AionCampaignWorld.HEROES[daily_seed(key)%AionCampaignWorld.HEROES.size()])

## Called at the end of load_section, after the ground and walkways are final.
static func enter_section(w) -> void:
	w.section_losses_start=w.losses;w.section_best_chain=0
	place_berry(w)

static func keepers(w) -> Array:
	return w.npcs.filter(func(n):return str(n.get("secret",""))=="" and str(n.get("role","keeper"))!="")

static func offered(section: String) -> Array:
	if not section in MEDAL_SECTIONS:return []
	return ["clean","chain","keepers"] if section in KEEPER_SECTIONS else ["clean","chain"]

## Medals the section just finished earns for the first time in this mission.
static func finish_section(w) -> Array:
	var earned: Array=[]
	for medal in offered(str(w.section)):
		var ok:=false
		match medal:
			"clean":ok=w.losses==w.section_losses_start
			"chain":ok=w.section_best_chain>=CHAIN_MEDAL
			"keepers":
				var list:=keepers(w)
				ok=not list.is_empty() and list.all(func(n):return bool(n.freed))
		var id: String=str(w.section)+":"+medal
		if ok and not w.run_medals.has(id):w.run_medals[id]=true;earned.append(medal)
	return earned

static func berry_spot(w) -> Vector2:
	var best:=Rect2();var found:=false
	for p in w.platforms:
		if not p is Rect2 or p.size.x<60.:continue
		var cx: float=p.get_center().x
		if cx<w.length()*.25 or cx>w.length()-300.:continue
		var rise: float=w.floor_at(cx)-p.position.y
		if rise<40. or rise>SINGLE_JUMP:continue
		if not found or p.position.y<best.position.y or (is_equal_approx(p.position.y,best.position.y) and p.position.x>best.position.x):best=p;found=true
	return Vector2(best.get_center().x,best.position.y-34.) if found else Vector2.INF

static func place_berry(w) -> void:
	if not str(w.section) in BERRY_SECTIONS:return
	var id: String=str(w.section)+":berry"
	if w.taken.has(id):return
	var spot:=berry_spot(w)
	if spot!=Vector2.INF:w.pickups.append({"id":id,"kind":"berry","x":spot.x,"y":spot.y})

## Profile keys carried from the previous save into every new save.
static func merge_profile(saved: Dictionary,w,data: Dictionary) -> void:
	for pair in [["medals",w.run_medals],["berries",w.run_berries]]:
		var merged: Dictionary=Dictionary(saved.get(pair[0],{})).duplicate()
		for id in pair[1]:merged[id]=true
		data[pair[0]]=merged
	var sections: Dictionary=Dictionary(saved.get("sections",{})).duplicate()
	for id in w.discovered:
		if str(id).begins_with("map:section:"):sections[str(id).trim_prefix("map:section:")]=true
	data.sections=sections
	var daily: Dictionary=Dictionary(saved.get("daily_best",{})).duplicate()
	if str(w.daily)!="" and w.completed:daily[w.daily]=maxi(int(daily.get(w.daily,0)),int(w.score))
	var keys: Array=daily.keys();keys.sort()
	while keys.size()>DAILY_KEEP:daily.erase(keys.pop_front())
	data.daily_best=daily

static func medal_total() -> int:
	return MEDAL_SECTIONS.size()*2+KEEPER_SECTIONS.size()

static func completion(profile: Dictionary) -> Dictionary:
	var sections: int=Dictionary(profile.get("sections",{})).keys().filter(func(s):return AionCampaignWorld.STAGES.has(s)).size()
	var medals: int=Dictionary(profile.get("medals",{})).size()
	var berries: int=Dictionary(profile.get("berries",{})).size()
	var total: int=AionCampaignWorld.STAGES.size()+medal_total()+BERRY_SECTIONS.size()
	return {"percent":floori(100.*float(sections+medals+berries)/float(maxi(1,total))),"medals":medals,"medal_total":medal_total(),"berries":berries,"berry_total":BERRY_SECTIONS.size()}
