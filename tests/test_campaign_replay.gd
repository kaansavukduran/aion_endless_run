## 0.73.0: reasons to replay Mission 1 without any difficulty or balance
## change: the daily streak, the shared result line and visual styles earned
## from lifetime totals.
extends SceneTree

const MIN_TEXT_PX := 16.
const MIN_TARGET_PX := 44.
const NEW_KEYS := ["streak_days","share","share_copied","share_opened","share_score","share_medals","share_berries","style","style_title","style_note","style_selected","style_unlocked","style_lantern","style_berry_ink","style_leaf_ink","style_berry_trail","style_frost_arc","style_royal","style_beacon","style_part_default","style_part_chain","style_part_arc","style_part_trail","style_need_berries","style_need_medals","style_need_rank_s","style_need_complete"]

var checks:=0
var failures:=0
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: "+label)
func _initialize() -> void:call_deferred("run")

func days(keys: Array) -> Dictionary:
	var best:={}
	for key in keys:best[key]=100
	return best

func span(first: String,count: int) -> Array:
	var start:=CampaignProgress.day_number(first)
	var keys:=[]
	for i in count:keys.append(CampaignProgress.key_for_day(start+i))
	return keys

## Plays `keys` as completed daily routes through the real save merge.
func play_days(keys: Array,profile: Dictionary={}) -> Dictionary:
	var w:=AionCampaignWorld.new();w.prewarm_art=false;w.begin("aion",false,str(keys[0]));w.completed=true;w.score=500
	for key in keys:
		w.daily=str(key)
		var data:={}
		CampaignProgress.merge_profile(profile,w,data)
		profile=data
	return profile

func records(count: int,prefix: String) -> Dictionary:
	var out:={}
	for i in count:out["%s%d"%[prefix,i]]=true
	return out

func s_world() -> AionCampaignWorld:
	var r:=AionCampaignWorld.new();r.prewarm_art=false;r.begin("aion");r.run_seed=11;r.load_section("shore")
	r.rescued=["a","b","c","d","e","f","g"];r.rescue_life_start=0;r.losses=0;r.continues_used=0;r.best_chain=6
	r.discovered={"shore:hidden_room":true,"water:hidden_room":true};r.completed=true
	return r

