## 0.89 review fixes: leaving practice after a failed save never turns into a
## fake mission pause, the practice retry really writes again, a rope cut is
## never cancelled by a held jump, charge heroes get coyote time, an old save
## lands clear of foes, timed traps keep clear of pit edges, and the campaign
## text size follows the main-menu steps.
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
	for hero in ["rabbit","eren","frog"]:
		var b:=AionCampaignWorld.new();b.prewarm_art=false;b.begin(hero);b.load_section("shore");b.state="playing"
		var n: Dictionary={}
		for k in b.npcs:
			if not bool(k.freed) and str(k.get("secret",""))=="" and str(k.get("cage",""))=="":n=k;break
		b.enemies.clear();b.hazards.clear()
		b.player=Vector2(float(n.x)-20.,b.floor_at(float(n.x)-20.));b.velocity=Vector2.ZERO;b.facing=1;b.aim_direction=Vector2.RIGHT;b.invulnerable=99.
		b.step(1./60.);b.jump_press();b.step(1./60.);b.attack_press();b.step(1./60.);b.jump_release()
		for i in 42:b.step(1./60.)
		b.attack_release()
		check(bool(n.freed),"%s frees a keeper while letting go of a held jump" % hero)
		var c:=AionCampaignWorld.new();c.prewarm_art=false;c.begin(hero);c.load_section("water");c.state="playing"
		var pit: Vector2=c.pits[0]
		c.player=Vector2(pit.x+6.,-6.);c.velocity=Vector2(300.,50.);c.jumps=0;c.coyote_timer=.06
		check(not c.grounded(),"%s is airborne just off the ledge" % hero)
		c.jump_press()
		check(c.velocity.y<-800.,"%s leaps from a late press just off a ledge" % hero)
	var w:=AionCampaignWorld.new();w.prewarm_art=false;w.begin("aion");w.run_seed=3;w.load_section("relay");w.state="playing"
	w.rally=CampaignRecovery.capture(w,6500.)
	var d:=w.snapshot(false);d.schema=3
	var r:=AionCampaignWorld.new();r.prewarm_art=false
	check(r.restore(JSON.parse_string(JSON.stringify(d))),"an old relay save restores")
	var near:=0
	for e in r.enemies:
		if not bool(e.mini) and str(e.kind)!=CampaignHive.KIND and absf(float(e.x)-r.player.x)<220.:near+=1
	check(near==0,"an old save lands the hero clear of foes")
	var close:=0
	for seed in range(1,61):
		var t:=AionCampaignWorld.new();t.prewarm_art=false;t.begin("aion");t.run_seed=seed;t.load_section("terrace")
		for h in t.hazards:
			if not CampaignGround.has_floor(t.floor_at(float(h.x))):continue
			for p in t.pits:
				if float(h.x)>p.x-89. and float(h.x)<p.y+89.:close+=1
	check(close==0,"terrace traps on solid ground keep clear of pit edges")

func ck() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("user://campaign.json"))

func _process(_delta: float) -> bool:
	frame+=1
	if frame==3:
		g.audio_enabled=false
		g.options.text_scale=1.25
		var sizes:=[]
		for i in 3:
			CampaignMenus.settings_change(g,"text");sizes.append(g.options.text_scale)
		check(sizes==[1.5,2.,1.],"campaign text size steps like the main menu")
		g.options.text_scale=1.
		g.world.load_section("relay");g.world.score=1234;g.run_live=true
		g.save_checkpoint()
		g.queue_free()
	if frame==6:
		g=AionCampaignGame.new();root.add_child(g)
	if frame==8:
		g.audio_enabled=false
		CampaignPractice.start(g,"relay")
		DirAccess.make_dir_recursive_absolute("user://campaign.tmp")
		for p in g.world.pickups:
			if str(p.kind)=="berry":g.world.collect(p)
		g.toggle_pause()
		check(not g.save_ok,"the practice profile write fails while storage is blocked")
		DirAccess.remove_absolute("user://campaign.tmp")
		CampaignPractice.save_profile(g)
		check(g.save_ok and ck().get("berries",{}).has("relay:berry"),"the practice retry writes the berry once storage works")
		DirAccess.make_dir_recursive_absolute("user://campaign.tmp")
		g.save_ok=false
		CampaignPractice.leave(g)
		check(g.leaving_scene and g.menu_kind=="briefing","leaving practice after a failed save goes to the main menu")
		DirAccess.remove_absolute("user://campaign.tmp")
		check(str(ck().get("checkpoint",""))=="relay" and float(ck().get("score",0))==1234.,"the saved mission is untouched")
		print("campaign review4 fixes: %d checks, %d failures" % [checks,failures])
		quit(1 if failures>0 else 0)
	return false
