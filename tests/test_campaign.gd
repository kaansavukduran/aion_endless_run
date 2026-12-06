extends SceneTree
var checks:=0
var failures:=0
const World=preload("res://scripts/campaign_world.gd")

func check(ok: bool,message: String) -> void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL "+message)
func fresh(hero: String="aion") -> AionCampaignWorld:
	var w:=World.new();w.begin(hero);w.run_seed=7719;w.state="playing";w.enemies.clear();w.gates.clear();return w
func tick(w: AionCampaignWorld,seconds: float) -> void:
	for i in ceili(seconds*120.):w.step(1./120.)
func gap_fruit_reachable(source: AionCampaignWorld,item: Dictionary) -> bool:
	# Geometry/pickup fixture only. Authored jump arcs can place fruit above a
	# gap without a platform directly underneath the fruit. Require a real
	# supported start and actual physics collection, rather than a relaxed
	# vertical-distance constant. This does not claim a full combat playthrough.
	for support in source.platforms:
		if support.position.y<=float(item.y) or support.position.y-float(item.y)>200.:continue
		if float(item.x)<support.position.x-100. or float(item.x)>support.end.x+100.:continue
		var probe:=fresh();probe.run_seed=source.run_seed;probe.load_section(source.section)
		probe.enemies.clear();probe.gates.clear();probe.hazards.clear();probe.objects.clear()
		var start_x:=clampf(float(item.x)-75.,support.position.x+5.,support.end.x-5.)
		probe.player=Vector2(start_x,support.position.y);probe.velocity=Vector2.ZERO
		if not probe.grounded():continue
		probe.move_axis=Vector2.RIGHT if start_x<float(item.x) else Vector2.LEFT
		probe.jump_press();probe.jump_release()
		for frame in 90:
			probe.step(1./60.)
			if probe.taken.has(str(item.id)):return true
	return false
func _initialize() -> void:call_deferred("run")

