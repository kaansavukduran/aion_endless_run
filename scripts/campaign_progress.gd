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
## Upper bound for a stored streak (a malformed save cannot show more).
const STREAK_LIMIT := 36500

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
	var record: Dictionary=saved.get("daily_streak",{}) if saved.get("daily_streak",{}) is Dictionary else {}
	if str(w.daily)!="" and w.completed:record=advance_streak(record,daily,str(w.daily))
	if not record.is_empty():data.daily_streak=record
	var keys: Array=daily.keys();keys.sort()
	while keys.size()>DAILY_KEEP:daily.erase(keys.pop_front())
	data.daily_best=daily
	# 0.73.0 profile keys: an S clear unlocks a style; the chosen style and the
	# styles already announced are carried unchanged (validated on load).
	if bool(saved.get("rank_s",false)) or (w.completed and CampaignRank.grade(w)=="S"):data.rank_s=true
	if saved.has("cosmetic"):data.cosmetic=str(saved.cosmetic)
	if saved.get("cosmetics_seen",[]) is Array:data.cosmetics_seen=Array(saved.get("cosmetics_seen",[])).map(func(id):return str(id))

## Day count since 1970-01-01 for an ISO date key, or -1 when it is not a real
## calendar date. Pure: the caller supplies every date.
static func day_number(key: String) -> int:
	var parts:=key.split("-")
	if parts.size()!=3 or parts[0].length()!=4 or parts[1].length()!=2 or parts[2].length()!=2:return -1
	for part in parts:
		if not part.is_valid_int() or part.begins_with("-") or part.begins_with("+"):return -1
	var year:=int(parts[0]);var month:=int(parts[1]);var day:=int(parts[2])
	var leap:=year%4==0 and (year%100!=0 or year%400==0)
	var month_days:=[31,29 if leap else 28,31,30,31,30,31,31,30,31,30,31]
	if year<1970 or month<1 or month>12 or day<1 or day>int(month_days[month-1]):return -1
	var unix:=Time.get_unix_time_from_datetime_dict({"year":year,"month":month,"day":day,"hour":12,"minute":0,"second":0})
	if daily_key(Time.get_date_dict_from_unix_time(unix))!=key:return -1
	return floori(unix/86400.)

static func key_for_day(day: int) -> String:
	return daily_key(Time.get_date_dict_from_unix_time(day*86400+43200))

## Consecutive kept daily bests ending on `last` (saves made before 0.73.0).
static func run_from_best(best: Dictionary,last: int) -> int:
	var count:=0
	while count<=DAILY_KEEP and best.has(key_for_day(last-count)):count+=1
	return count

## The streak record after the daily route `key` is completed. It holds only
## the last completed day and the run length, so the 30-day trim of daily_best
## cannot shorten a longer streak.
static func advance_streak(record: Dictionary,best: Dictionary,key: String) -> Dictionary:
	var day:=day_number(key)
	if day<0:return record
	var last:=day_number(str(record.get("last","")))
	var count:=clampi(int(record.get("count",0)),0,STREAK_LIMIT)
	if last<0 or count<=0:return {"last":key,"count":1+run_from_best(best,day-1)}
	if day<=last:return record
	return {"last":key,"count":mini(count+1,STREAK_LIMIT) if day==last+1 else 1}

## Days in a row with a completed Route of the Day, ending today or yesterday,
## so the streak is still shown before today's run is played.
static func streak(profile: Dictionary,today: String) -> int:
	var now:=day_number(today)
	if now<0:return 0
	var count:=0
	var record=profile.get("daily_streak",{})
	if record is Dictionary:
		var last:=day_number(str(record.get("last","")))
		if last==now or last==now-1:count=clampi(int(record.get("count",0)),0,STREAK_LIMIT)
	var best=profile.get("daily_best",{})
	if best is Dictionary:count=maxi(count,maxi(run_from_best(best,now),run_from_best(best,now-1)))
	return count

static func medal_total() -> int:
	return MEDAL_SECTIONS.size()*2+KEEPER_SECTIONS.size()

static func completion(profile: Dictionary) -> Dictionary:
	var sections: int=Dictionary(profile.get("sections",{})).keys().filter(func(s):return AionCampaignWorld.STAGES.has(s)).size()
	var medals: int=Dictionary(profile.get("medals",{})).size()
	var berries: int=Dictionary(profile.get("berries",{})).size()
	var total: int=AionCampaignWorld.STAGES.size()+medal_total()+BERRY_SECTIONS.size()
	return {"percent":floori(100.*float(sections+medals+berries)/float(maxi(1,total))),"medals":medals,"medal_total":medal_total(),"berries":berries,"berry_total":BERRY_SECTIONS.size()}