func check_streaks() -> void:
	check(CampaignProgress.day_number("2028-02-29")>0,"A leap day is a real date")
	check(CampaignProgress.day_number("2027-02-29")==-1,"Feb 29 in a common year is rejected")
	for bad in ["2026-13-01","2026-12-32","26-12-01","2026-1-05","abcd-ef-gh","",  "2026-12-05x"]:
		check(CampaignProgress.day_number(bad)==-1,"Malformed day key is rejected: '%s'"%bad)
	check(CampaignProgress.day_number("2026-03-01")-CampaignProgress.day_number("2026-02-28")==1,"Feb 28 to Mar 1 is one day in 2026")
	check(CampaignProgress.day_number("2028-03-01")-CampaignProgress.day_number("2028-02-28")==2,"Feb 28 to Mar 1 is two days in 2028")
	check(CampaignProgress.day_number("2027-01-01")-CampaignProgress.day_number("2026-12-31")==1,"New Year's Eve to New Year's Day is one day")
	check(CampaignProgress.key_for_day(CampaignProgress.day_number("2026-01-31")+1)=="2026-02-01","Day arithmetic crosses a month end")
	# Today or yesterday keeps a streak alive; two days without a route ends it.
	var best:=days(["2026-12-03","2026-12-04"])
	check(CampaignProgress.streak({"daily_best":best},"2026-12-04")==2,"Streak ending today counts")
	check(CampaignProgress.streak({"daily_best":best},"2026-12-05")==2,"Streak ending yesterday is still alive before today's run")
	check(CampaignProgress.streak({"daily_best":best},"2026-12-06")==0,"A missed day ends the streak")
	check(CampaignProgress.streak({"daily_best":days(["2026-12-01","2026-12-03","2026-12-04"])},"2026-12-04")==2,"A gap splits the streak")
	check(CampaignProgress.streak({},"2026-12-04")==0 and CampaignProgress.streak({"daily_best":best},"not-a-date")==0,"No routes or no valid date gives no streak")
	# The record advances once per day, resets after a gap and ignores older days.
	var rec:=CampaignProgress.advance_streak({},days(["2026-12-03","2026-12-04"]),"2026-12-05")
	check(rec=={"last":"2026-12-05","count":3},"A first record continues the kept daily bests: "+str(rec))
	check(CampaignProgress.advance_streak(rec,{},"2026-12-05")==rec,"The same day twice counts once")
	check(int(CampaignProgress.advance_streak(rec,{},"2026-12-06").count)==4,"The next day extends the record")
	check(int(CampaignProgress.advance_streak(rec,{},"2026-12-08").count)==1,"A gap restarts the record at one")
	check(CampaignProgress.advance_streak(rec,{},"2026-12-01")==rec,"An older day (clock moved back) leaves the record alone")
	check(CampaignProgress.streak({"daily_streak":{"last":"2026-12-09","count":9}},"2026-12-05")==0,"A future-dated record is not shown")
	check(CampaignProgress.streak({"daily_streak":{"last":"bad","count":999},"daily_best":"x"},"2026-12-05")==0,"A malformed record shows no streak")
	check(CampaignProgress.streak({"daily_streak":{"last":"2026-12-04","count":99999999}},"2026-12-05")==CampaignProgress.STREAK_LIMIT,"A stored count is capped")
	# Long streaks outlive the 30-day daily best trim, across months, years and a leap day.
	for start in ["2026-11-20","2028-02-01","2027-12-15"]:
		var keys:=span(start,45)
		var profile:=play_days(keys)
		var last: String=str(keys[-1])
		check(Dictionary(profile.daily_best).size()==CampaignProgress.DAILY_KEEP,"Daily best stays trimmed to %d days from %s"%[CampaignProgress.DAILY_KEEP,start])
		check(CampaignProgress.streak(profile,last)==45,"A 45-day streak from %s counts 45 on its last day (got %d)"%[start,CampaignProgress.streak(profile,last)])
		var next:=CampaignProgress.key_for_day(CampaignProgress.day_number(last)+1)
		check(CampaignProgress.streak(profile,next)==45,"A 45-day streak from %s is alive the next day"%start)
		check(CampaignProgress.streak(profile,CampaignProgress.key_for_day(CampaignProgress.day_number(last)+2))==0,"A 45-day streak from %s ends after a missed day"%start)
	var leap:=span("2028-02-27",4)
	check(leap==["2028-02-27","2028-02-28","2028-02-29","2028-03-01"],"Consecutive keys include the leap day: "+str(leap))
	check(CampaignProgress.streak(play_days(leap),"2028-03-01")==4,"A streak runs through the leap day")
	check(CampaignProgress.streak(play_days(["2027-02-28","2027-03-01"]),"2027-03-01")==2,"Feb 28 to Mar 1 is consecutive in a common year")
	check(CampaignProgress.streak(play_days(["2026-12-31","2027-01-01"]),"2027-01-01")==2,"A streak crosses the new year")
	var after_gap:=play_days(span("2026-12-01",3)+span("2026-12-06",2))
	check(CampaignProgress.streak(after_gap,"2026-12-07")==2,"Merging after a gap restarts the streak")
	# A normal or unfinished run never touches the streak.
	var normal:=AionCampaignWorld.new();normal.prewarm_art=false;normal.begin("aion");normal.completed=true
	var kept:={}
	CampaignProgress.merge_profile({"daily_streak":{"last":"2026-12-04","count":7}},normal,kept)
	check(kept.daily_streak=={"last":"2026-12-04","count":7},"A normal clear keeps the streak record unchanged")
	var unfinished:=AionCampaignWorld.new();unfinished.prewarm_art=false;unfinished.begin("aion",false,"2026-12-05")
	var open:={}
	CampaignProgress.merge_profile({},unfinished,open)
	check(not open.has("daily_streak"),"An unfinished daily run does not start a streak")

