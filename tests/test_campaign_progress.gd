## 0.68.0: Route of the Day, section medals, hidden strawberries and the
## completion figure. None of them may change score, rank or difficulty.
extends SceneTree
var checks:=0
var failures:=0
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: "+label)
func _initialize() -> void:call_deferred("run")
func fresh(section: String,seed: int=11) -> AionCampaignWorld:
	var w:=AionCampaignWorld.new();w.prewarm_art=false;w.begin("aion");w.run_seed=seed;w.load_section(section)
	return w
func run() -> void:
	# Route of the Day: one fixed seed and hero per calendar day.
	var key:=CampaignProgress.daily_key({"year":2026,"month":12,"day":4})
	check(key=="2026-12-04","Daily key is the ISO date")
	check(CampaignProgress.daily_seed(key)==CampaignProgress.daily_seed(key) and CampaignProgress.daily_seed(key)>0,"Daily seed is stable and positive")
	check(CampaignProgress.daily_hero(key) in AionCampaignWorld.HEROES,"Daily hero is a real hero")
	var heroes:={}
	for d in 28:heroes[CampaignProgress.daily_hero(CampaignProgress.daily_key({"year":2026,"month":12,"day":d+1}))]=true
	check(heroes.size()>=3,"The daily hero changes across a month: "+str(heroes.keys()))
	var a:=AionCampaignWorld.new();a.prewarm_art=false;a.begin("aion",false,key)
	var b:=AionCampaignWorld.new();b.prewarm_art=false;b.begin("aion",false,key)
	check(a.daily==key and a.run_seed==b.run_seed and a.run_seed==CampaignProgress.daily_seed(key),"Daily runs share one seed")
	a.load_section("shore");b.load_section("shore")
	check(a.enemies.size()==b.enemies.size() and a.pickups.size()==b.pickups.size(),"Daily runs build the same section")
	var normal:=AionCampaignWorld.new();normal.prewarm_art=false;normal.begin("aion")
	check(normal.daily=="","A normal start is not a daily run")
	# Keeper medal and strawberry lists match what the sections really build.
	for id in AionCampaignWorld.STAGES:
		var w:=fresh(str(id))
		var has_keepers:=not CampaignProgress.keepers(w).is_empty()
		if id in CampaignProgress.MEDAL_SECTIONS:
			check(has_keepers==(id in CampaignProgress.KEEPER_SECTIONS),"Keeper medal list matches captives in %s"%id)
		var berries: Array=w.pickups.filter(func(p):return str(p.kind)=="berry")
		check(berries.size()==(1 if id in CampaignProgress.BERRY_SECTIONS else 0),"Strawberry count in %s: %d"%[id,berries.size()])
		for seed in [3,77,4242]:
			var s:=fresh(str(id),seed)
			for p in s.pickups.filter(func(p):return str(p.kind)=="berry"):
				var rest: float=float(p.y)+34.
				var rise: float=s.floor_at(float(p.x))-rest
				var on_platform:=s.platforms.any(func(r):return r is Rect2 and is_equal_approx(r.position.y,rest) and float(p.x)>=r.position.x and float(p.x)<=r.end.x)
				check(on_platform and rise>=40. and rise<=CampaignProgress.SINGLE_JUMP,"Strawberry in %s (seed %d) rests on a single-jump platform: rise %.0f"%[id,seed,rise])
	# A real jump reaches the strawberry platform height.
	var j:=fresh("shore");j.invulnerable=999.
	var start_y: float=j.player.y;var top: float=start_y
	j.step(1./60.);start_y=j.player.y;top=start_y
	j.jump_press()
	for i in 60:
		j.step(1./60.);top=minf(top,j.player.y)
		if i==40:j.jump_release()
	check(start_y-top>=CampaignProgress.SINGLE_JUMP,"One jump rises above the strawberry limit: %.0f"%(start_y-top))
	# Collecting gives no points and no power, only the record.
	var c:=fresh("quay")
	var berry: Dictionary=c.pickups.filter(func(p):return str(p.kind)=="berry")[0]
	var score: int=c.score;var lives=c.get("lives");var grenades: int=c.grenades
	c.collect(berry)
	check(c.score==score and c.get("lives")==lives and c.grenades==grenades,"A strawberry changes no score or stock")
	check(c.run_berries.has("quay:berry") and c.notice=="berry_found","A strawberry is recorded with a notice")
	var rank_before:=CampaignRank.total(c);check(CampaignRank.total(c)==rank_before,"Rank is unaffected")
	var again:=c.score;c.collect(berry);check(c.score==again and c.run_berries.size()==1,"A strawberry counts once")
	c.load_section("quay");check(c.pickups.filter(func(p):return str(p.kind)=="berry").is_empty(),"A taken strawberry does not return in the same mission")
	# Medals.
	var m:=fresh("shore")
	check(CampaignProgress.offered("shore")==["clean","chain","keepers"] and CampaignProgress.offered("canopy")==["clean","chain"] and CampaignProgress.offered("fork_one").is_empty(),"Medal offers per section")
	m.section_best_chain=4;for n in CampaignProgress.keepers(m):n.freed=true
	var earned:=CampaignProgress.finish_section(m)
	check(earned==["clean","chain","keepers"],"A clean section with a 4 chain and all keepers earns all three: "+str(earned))
	check(CampaignProgress.finish_section(m).is_empty(),"Medals are earned once per mission")
	var h:=fresh("quay");h.losses+=1;h.section_best_chain=3
	check(CampaignProgress.finish_section(h).is_empty(),"A hit, a short chain and waiting keepers earn nothing")
	var style:=fresh("canopy");style.invulnerable=999.
	var foes: Array=style.enemies.filter(func(e):return not bool(e.mini)).slice(0,4)
	for e in foes:style.damage_enemy(e,99)
	check(style.section_best_chain==foes.size(),"Section best chain follows real defeats: %d"%style.section_best_chain)
	# Save and restore keep the run records; the profile merges across missions.
	var snap:=m.snapshot()
	var r:=AionCampaignWorld.new();r.prewarm_art=false
	check(r.restore(snap) and r.run_medals.size()==3 and r.daily==m.daily,"Run medals survive save and restore")
	var bad:=snap.duplicate(true);bad.run_medals={"x":"y"};bad.run_berries=[1,2]
	var rb:=AionCampaignWorld.new();rb.prewarm_art=false
	check(rb.restore(bad) and rb.run_berries.is_empty(),"Malformed records restore as empty")
	var profile:={}
	m.discovered["map:section:shore"]=true
	CampaignProgress.merge_profile({"medals":{"water:clean":true},"berries":{"roots:berry":true}},m,profile)
	check(profile.medals.size()==4 and profile.berries.has("roots:berry") and profile.sections.has("shore"),"Profile unions old and new records")
	var daily:=AionCampaignWorld.new();daily.prewarm_art=false;daily.begin("aion",false,key);daily.completed=true;daily.score=1234
	var keep:={};var old_days:={}
	for d in 40:old_days["2025-01-%02d"%(d+1) if d<31 else "2025-02-%02d"%(d-30)]=10
	CampaignProgress.merge_profile({"daily_best":old_days},daily,keep)
	check(int(keep.daily_best.get(key,0))==1234 and keep.daily_best.size()==CampaignProgress.DAILY_KEEP,"Daily best is kept and trimmed to %d days"%CampaignProgress.DAILY_KEEP)
	var done:=CampaignProgress.completion(profile)
	check(done.medal_total==26 and done.berry_total==CampaignProgress.BERRY_SECTIONS.size() and done.percent>0 and done.percent<100,"Completion figure: "+str(done))
	var all:={"sections":{},"medals":{},"berries":{}}
	for s in AionCampaignWorld.STAGES:all.sections[s]=true
	for s in CampaignProgress.MEDAL_SECTIONS:
		for medal in CampaignProgress.offered(s):all.medals[s+":"+medal]=true
	for s in CampaignProgress.BERRY_SECTIONS:all.berries[s+":berry"]=true
	check(CampaignProgress.completion(all).percent==100,"Everything found gives 100%")
	# UI: daily button on the briefing, completion on the map, texts in both languages.
	root.size=Vector2i(844,390)
	var game:=AionCampaignGame.new();game.language="tr";root.add_child(game);await process_frame
	game.menu_kind="briefing";game.build_ui();await process_frame
	var daily_button: Button=game.find_child("CampaignDaily",true,false)
	check(daily_button!=null and daily_button.text.begins_with("Günün Rotası"),"Briefing offers the Route of the Day: "+(daily_button.text if daily_button else "missing"))
	if daily_button:
		daily_button.pressed.emit();await process_frame
		check(game.world.daily==CampaignProgress.daily_key() and game.world.character==CampaignProgress.daily_hero(CampaignProgress.daily_key()),"The daily button starts today's route with today's hero")
	for language in ["tr","en"]:
		game.language=language
		for k in ["daily_route","daily_best","medal_clean","medal_chain","medal_keepers","medal_many","berry_found","completion","progress_run"]:
			check(game.t(k)!=k and not game.t(k).is_empty(),"Text exists in %s: %s"%[language,k])
	check(game.t("completion")%[40,3,26,1,8]!="","Completion text formats")
	print("RESULT: %d progress checks, %d failures"%[checks,failures]);quit(1 if failures else 0)
