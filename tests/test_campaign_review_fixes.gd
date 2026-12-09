## 0.88 review fixes: section medals survive a resume, a rejected mission keeps
## the lifetime profile, closing on a briefing menu keeps the saved run, the
## basin current never spoils a started rope cut, the technician stops at the
## pier-house wall, and reduced motion still shows the melee contact pose.
extends SceneTree

var checks:=0
var failures:=0
var g: AionCampaignGame
var frame:=0

func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: "+label)

func _initialize() -> void:
	world_checks()
	root.size=Vector2i(844,390)
	DirAccess.remove_absolute("user://campaign.json")
	g=AionCampaignGame.new();g.launch_on_ready=true;root.add_child(g)

func world_checks() -> void:
	var w:=AionCampaignWorld.new();w.prewarm_art=false;w.begin("aion");w.load_section("quay");w.state="playing"
	w.losses=1;w.section_losses_start=0;w.section_best_chain=5;w.best_chain=5
	var r:=AionCampaignWorld.new();r.prewarm_art=false
	check(r.restore(JSON.parse_string(JSON.stringify(w.snapshot()))),"quay snapshot restores")
	r.state="travel";r.travel_target="fork_one";r.finish_travel()
	check(r.run_medals.has("quay:chain") and not r.run_medals.has("quay:clean"),"section medals after a resume match the play")
	for hero in ["sheep","rabbit","frog"]:
		var b:=AionCampaignWorld.new();b.prewarm_art=false;b.begin(hero);b.load_section("water")
		var n: Dictionary={}
		for k in b.npcs:
			if k.id=="water:keeper:3":n=k
		b.enemies.clear();b.hazards.clear()
		b.player=Vector2(float(n.x)-20.,b.floor_at(float(n.x)-20.));b.velocity=Vector2.ZERO;b.facing=1;b.aim_direction=Vector2.RIGHT;b.invulnerable=99.
		b.step(1./60.);b.attack_press()
		for i in 42:b.step(1./60.)
		b.attack_release()
		check(bool(n.freed),"%s frees the basin keeper despite the current" % hero)
	var t:=AionCampaignWorld.new();t.prewarm_art=false;t.begin("aion");t.load_section("fork_one")
	var tech: Dictionary={}
	for k in t.npcs:
		if str(k.id).begins_with("fork_one:technician"):tech=k
	if not tech.is_empty():
		tech.freed=true;t.invulnerable=99.
		var lowest:=INF
		for i in 480:
			t.step(1./60.);lowest=minf(lowest,float(tech.x))
		check(not CampaignRoutes.solid_at(t,Vector2(lowest,float(tech.y)-60.)),"the technician never walks into the pier-house wall")
	var m:=AionCampaignWorld.new();m.prewarm_art=false;m.begin("aion");m.load_section("shore");m.pose_motion_enabled=false
	m.melee_time=.14
	var spec: Dictionary=M1CombatArt.body_spec(m)
	check(str(spec.get("action",""))=="melee" and int(spec.frame)==3,"reduced motion shows the melee contact pose")

func ck() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("user://campaign.json"))

func _process(_delta: float) -> bool:
	frame+=1
	if frame==3:
		g.audio_enabled=false
		g.world.load_section("quay");g.world.score=900;g.world.kills=12;g.save_checkpoint()
		g.queue_free()
	if frame==6:g=AionCampaignGame.new();root.add_child(g)
	if frame==9:
		g.audio_enabled=false
		g.menu_kind="style";g.build_ui()
		g.quit_on_close=false
		g._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
		var d:=ck()
		check(str(d.checkpoint)=="quay" and int(d.score)==900,"closing from a briefing menu keeps the saved run")
		g.queue_free()
	if frame==12:
		var w:=AionCampaignWorld.new();w.begin("aion");w.load_section("quay");w.state="playing"
		var d:=w.snapshot()
		d.best_score=48000;d.medals={"shore:clean":true};d.berries={"shore:berry":true};d.rank_s=true
		d.sections={"shore":true,"quay":true};d.daily_streak={"last":"2026-12-08","count":5}
		d.encounter_sha="0000"
		var f:=FileAccess.open("user://campaign.json",FileAccess.WRITE);f.store_string(JSON.stringify(d));f.close()
		g=AionCampaignGame.new();root.add_child(g)
	if frame==15:
		g.audio_enabled=false
		check(g.checkpoint_invalid and not g.saved_can_resume(),"a rejected mission is not offered for resume")
		g.request_restart()
	if frame==18:
		var d:=ck()
		check(int(d.get("best_score",0))==48000 and Dictionary(d.get("medals",{})).has("shore:clean") and bool(d.get("rank_s",false)),"a rejected mission keeps the lifetime profile")
		print("RESULT: %d review fix checks, %d failures" % [checks,failures])
		quit(1 if failures>0 else 0)
	return false