func check_share(game: AionCampaignGame) -> void:
	var w:=AionCampaignWorld.new();w.prewarm_art=false;w.begin("eren",false,"2026-12-05");w.completed=true;w.state="complete";w.score=4321
	w.run_medals={"shore:clean":true,"quay:chain":true,"quay:clean":true};w.run_berries={"quay:berry":true}
	game.world=w;game.view.world=w
	game.saved={"daily_streak":{"last":"2026-12-05","count":6}}
	var personal: Array=["http","www.","@",OS.get_user_data_dir()]
	for key in ["USER","USERNAME","HOME","LOGNAME","HOSTNAME"]:
		if OS.get_environment(key).length()>2:personal.append(OS.get_environment(key))
	for language in ["tr","en"]:
		game.language=language
		var line:=CampaignShare.line(game,"2026-12-06")
		var expected:=[CampaignShare.game_name(),game.t("daily_route")+" 2026-12-05",game.old("name_eren"),game.t("share_score")%4321,game.t("rank_label")%CampaignRank.grade(w),game.t("streak_days")%6,game.t("share_medals")%3,game.t("share_berries")%1]
		for part in expected:check(line.contains(part),"Share line in %s has '%s': %s"%[language,part,line])
		for secret in personal:check(not line.contains(secret),"Share line in %s carries no personal or network detail"%language)
		check(line.split("\n").size()==1 and line.length()<200,"Share line in %s is one short line (%d chars)"%[language,line.length()])
	check(CampaignShare.line(game,"2026-12-05").begins_with("Aion Endless Run · Route of the Day 2026-12-05"),"Share line starts with the game and the route date")
	check(CampaignShare.line(game,"2026-12-09").find(game.t("streak_days")%6)==-1,"An ended streak is left out of the share line")
	var plain:=AionCampaignWorld.new();plain.prewarm_art=false;plain.begin("aion");plain.completed=true;plain.score=900
	game.world=plain;game.saved={}
	var normal:=CampaignShare.line(game,"2026-12-05")
	check(not normal.contains(game.t("daily_route")) and not normal.contains("2026"),"A normal run shares no route date: "+normal)
	check(CampaignShare.game_name()==str(ProjectSettings.get_setting("application/config/name")),"The game name comes from the project")
	game.language="tr"

func check_unlocks() -> void:
	var thresholds:={"berry_ink":["berries",3],"berry_trail":["berries",8],"leaf_ink":["medals",10],"frost_arc":["medals",20]}
	for id in thresholds:
		var key: String=thresholds[id][0];var goal: int=thresholds[id][1]
		check(not CampaignCosmetics.unlocked({key:records(goal-1,"x")},id),"%s stays locked at %d %s"%[id,goal-1,key])
		check(CampaignCosmetics.unlocked({key:records(goal,"x")},id),"%s unlocks at %d %s"%[id,goal,key])
	check(CampaignCosmetics.unlocked({},"lantern"),"The classic style is always available")
	check(not CampaignCosmetics.unlocked({"rank_s":false},"royal") and CampaignCosmetics.unlocked({"rank_s":true},"royal"),"Royal needs an S clear")
	var all:={"sections":{},"medals":{},"berries":{}}
	for s in AionCampaignWorld.STAGES:all.sections[s]=true
	for s in CampaignProgress.MEDAL_SECTIONS:
		for medal in CampaignProgress.offered(s):all.medals[s+":"+medal]=true
	var almost:=all.duplicate(true)
	for s in CampaignProgress.BERRY_SECTIONS:all.berries[s+":berry"]=true
	for s in CampaignProgress.BERRY_SECTIONS.slice(1):almost.berries[s+":berry"]=true
	check(CampaignCosmetics.unlocked(all,"beacon") and not CampaignCosmetics.unlocked(almost,"beacon"),"Beacon light needs 100% completion")
	check(CampaignCosmetics.ITEMS.size()==7 and CampaignCosmetics.ids()[0]==CampaignCosmetics.DEFAULT,"Six earned styles follow the classic one")
	check(not CampaignCosmetics.unlocked({"medals":"bad","berries":[1,2,3]},"berry_ink"),"Malformed records unlock nothing")
	# The profile records an S clear, and only an S clear.
	var data:={}
	CampaignProgress.merge_profile({},s_world(),data)
	check(bool(data.get("rank_s",false)),"An S clear is recorded in the profile")
	var c:=s_world();c.losses=7;c.continues_used=2;c.best_chain=0;c.rescued=[];c.discovered={}
	var plain:={}
	CampaignProgress.merge_profile({},c,plain)
	check(not plain.has("rank_s"),"A C clear records no S")
	var carried:={}
	CampaignProgress.merge_profile({"rank_s":true},c,carried)
	check(bool(carried.get("rank_s",false)),"An earlier S clear is kept")
	# Fallback on restore: unknown, locked or malformed choices use the default.
	var profile:={"berries":records(3,"b")}
	check(CampaignCosmetics.resolve(profile,"berry_ink")=="berry_ink","An earned style is kept")
	check(CampaignCosmetics.resolve(profile,"frost_arc")=="lantern","A locked style falls back to classic")
	check(CampaignCosmetics.resolve(profile,"golden_cannon")=="lantern","An unknown style falls back to classic")
	check(CampaignCosmetics.resolve(profile,42)=="lantern" and CampaignCosmetics.resolve(profile,null)=="lantern","A non-text style falls back to classic")
	check(CampaignCosmetics.fresh(profile)==["berry_ink"] and CampaignCosmetics.fresh({"berries":records(3,"b"),"cosmetics_seen":["berry_ink"]}).is_empty(),"Only unannounced styles are fresh")