func run() -> void:
	var w:=fresh()
	w.time=90.;w.walk_distance=900.;w.begin("aion");w.state="playing";w.enemies.clear();w.gates.clear();check(w.time==0. and w.walk_distance==0.,"New mission resets its own clock and locomotion phase")
	var start:=w.player
	tick(w,1.)
	check(w.player.is_equal_approx(start),"No automatic running or horizontal animation compensation")
	w.move_axis.x=1.;tick(w,.5);check(w.player.x>start.x+100.,"Player moves right through physics")
	w.move_axis.x=-1.;w.steer_aim(Vector2.LEFT,0.);tick(w,.25);check(w.facing==-1 and w.player.x<start.x+90.,"Player moves/faces left")
	w.move_axis=Vector2.ZERO;w.jump_press();tick(w,.12);w.jump_release();w.jump_press()
	check(w.jumps==2 and w.velocity.y<0.,"Aion retains second airborne jump")
	w.jump_release();w.jump_press();check(w.jumps==3 and w.velocity.y<0.,"Aion can jump a third time in Mission 1")
	w.jump_release();w.jump_press();check(w.jumps==3,"The fourth press grants no jump")
	var charged_peaks: Array=[]
	for hero in ["rabbit","eren","frog"]:
		var short:=fresh(hero);short.move_axis=Vector2.RIGHT;short.jump_press();tick(short,.05)
		check(short.grounded() and not short.charging and short.velocity.x>230.,hero+" a tap holds the normal movement and pose before release")
		short.jump_release();var low:=short.velocity.y
		check(low<0. and short.jumps==1,hero+" launches immediately on a short release")
		var poised:=fresh(hero);poised.jump_press();tick(poised,.99)
		check(not poised.charging,hero+" stands until a full second of continuous input")
		poised.step(1./120.)
		check(poised.charging and poised.grounded(),hero+" enters the authored charging pose at one second")
		var peaks:=[]
		for hold in [.9,1.25,1.73]:
			var charged:=fresh(hero);charged.jump_press();tick(charged,hold);charged.jump_release();var peak:=0.
			for step in 220:charged.step(.01);peak=minf(peak,charged.player.y)
			peaks.append(peak)
		check(float(peaks[0])-float(peaks[1])>50. and float(peaks[1])-float(peaks[2])>50.,hero+" partial and full charges each raise the actual jump apex")
		if charged_peaks.is_empty():charged_peaks=peaks
		else:check(peaks==charged_peaks,hero+" matches Ayça's actual apex at each hold duration")
	for retired in ["owl","wolf"]:
		w=fresh(retired);check(w.character=="aion" and retired not in World.HEROES,"Retired helper is no longer a selectable mission hero: "+retired)
	for hero in World.HEROES:
		var bank:=RunnerFrameBank.new()
		if hero in ["aion","sheep","rabbit","eren"]:
			check(bank.descriptor("gun-run",bank.hero_row(hero)).key=="pixel-"+hero,"Archived row indices remain stable independently of active roster order: "+hero)
		else:check(MissionHeroArt.has(hero),"New hero uses its own registered source provider: "+hero)
		w=fresh(hero);w.spawn_enemy("gnome",200,0,0);w.attack_press()
		check(not w.enemies[0].defeated,"Close attack keeps its anticipation before contact: "+hero);tick(w,.17)
		check(w.enemies[0].defeated,"One close hit defeats an ordinary enemy: "+hero)
		check(w.melee_time>0. and w.shots==0,"Context chooses melee instead of gun: "+hero)
		w.spawn_enemy("gnome",210,0,1);tick(w,.5)
		check(not w.enemies[1].defeated,"Holding close attack does not repeat punches: "+hero)
		w.attack_release();w.attack_press();tick(w,.17);check(w.enemies[1].defeated,"A fresh press attacks the next nearby enemy: "+hero)
		w=fresh(hero);w.spawn_enemy("gnome",300,0,0);w.attack_press();tick(w,.25)
		check(w.enemies[0].defeated and w.shots>=1,"Actual pistol bullet damages enemy: "+hero)
		check(w.grenades==5 and w.throw_grenade() and w.bombs.is_empty(),"Grenade starts its anticipation without early consumption: "+hero)
		check(not w.throw_grenade(),"Windup prevents duplicate throw: "+hero)
		tick(w,.17)
		check(w.grenades==4 and w.bombs.size()==1 and w.bombs[0].color==World.COLORS[hero],"One release uses hero palette and one charge: "+hero)
		check(not w.throw_grenade(),"Grenade cooldown prevents duplicate command: "+hero)
	w=fresh();w.spawn_enemy("seed",190,0,0);w.spawn_enemy("beetle",230,0,1)
	w.explode({"p":Vector2(210,-20),"color":"ef86b7"})
	check(w.enemies[0].defeated and w.enemies[1].defeated,"Grenade damages multiple ordinary enemies")
	w=fresh();w.spawn_enemy("gnome",200,0,0);w.player=Vector2(200,-90);w.velocity.y=300.;w.invulnerable=0.;tick(w,.14)
	check(w.enemies[0].defeated and w.velocity.y<0. and w.hp==1,"Descending onto a normal enemy defeats it once and bounces safely")
	for kind in ["gnome","beetle","slime","crow","moth","drone","seed"]:
		w=fresh();w.spawn_enemy(kind,300,-115. if kind in ["crow","moth","drone"] else 0.,0);w.enemy_shot(w.enemies[0])
		if kind in ["gnome","beetle","slime"]:check(w.bullets.is_empty() and w.enemies[0].dash>0.,kind+" telegraphs a physical rush rather than another generic shot")
		elif kind=="crow":check(w.bullets.is_empty() and w.enemies[0].dive>0.,"Crow uses an actual diving trajectory")
		elif kind=="moth":check(w.bullets.size()==1 and w.bullets[0].gravity>0.,"Flying spore attack actually falls")
		elif kind=="drone":check(w.bullets.size()==2,"Scout drone fires a distinct two-shot fan")
		else:check(w.bullets.size()==1,"Seed sentry uses a readable aimed shot")
	w=fresh();w.load_section("water");var layout:=JSON.stringify(w.enemies)
	var restored_layout:=World.new();check(restored_layout.restore(w.snapshot()) and JSON.stringify(restored_layout.enemies)==layout,"The same layout seed survives real checkpoint serialization")
	var alternate:=fresh();alternate.run_seed=7718;alternate.load_section("water");check(JSON.stringify(alternate.enemies)!=layout,"A different mission seed varies spacing and later enemy roles")
	w=fresh();w.grenades=0
	w.grenades=0;check(not w.throw_grenade() and w.bombs.is_empty(),"Empty grenade inventory cannot throw")
	w=fresh();w.attack_press();tick(w,1.1);check(w.shots>=4 and w.weapon=="pistol","Held gun fires at intervals with no reload")
	w.stop_inputs();var shots:=w.shots;tick(w,.6);check(w.shots==shots,"Focus/menu input clearing releases fire")
	w=fresh();w.hp=1;w.invulnerable=0.;w.player.y=-120.;w.damage_player();check(w.state=="dying","Fatal damage begins the existing fall animation before the menu")
	tick(w,1.2);check(w.state=="respawn_pending" and w.grounded(),"Airborne defeat falls onto the real floor instead of leaving a corpse floating")
	for state in ["paused","story","fork_one","travel","dead","complete"]:
		w.state=state;var clock:=w.time;var p:=w.player;tick(w,.5);check(w.time==clock and w.player==p,"Non-play state freezes physics: "+state)
	w=fresh("sheep");var keeper: Dictionary=w.npcs[0];w.rescue(keeper);var score:=w.score
	w.rescue(keeper);check(w.rescued.size()==1 and w.score==score and w.flock==1,"A repeated rope rescue cannot remotely award a sheep companion")
	w.player=Vector2(float(keeper.x),float(keeper.y));tick(w,1.3)
	var keeper_gifts: Array=w.pickups.filter(func(p):return str(p.id)==str(keeper.id)+":supply")
	check(keeper_gifts.size()==1,"Keeper extracts one physical reward from her bag")
	w.player=Vector2(float(keeper_gifts[0].x),float(keeper_gifts[0].y)+25.);tick(w,.3)
	check(w.flock==2 and w.awarded.has(str(keeper.id)+":gift"),"Actual gift contact grants the extra sheep once")
	score=w.score
	w.invulnerable=0.;w.damage_player();tick(w,1.2);CampaignLives.start_entry(w,Rect2(0,-420,1152,500));tick(w,.65);w.rescue(w.npcs[0]);check(w.rescued.size()==1 and w.life_rescues()==0 and w.score==0,"Reserve entry resets score and rescue tally without farming rescue rewards")
	w.load_section("quay");w.player.x=360.;check(w.interact() and w.mount.ridden,"Skimmer begins boarding")
	tick(w,.46);check(w.mount_transition=="" and w.mount.ridden,"Skimmer boarding finishes before player controls resume")
	w.jump_press();tick(w,.1);check(w.player.y< -42.,"Mounted jump really leaves the saddle floor")
	check(w.interact() and not w.mount.ridden,"Skimmer can begin exit")
	tick(w,.46);check(w.mount_transition=="" and w.grounded(),"Exit finishes on safe actual ground")
	check(w.interact(),"Skimmer can be boarded again on supported ground");tick(w,.46)
	w.invulnerable=0.;w.damage_player();check(w.hp==1 and w.mount.hp==0 and CampaignVehicles.stunned(w),"One hit starts a vehicle impact without using the rider’s life")
	w=fresh();w.load_section("fork_one");w.player=Vector2(1500.,CampaignRoutes.UPPER_FLOOR);w.step(.01)
	check(w.state=="travel" and w.travel_target=="canopy","Actual upper walkway contact selects the first high route")
	w.finish_travel();check(w.section=="canopy","First high branch is a real stage")
	w.load_section("fork_two");CampaignContent.hit_object(w,Vector2(CampaignRoutes.HATCH_LOCK_X,-35.),4)
	w.player=Vector2(1500.,CampaignRoutes.LOWER_FLOOR);w.step(.01)
	check(w.state=="travel" and w.travel_target=="roots","Actual lower channel selects the second low route")
	w.finish_travel();check(w.section=="roots" and w.route==["canopy","roots"],"Two physical branch contacts record the actual route")
	for leaf in ["water","terrace","roots"]:
		w=fresh();w.load_section(leaf)
		check(World.STAGES[leaf].next=="relay","All three branches converge: "+leaf)
		check(w.enemies.any(func(e):return e.kind=="warden" and e.max_hp==12),"Each leaf has a guardian: "+leaf)
		for e in w.enemies:
			if e.kind not in ["crow","moth","wisp","drone"]:check(CampaignGround.has_floor(w.floor_at(float(e.x))),"Ground enemy starts over actual floor")
		for crate in w.crates:check(absf(float(crate.y)-w.floor_at(float(crate.x)))<.01,"Supply crate starts on the shared surface")
		for item in w.pickups:
			if not CampaignGround.has_floor(w.floor_at(float(item.x))):
				check(gap_fruit_reachable(w,item),"Gap fruit is collected by actual jump physics from a supporting platform: "+str(item.id))
	w=fresh();w.load_section("arena");tick(w,2.);w.damage_boss(300);check(w.boss.clock==0. and w.bullets.is_empty() and w.boss.hp==202.5 and w.boss.max_hp==202.5,"The offscreen boss starts with exactly 75% of 270 HP and cannot be damaged before introduction")
	w.boss.engaged=true;w.boss.wait=0.;w.step_boss(.01)
	check(CampaignBossPressure.active_port(w)==0 and CampaignBossPressure.hud_cue(w)=="boss_port_cover","The left port visibly telegraphs the first volley")
	tick(w,1.1);check(w.bullets.size()>=5,"The first port launches a readable fan and then waits")
	w.boss.windup=0.;w.boss.wait=0.;w.bullets.clear();w.step_boss(.01)
	check(CampaignBossPressure.active_port(w)==1 and w.enemies.is_empty(),"The next volley uses the other port without overlapping reinforcements")
	w.damage_boss(240);check(w.boss.phase==2 and w.boss.hp==134.,"A strong hit reaches the next boss phase without crossing two")
	w.damage_boss(240);check(w.boss.hp==134.,"Fresh hits cannot cut through the visible phase transition")
	w.boss.shift_pause=0.;w.boss.wait=.2;w.damage_boss(240)
	check(w.boss.hp==134.,"All hits respect the closed core")
	w.boss.root_open=.5;w.damage_boss(240);check(w.boss.phase==3 and w.boss.hp==66.5,"The post-strip opening allows the next phase and retains its half point")
	w.boss.shift_pause=0.;w.damage_boss(66)
	check(w.boss.hp==.5 and not w.completed and not CampaignAssists.find_target(w,"boss").is_empty(),"A half-health boss remains alive and targetable")
	var living:=World.new()
	check(living.restore(w.snapshot()) and living.boss.hp==.5 and living.boss.active and living.boss.phase==3,"Loading preserves the surviving half health without reopening attack phases")
	w.damage_boss(1);check(w.completed and w.state=="victory" and w.boss.hp==0.,"The final hit clears fractional health and starts the cosmetic collapse")
	tick(w,CampaignBossPressure.VICTORY_SECONDS+.05);check(w.state=="complete","Armour, core and body finish settling")
	var final_score:=w.score;w.damage_boss(90);check(w.score==final_score,"Boss cannot grant completion reward twice")
	var restore:=World.new();check(restore.restore(w.snapshot()) and restore.completed and restore.state=="complete","Completed campaign survives save/load")
	check(not restore.restore({"schema":9}),"Unsupported save schema rejected")
	check(not restore.restore({"schema":1,"checkpoint":"missing","character":"aion"}),"Unknown checkpoint rejected")
	var damaged:=w.snapshot();damaged.rescued="corrupt";check(not restore.restore(damaged),"Malformed saved list is rejected without a startup script error")
	damaged=w.snapshot();damaged.score="many";check(not restore.restore(damaged),"Malformed saved score is rejected")
	for locale in GameText.LANGUAGES:
		for key in AionCampaignText.EN:
			var translated: bool=locale=="en" or (locale=="tr" and AionCampaignText.TR.has(key)) or (AionCampaignText.LOCAL.has(locale) and AionCampaignText.LOCAL[locale].has(key)) or (AionCampaignText.SUPPLEMENT.data.has(locale) and AionCampaignText.SUPPLEMENT.data[locale].has(key)) or key in ["keys","pad"]
			check(translated and not AionCampaignText.word(locale,key).is_empty(),"Campaign copy has an explicit translation: "+locale+"/"+key)
	var fonts: Array[Font]=[preload("res://assets/fonts/NotoSans-Game.ttf"),preload("res://assets/fonts/NotoSansCJK-Game.otf"),preload("res://assets/fonts/Campaign-CJK.otf"),preload("res://assets/PixelifySans.ttf")]
	var glyphs: Dictionary={}
	for locale in GameText.LANGUAGES:
		for key in AionCampaignText.EN:
			var copy:=AionCampaignText.word(locale,key)
			for index in copy.length():glyphs[copy.unicode_at(index)]=true
	for code in glyphs:
		if int(code)<32:continue
		check(fonts.any(func(font):return font.has_char(int(code))),"All new player-facing characters have a bundled offline glyph: "+String.chr(int(code)))
	print("RESULT: %d campaign checks, %d failures" % [checks,failures]);quit(1 if failures else 0)
