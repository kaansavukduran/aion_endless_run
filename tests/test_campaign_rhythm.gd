extends SceneTree
var checks:=0
var failures:=0
func check(ok: bool,message: String) -> void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: "+message)
func fresh() -> AionCampaignWorld:
	var w:=AionCampaignWorld.new();w.begin("aion")
	w.enemies.clear();w.objects.clear();w.hazards.clear();w.zones.clear();w.gates.clear();w.npcs.clear();w.crates.clear();w.pickups.clear();w.platforms.clear();w.pits.clear()
	w.state="playing";return w
func _initialize() -> void:call_deferred("run")
func run() -> void:
	var w:=fresh()
	w.collect({"id":"heavy-first","kind":"heavy"})
	w.pickups.append({"id":"choice","kind":"arc","x":w.player.x,"y":-35.})
	w.step(.01)
	check(w.weapon=="arc" and w.taken.has("choice") and w.pistol_reserve==CampaignWeapons.PISTOL_START,"Walking into a different special equips it immediately and preserves sidearm stock")
	check(w.ammunition==int(CampaignWeapons.SPECS.arc.ammo),"The newly touched weapon starts with its authored ammunition")
	w.ammunition=10;w.collect({"id":"arc-refill","kind":"arc"})
	check(w.ammunition==46,"Matching supply adds ammunition instead of deleting remaining stock")
	w.collect({"id":"arc-refill","kind":"arc"});check(w.ammunition==46,"Same supply cannot refill twice")
	w.collect({"id":"arc-cap","kind":"arc"});check(w.ammunition==72,"Matching ammo has a finite two-magazine cap")
	w.mount={"ridden":true,"available":true,"hp":1,"x":w.player.x};w.player.y=-42.
	w.pickups.append({"id":"mounted","kind":"beam","x":w.player.x+30.,"y":-35.});w.step(.01)
	check(w.weapon=="beam" and w.taken.has("mounted"),"Vehicle-contact supply collection remains available")
	w.load_section("quay");w.state="playing"
	check(w.gates.is_empty() and not w.enemies.is_empty(),"Broken Quay keeps its enemies with no encounter lock gates")
	for former_gate in [2840.,8640.]:
		w.player=Vector2(former_gate-24.,w.floor_at(former_gate-24.));w.invulnerable=2.;w.move_axis=Vector2.RIGHT
		for frame in 32:w.step(.016)
		check(w.player.x>former_gate+30.,"Normal movement passes the removed Quay lock: "+str(former_gate))
	w.gates.assign([{"x":2840.,"ids":["quay:enemy:300"]},{"x":8640.,"ids":["quay:enemy:330"]}])
	var old_quay:=AionCampaignWorld.new()
	check(old_quay.restore(w.snapshot()) and old_quay.gates.is_empty(),"Existing exact Broken Quay saves cannot restore the removed locks")
	w=fresh();w.weapon="heavy";w.ammunition=38;w.player=Vector2(2610.,0.)
	w.score=123;CampaignRecovery.step(w)
	check(float(w.rally.get("x",0.))==2600. and int(w.rally.ammunition)==38,"Grounded rally point captures real position and stock")
	w.weapon="disc";w.ammunition=3;w.awarded["already-paid"]=true;w.taken["already-claimed"]=true
	w.invulnerable=0.;w.damage_player()
	for tick in 60:w.step(.02)
	CampaignLives.start_entry(w,Rect2(2350.,-430.,1152.,600.))
	for tick in 32:w.step(.02)
	check(w.hp==1 and w.player.x>=2350. and w.player.x<3502. and w.weapon=="pistol" and w.ammunition==0,"Death returns to the same visible encounter with the base pistol")
	check(w.score==0 and w.awarded.has("already-paid") and w.taken.has("already-claimed"),"Recovery resets the life score while preserving one-time claims")
	var saved: Dictionary=w.snapshot();var restored:=AionCampaignWorld.new()
	check(restored.restore(saved) and restored.player==w.player and restored.weapon=="pistol" and restored.attempts_remaining==2,"Save/Continue preserves the exact position, inventory and remaining lives")
	w.mount={"available":false,"ridden":false,"type":"skimmer","hp":0,"x":2600.};w.rally=CampaignRecovery.capture(w,2600.)
	check(restored.restore(w.snapshot()) and int(restored.mount.hp)==0 and not bool(restored.mount.available),"Recovery does not manufacture a vehicle destroyed before its rally snapshot")
	var old: Dictionary=saved.duplicate(true);old.schema=3;old.erase("rally");old.erase("retry_count");old.erase("best_chain")
	var legacy:=AionCampaignWorld.new();check(legacy.restore(old) and legacy.player.x==140. and legacy.taken.has("already-claimed"),"Old schema3 checkpoint retains its safe section-start fallback")
	for bad in [NAN,INF,-1.,99999999.]:
		var invalid: Dictionary=saved.duplicate(true);invalid.rally.x=bad
		check(not AionCampaignWorld.new().restore(invalid),"Malformed rally coordinates are rejected before restore")
	var invalid: Dictionary=saved.duplicate(true);invalid.rally.mount={"available":true,"ridden":true,"hp":1,"x":"nan"}
	check(not AionCampaignWorld.new().restore(invalid),"Malformed nested vehicle numbers cannot enter recovery")
	check(not restored.pickups.any(func(p):return p.get("retry_kit",false)),"Reopened encounter does not create a farming supply")
	w=fresh()
	for i in 3:
		w.spawn_enemy("gnome",450.+i*40.,0.,i);w.damage_enemy(w.enemies[-1],1)
	check(w.kills==3 and w.chain==3 and w.best_chain==3 and w.score==375,"Distinct quick defeats award base score and bounded chain bonuses")
	var earned: int=w.score;w.damage_enemy(w.enemies[0],1);check(w.score==earned and w.chain==3,"A defeated ID never extends or pays a chain twice")
	var clock: float=w.chain_time;w.state="paused";w.step(2.);check(w.chain_time==clock,"Pause does not consume the chain window")
	w.state="playing";CampaignStyle.step(w,4.1);check(w.chain==0 and w.score==earned,"Chain expiry keeps earned base score")
	w.chain=4;w.chain_time=3.;w.invulnerable=0.;w.damage_player();check(w.chain==0 and w.score==0,"A lost life resets the temporary chain and the current score")
	for section in ["shore","water","terrace","roots"]:
		w=AionCampaignWorld.new();w.begin("aion");w.run_seed=7719;w.load_section(section)
		check(w.enemies.all(func(e):return bool(e.mini) or bool(e.heavy) or int(e.hp)==1),"Normal enemies retain one hit: "+section)
		check(w.encounters.all(func(e):return int(e.variant)>=0 and int(e.variant)<=2),"Authored groups use bounded spacing variants: "+section)
		if section!="shore":check(w.encounters.size()==8,"Long routes have eight closer tactical groups: "+section)
		for x in CampaignRecovery.points(w):check(x>0. and CampaignGround.has_floor(w.floor_at(x)),"Recovery flag has real floor support: "+section)
	w=fresh();w.load_section("shore");w.enemies.clear();w.gates.clear();w.npcs.clear();w.objects.clear()
	w.player=Vector2(6220.,36.);w.velocity=Vector2(0.,150.)
	w.bridge_timers[6110.]=1.;w.disabled_platforms[5800.]=true;w.disabled_platforms[6110.]=true
	w.score=250;w.awarded["bridge-test"]=true
	var bridge_save:=AionCampaignWorld.new()
	check(bridge_save.restore(w.snapshot()),"Continue accepts an older save with both shore decks collapsed")
	check(bridge_save.player==Vector2(6220.,-40.) and bridge_save.velocity.y==0. and bridge_save.grounded(),"Continue puts a falling player on the repaired bridge")
	check(bridge_save.bridge_timers.is_empty() and bridge_save.disabled_platforms.is_empty(),"Continue clears stale bridge collapse state")
	check(bridge_save.score==250 and bridge_save.awarded.has("bridge-test"),"Bridge repair preserves existing progress")
	bridge_save.move_axis=Vector2.RIGHT
	for tick in 120:bridge_save.step(1./60.)
	check(bridge_save.player.x>6470. and bridge_save.attempts_remaining==3,"The restored encounter can be crossed")
	for hero in AionCampaignWorld.HEROES:
		w=fresh();w.character=hero;w.load_section("shore");w.enemies.clear();w.objects.clear();w.npcs.clear();w.gates.clear();w.pickups.clear();w.player=Vector2(5700.,0.)
		w.move_axis=Vector2.RIGHT;w.jump_press();w.jump_release()
		for tick in 140:
			w.step(1./60.)
			if w.player.x>5900. and w.grounded():break
		check(w.player.x>5900. and w.player.x<6110. and w.grounded(),"Initial jump lands on the first deck: "+hero)
		w.move_axis=Vector2.ZERO
		for tick in 220:w.step(1./60.)
		check(w.player.y==-40. and w.grounded() and w.bridge_timers.is_empty() and w.disabled_platforms.is_empty(),"Standing longer than the old collapse timer leaves both decks intact: "+hero)
		for tick in 330:
			w.move_axis=Vector2.RIGHT
			w.step(1./60.)
			if w.player.x>6500.:break
		check(w.player.x>6470. and w.hp==1 and w.attempts_remaining==3,"Both decks are walkable after waiting: "+hero)
	w=fresh();w.load_section("arena");w.enemies.clear();w.boss.active=true;w.boss.engaged=true;w.boss.phase=1
	var target:=CampaignBossPressure.port_point(w,0)
	w.bullets=[{"p":target-Vector2(160,0),"v":Vector2(760,0),"owner":"hero","kind":"pistol","damage":1,"pierce":0,"age":0.,"life":1.,"hit":[]}]
	for frame in 35:w.step_bullets(1./120.)
	check(w.boss.hp==CampaignBossPressure.MAX_HP-2. and int(w.boss.ports[0])==2,"Real projectile can damage a visible destructible boss port")
	w.boss.hp=120;w.boss.phase=2;w.boss.root_open=.5
	var core:=CampaignBossPressure.core_point(w)
	check(CampaignBossPressure.core_damage(w,{"damage":1},core-Vector2(80,0),core+Vector2(80,0))==2,"Exposed-core aim earns an actual damage advantage")
	w.boss.hp=60;w.boss.phase=3;w.boss.attack=2;w.boss.wait=0.;w.boss.windup=0.;w.step_boss(.01)
	check(float(w.boss.windup)>.9 and float(w.boss.get("dash",0.))==0.,"Final dash is telegraphed before motion or contact damage")
	w.boss.windup=.01;w.step_boss(.02);var before_x: float=w.boss.x
	w.player=Vector2(before_x-40.,-110.);w.invulnerable=0.;CampaignBossPressure.motion(w,.1)
	check(absf(float(w.boss.x)-before_x)>35. and w.boss.y==0. and w.hp==1 and w.attempts_remaining==3,"Final boss really moves; a high jump avoids the charge")
	var game:=AionCampaignGame.new();root.add_child(game);await process_frame;game.set_process(false)
	game.presentation_stage="";game.menu_kind="";game.fade=-1.;game.application_active=true;game.audio_enabled=true;game.options.reduced_motion=false;game.world.state="playing"
	game.world.pending_events.append("enemy");game._process(.001)
	check(game.sound_cache.has("enemy") and game.impact_hold>0.,"Actual Game event path consumes defeat audio and bounded hit-stop: cache="+str(game.sound_cache.has("enemy"))+" hold="+str(game.impact_hold)+" motion="+str(game.motion_enabled)+" reduced="+str(game.options.reduced_motion))
	game.options.reduced_motion=true;game.impact_hold=0.;game.impact_cooldown=0.;game.world.pending_events.append("enemy");game._process(.01)
	check(game.impact_hold==0.,"Reduced motion disables hit-stop while the world remains playable")
	game.audio_enabled=false;game.sound_cache.erase("armour_hit");game.sound("armour_hit")
	check(not game.sound_cache.has("armour_hit"),"Audio-off also suppresses the new armour feedback")
	game.world.begin("aion");game.world.state="playing"
	game.world.enemies.clear();game.world.npcs.clear();game.world.objects.clear()
	game.audio_enabled=true
	var heard: Dictionary={}
	var fire:=InputEventKey.new();fire.physical_keycode=KEY_F;fire.keycode=KEY_F;fire.pressed=true
	var release:=fire.duplicate() as InputEventKey;release.pressed=false
	for kind in ["pistol"]+CampaignWeapons.SPECIAL+CampaignVehicles.TYPES:
		var mounted: bool=kind in CampaignVehicles.TYPES
		game.world.weapon="pistol" if mounted else kind
		game.world.ammunition=1
		game.world.mount.ridden=mounted;game.world.mount.type=kind
		game.world.fire_time=0.;game.world.bullets.clear();game.world.pending_events.clear()
		game._unhandled_input(fire)
		check(game.world.pending_events.count("shot:"+kind)==1 and game.world.muzzle_flashing() and not game.world.bullets.is_empty(),"A real Fire press emits one matching release cue, muzzle flash and projectile: "+kind)
		game._process(.001)
		var stream: AudioStreamWAV=game.weapon_voice.stream if is_instance_valid(game.weapon_voice) else null
		check(stream!=null and stream==game.WEAPON_SOUNDS[kind] and not heard.has(hash(stream.data)) and not game.world.pending_events.has("shot:"+kind),"Release plays the unique sound once, including last-round fallback: "+kind)
		if stream!=null:heard[hash(stream.data)]=true
		game._unhandled_input(release)
	game.world.mount.ridden=false
	game.world.shot_flash=.18-.075
	check(not game.world.muzzle_flashing() and game.world.shot_flash>0.,"Flash extinguishes between heavy shots while the body finishes recoil")
	game.audio_enabled=false;game.update_ambient();await process_frame
	check(is_instance_valid(game.weapon_voice) and not game.weapon_voice.playing and not game.ambient_started,"Mute stops the dedicated shot and soundtrack")
	game.audio_enabled=true;game.world.load_section("arena");game.world.boss.engaged=true;game.update_ambient()
	var starts:=game.ambient_starts
	check(game.ambient_key=="boss-battle" and game.ambient.stream is AudioStreamOggVorbis and game.ambient.stream.loop,"Real boss engagement starts the looping Root Engine theme")
	game.menu_kind="paused";game.update_ambient();game.menu_kind="";game.update_ambient()
	check(game.ambient_starts==starts and not game.ambient.stream_paused,"Pause resumes the same boss track")
	game.world.completed=true;game.world.victory_time=CampaignBossPressure.VICTORY_SECONDS;game.update_ambient()
	check(game.ambient.volume_db<=-59.,"Boss music fades out for the ending")
	for locale in ["tr","en"]:
		for key in ["rally","bridge_warning","gate_remaining","chain_bonus","boss_core","boss_dash","boss_port_cover"]:
			check(AionCampaignText.word(locale,key)!=key,"New gameplay feedback is translated: "+locale+"/"+key)
	game.touch_mode=true;game.menu_kind="";game.world.begin("frog");game.world.state="playing";game.language="tr"
	for dimensions in [Vector2i(320,568),Vector2i(393,873),Vector2i(844,390),Vector2i(1280,720)]:
		root.size=dimensions;await process_frame
		for scale in [1.,1.5,2.]:
			game.options.text_scale=scale;game.ui.theme=game.options.theme(game.FONT);game.resize();game.update_hud();await process_frame;await process_frame
			var context_rect: Rect2=game.actions.context.get_global_rect()
			var label: String=str(dimensions)+"/"+str(scale)
			check(game.actions.context.visible and game.actions.context.caption==game.t("skill_tongue"),"Actual Light skill remains reachable: "+label)
			check(Rect2(Vector2.ZERO,Vector2(game.view_w,game.view_h)).encloses(context_rect),"Context touch action fits: "+label)
			# 0.72: landscape touch puts the context action in the control row under the ground line.
			var compact_size: bool=context_rect.size==Vector2(90,90) if not game.touch_landscape() else context_rect.size.y*game.display_unit>=44. and context_rect.position.y>=game.ground_line()-.5
			check(context_rect.position.x>game.view_w*.5 and compact_size,"Compact context action stays on the right: "+label)
			check(context_rect.position.y>=game.view_h-220. and game.actions.attack.position.y>=game.view_h-220.,"Upper touch row stays below the baseline floor: "+label)
			for key in ["attack","jump","grenade"]:
				check(not context_rect.intersects(game.actions[key].get_global_rect()),"Context action never overlaps manual touch routing: "+label+"/"+key)
			check(not context_rect.intersects(game.stick.get_global_rect()),"Context action stays clear of the joystick: "+label)
	game.queue_free();await process_frame
	print("RESULT: %d campaign rhythm checks, %d failures"%[checks,failures]);quit(1 if failures else 0)