## A scripted fight replayed with every style gives the same score, rank and world.
func check_identical(game: AionCampaignGame) -> void:
	var results:={}
	game.options.reduced_motion=false;game.motion_enabled=true
	for id in [""]+CampaignCosmetics.ids():
		var w:=AionCampaignWorld.new();w.prewarm_art=false;w.begin("rabbit");w.run_seed=11;w.load_section("shore");w.invulnerable=999.
		if id!="":
			game.cosmetic=id;game.world=w;game.view.world=w;game.menu_kind="";game.fade=-1.;game.build_ui()
		var targets: Array=w.enemies.filter(func(e):return not bool(e.mini)).slice(0,4)
		w.boost_held=true;w.velocity.x=300.
		for i in targets.size():
			w.damage_enemy(targets[i],99)
			for f in 8:
				w.step(1./60.)
				if id!="":game.view.queue_redraw();await process_frame
		var snap:=w.snapshot();snap.erase("saved_at")
		results[id]=[w.score,w.best_chain,CampaignRank.grade(w),CampaignRank.total(w),JSON.stringify(snap)]
	var reference: Array=results[""]
	check(int(reference[0])>0 and int(reference[1])>=2,"The scripted fight scores with a chain: "+str(reference.slice(0,4)))
	for id in CampaignCosmetics.ids():
		check(results[id].slice(0,4)==reference.slice(0,4),"Style %s keeps score, chain and rank identical: %s"%[id,str(results[id].slice(0,4))])
		check(results[id][4]==reference[4],"Style %s leaves the saved world identical"%id)
	# Sparkles are presentation only and follow reduced motion.
	var s:=AionCampaignWorld.new();s.prewarm_art=false;s.begin("aion");s.load_section("shore")
	s.player=Vector2(900.,s.floor_at(900.));s.velocity=Vector2(360.,0.);s.boost_held=true;s.state="playing"
	game.world=s;game.view.world=s
	game.cosmetic="berry_trail";check(game.view.sprint_sparkles().size()==4,"Berry sparks trail a sprint")
	game.options.reduced_motion=true;check(game.view.sprint_sparkles().is_empty(),"Reduced motion hides the sparkle trail")
	game.options.reduced_motion=false;game.cosmetic="leaf_ink";check(game.view.sprint_sparkles().is_empty(),"Styles without a trail draw no sparks")
	game.cosmetic="berry_trail";s.boost_held=false;check(game.view.sprint_sparkles().is_empty(),"Walking without sprint draws no sparks")
	game.cosmetic="lantern"
	check(game.view.chain_inks()==AionCampaignView.CHAIN_INK,"The classic style keeps the original chain inks")
	game.cosmetic="berry_ink"
	var inks: Array=game.view.chain_inks()
	check(inks.size()==5 and inks.all(func(c):return c.get_luminance()>.55),"Style chain inks stay light for contrast")
	game.cosmetic="lantern"

func read_save() -> Dictionary:
	var parsed=JSON.parse_string(FileAccess.get_file_as_string("user://campaign.json"))
	return parsed if parsed is Dictionary else {}

