## 0.67.0: visible chain feel (badge, rising chime, tiered pop-ups) without any
## scoring change, and the S/A/B/C result rank with its advice and breakdown.
extends SceneTree
var checks:=0
var failures:=0
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: "+label)
func _initialize() -> void:call_deferred("run")
func run_world() -> AionCampaignWorld:
	var w:=AionCampaignWorld.new();w.prewarm_art=false;w.begin("aion");w.run_seed=11;w.load_section("shore");w.invulnerable=999.
	return w
func run() -> void:
	# Chain feel: the score rule is unchanged and every step from two up chimes.
	var w:=run_world()
	var targets: Array=w.enemies.filter(func(e):return not bool(e.mini)).slice(0,4)
	w.pending_events.clear()
	for i in 3:w.damage_enemy(targets[i],99)
	var chimes: Array=w.pending_events.filter(func(e):return str(e).begins_with("chain:"))
	check(w.chain==3 and w.score==375,"Three quick defeats keep the documented 375 points")
	check(chimes==["chain:2","chain:3"],"Chain steps two and three each send a chime event: "+str(chimes))
	check(is_equal_approx(w.chain_pulse,CampaignStyle.PULSE_SECONDS),"A chain step starts the badge pulse")
	CampaignStyle.step(w,1.);check(w.chain_pulse==0. and w.chain==3,"The pulse fades while the chain window stays open")
	CampaignStyle.step(w,CampaignStyle.CHAIN_WINDOW);check(w.chain==0,"The chain ends when its window runs out")
	w.chain=20;w.chain_time=1.;w.pending_events.clear();w.damage_enemy(targets[3],99)
	check(w.pending_events.has("chain:%d"%(CampaignStyle.CHIME_STEPS+1)),"Very long chains keep the highest chime")
	check(not w.snapshot().has("chain_pulse"),"The pulse is presentation only and is not saved")
	# Rank: C is the floor for a clear, each part is capped and advice names the gap.
	var r:=run_world()
	r.losses=7;r.continues_used=2;r.best_chain=0
	check(CampaignRank.grade(r)=="C" and CampaignRank.total(r)==0,"A clear with no goals still earns C")
	r.rescued=["a","b","c","d","e","f","g"];r.rescue_life_start=0;r.losses=0;r.continues_used=0;r.best_chain=6
	r.discovered={"shore:hidden_room":true,"water:hidden_room":true}
	check(CampaignRank.total(r)==100 and CampaignRank.grade(r)=="S","Every goal met gives 100 points and S")
	check(CampaignRank.advice(r).is_empty(),"An S rank asks for nothing more")
	check(CampaignRank.part_points(r,"rescue")==35,"Rescue points are capped at their share")
	r.losses=1;check(CampaignRank.total(r)==90 and CampaignRank.grade(r)=="S","One hit still allows S")
	r.losses=3;r.best_chain=2;check(CampaignRank.grade(r)=="A","A few hits and a short chain give A")
	var advice:=CampaignRank.advice(r)
	check(advice.get("grade")=="S" and advice.get("part")=="damage","Advice names the next grade and the largest gap: "+str(advice))
	r.discovered={};r.continues_used=1;r.best_chain=0
	check(CampaignRank.grade(r)=="B","Rescues with a few hits and no extras give B")
	var before:=r.score;CampaignRank.grade(r);check(r.score==before,"Ranking never changes the score")
	# Results screen and details show the rank in both languages.
	root.size=Vector2i(1280,720)
	var game:=AionCampaignGame.new();game.language="tr";root.add_child(game);await process_frame
	game.world=r;r.completed=true;r.state="complete";game.menu_kind="complete";game.build_ui();await process_frame
	var label: Label=game.find_child("CampaignRank",true,false)
	check(label!=null and label.text.begins_with("Rütbe B"),"The result screen shows the rank: "+(label.text if label else "missing"))
	for language in ["tr","en"]:
		game.language=language
		for key in ["rank_label","rank_next","rank_all","rank_breakdown","rank_part_rescue","rank_part_damage","rank_part_secret","rank_part_chain","rank_part_continue","chain_badge"]:
			check(game.t(key)!=key and not game.t(key).is_empty(),"Text exists in %s: %s"%[language,key])
	print("RESULT: %d rank checks, %d failures"%[checks,failures]);quit(1 if failures else 0)