func check_save(game: AionCampaignGame) -> void:
	var w:=AionCampaignWorld.new();w.prewarm_art=false;w.begin("aion",false,"2026-12-05");w.completed=true;w.state="complete";w.score=777
	game.world=w;game.view.world=w;game.menu_kind="complete"
	game.saved={"medals":records(12,"m"),"berries":records(3,"b"),"cosmetic":"leaf_ink","cosmetics_seen":["berry_ink"],"daily_streak":{"last":"2026-12-04","count":40}}
	game.save_checkpoint()
	var disk:=read_save()
	check(game.save_ok and disk.get("cosmetic")=="leaf_ink" and disk.get("cosmetics_seen")==["berry_ink"],"Style choice and announced styles survive a checkpoint save")
	check(str(Dictionary(disk.get("daily_streak",{})).get("last",""))=="2026-12-05" and int(Dictionary(disk.get("daily_streak",{})).get("count",0))==41,"A completed daily run extends a 40-day streak on save: "+str(disk.get("daily_streak")))
	var fresh:=AionCampaignGame.new();fresh.load_checkpoint()
	check(fresh.saved.get("cosmetic")=="leaf_ink" and fresh.cosmetic=="leaf_ink","Loading restores an earned style")
	fresh.free()
	# Choosing persists without touching the mission state in the save.
	CampaignCosmetics.choose(game,"berry_ink")
	disk=read_save()
	check(game.cosmetic=="berry_ink" and disk.get("cosmetic")=="berry_ink" and int(disk.get("score",0))==777,"Choosing a style writes it into the existing save")
	CampaignCosmetics.choose(game,"frost_arc")
	check(game.cosmetic=="berry_ink" and read_save().get("cosmetic")=="berry_ink","A locked style cannot be chosen")
	# A tampered save with a locked or unknown style loads as classic.
	for tampered in ["frost_arc","golden_cannon"]:
		disk.cosmetic=tampered
		var file:=FileAccess.open("user://campaign.json",FileAccess.WRITE);file.store_string(JSON.stringify(disk));file.close()
		var loaded:=AionCampaignGame.new();loaded.load_checkpoint()
		check(not loaded.saved.is_empty() and loaded.cosmetic=="lantern","A saved '%s' style falls back to classic on load"%tampered)
		loaded.free()
	# Unlock notice shows once.
	game.saved={"medals":records(12,"m"),"berries":records(3,"b")}
	game.style_news=[];game.menu_kind="briefing";game.build_ui();await process_frame
	var notice: Label=game.find_child("CampaignStyleUnlocked",true,false)
	check(notice!=null and notice.text.contains(game.t("style_berry_ink")) and notice.text.contains(game.t("style_leaf_ink")),"Newly earned styles are announced: "+(notice.text if notice else "missing"))
	check(Array(game.saved.get("cosmetics_seen",[])).has("leaf_ink") and Array(read_save().get("cosmetics_seen",[])).has("berry_ink"),"Announced styles are recorded right away")
	game.style_news=[];game.build_ui();await process_frame
	check(game.find_child("CampaignStyleUnlocked",true,false)==null,"The unlock notice does not repeat")

func css_unit(game: AionCampaignGame) -> float:
	return root.get_final_transform().x.x*game.screen_transform.x.x

func check_menu_layout(game: AionCampaignGame,tag: String) -> void:
	await process_frame;await process_frame;await process_frame
	var unit:=css_unit(game)
	var panel: PanelContainer=game.menu
	check(panel!=null and Rect2(0,0,game.view_w,game.view_h).encloses(panel.get_rect().grow(-.5)),"%s panel fits the screen (%s)"%[tag,str(panel.get_rect() if panel else "missing")])
	if panel==null:return
	check(panel.find_children("*","ScrollContainer",true,false).is_empty(),"%s needs no scrollbar"%tag)
	for item in panel.find_children("*","Label",true,false)+panel.find_children("*","Button",true,false):
		if not item.is_visible_in_tree():continue
		var px: float=item.get_theme_font_size("font_size")*unit
		check(px>=MIN_TEXT_PX,"%s text '%s' renders at %.1f px"%[tag,str(item.text).left(24),px])
	for button in panel.find_children("*","Button",true,false):
		if not button.is_visible_in_tree():continue
		check(button.size.y*unit>=MIN_TARGET_PX and button.size.x*unit>=MIN_TARGET_PX,"%s button '%s' is %.0fx%.0f px"%[tag,button.text.left(24),button.size.x*unit,button.size.y*unit])
		check(Rect2(0,0,game.view_w,game.view_h).encloses(button.get_global_rect().grow(-.5)),"%s button '%s' is on screen"%[tag,button.text.left(24)])
		for other in panel.find_children("*","Button",true,false):
			if other!=button and other.is_visible_in_tree():
				check(not button.get_global_rect().grow(-1.).intersects(other.get_global_rect().grow(-1.)),"%s buttons '%s' and '%s' do not overlap"%[tag,button.text.left(16),other.text.left(16)])

func check_phone(game: AionCampaignGame) -> void:
	for shape in [Vector2i(844,390),Vector2i(667,375)]:
		root.size=shape;await process_frame
		game.touch_mode=true;game.resize();await process_frame
		for language in ["tr","en"]:
			game.language=language
			var tag:="%s %s"%[str(shape),language]
			var finished:=AionCampaignWorld.new();finished.prewarm_art=false;finished.begin("aion");finished.completed=true;finished.state="complete"
			var profile:=finished.snapshot()
			profile.merge({"medals":records(12,"m"),"berries":records(4,"b"),"cosmetics_seen":[],"daily_streak":{"last":CampaignProgress.daily_key(),"count":31}},true)
			# Briefing with the unlock notice and a saved report: the longest version.
			game.saved=profile.duplicate(true);game.cosmetic="leaf_ink";game.style_news=[]
			game.world=AionCampaignWorld.new();game.world.prewarm_art=false;game.world.begin("aion");game.view.world=game.world
			game.menu_kind="briefing";game.build_ui()
			await check_menu_layout(game,"Briefing "+tag)
			var daily: Button=game.find_child("CampaignDaily",true,false)
			check(daily!=null and daily.text.contains(game.t("streak_days")%31),"Briefing daily button shows the streak in %s: %s"%[tag,daily.text if daily else "missing"])
			var style: Button=game.find_child("CampaignStyle",true,false)
			check(style!=null and style.text.contains(game.t("style_leaf_ink")),"Briefing names the chosen style in %s"%tag)
			style.pressed.emit();await process_frame
			check(game.menu_kind=="style","The style button opens the style page in %s"%tag)
			await check_menu_layout(game,"Styles "+tag)
			var locked: Button=game.find_child("CampaignStyle_frost_arc",true,false)
			check(locked!=null and locked.disabled and locked.text.contains("12/20"),"A locked style shows its condition in %s: %s"%[tag,locked.text if locked else "missing"])
			var open: Button=game.find_child("CampaignStyle_berry_ink",true,false)
			check(open!=null and not open.disabled,"An earned style can be chosen in %s"%tag)
			check(game.menu_back() and game.menu_kind=="briefing","Back returns from the style page to the briefing in %s"%tag)
			# Results of a daily run with the share action and the streak.
			var w:=AionCampaignWorld.new();w.prewarm_art=false;w.begin("eren",false,CampaignProgress.daily_key());w.load_section("arena")
			w.completed=true;w.state="complete";w.score=12345;w.run_medals={"shore:clean":true};w.run_berries={"quay:berry":true}
			game.world=w;game.view.world=w;game.saved=profile.duplicate(true);game.style_news=[]
			game.menu_kind="complete";game.result_elapsed=2.;game.build_ui()
			await check_menu_layout(game,"Results "+tag)
			var line: Label=game.find_child("CampaignResultDaily",true,false)
			check(line!=null and line.text.contains(game.t("streak_days")%31),"Daily results show the streak in %s"%tag)
			var share: Button=game.find_child("CampaignShare",true,false)
			check(share!=null and share.text==game.t("share"),"Results offer Share in %s"%tag)
			if share:
				share.pressed.emit();await process_frame
				check(share.text==game.t("share_copied") and game.share_last.contains(CampaignShare.game_name()),"Share copies the line and says so in %s: %s"%[tag,share.text])
				if DisplayServer.get_name()!="headless":check(DisplayServer.clipboard_get()==game.share_last,"The clipboard holds the share line")

func check_locales() -> void:
	var data: Dictionary=preload("res://assets/locales/campaign_rhythm.json").data
	check(Array(data.tr.keys())==Array(data.en.keys()),"Turkish and English rhythm keys stay in the same order")
	for key in NEW_KEYS:
		for language in ["tr","en"]:
			check(data[language].has(key) and not str(data[language][key]).is_empty(),"Text exists in %s: %s"%[language,key])
	for id in CampaignCosmetics.ids():
		check(NEW_KEYS.has("style_"+id),"Every style has a name: "+id)

func run() -> void:
	check_streaks()
	check_unlocks()
	check_locales()
	root.size=Vector2i(844,390)
	var game:=AionCampaignGame.new();game.language="tr";root.add_child(game);await process_frame
	game.set_process(false);game.audio_enabled=false
	check_share(game)
	await check_identical(game)
	await check_save(game)
	await check_phone(game)
	game.queue_free();await process_frame
	print("RESULT: %d replay checks, %d failures"%[checks,failures]);quit(1 if failures else 0)
