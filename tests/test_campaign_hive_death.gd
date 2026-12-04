## Deterministic actual-world death/save fixtures; not normal-input browser proof.
extends SceneTree
var checks:=0
var failures:=0
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: "+label)
func _initialize() -> void:call_deferred("run")
func arena(x: float=800.,y: float=-250.) -> AionCampaignWorld:
	var w:=AionCampaignWorld.new();w.begin("aion");w.load_section("quay");w.state="playing"
	w.enemies.clear();w.npcs.clear();w.objects.clear();w.hazards.clear();w.zones.clear();w.encounters.clear();w.gates.clear();w.pickups.clear();w.crates.clear();w.platforms.clear();w.pits.clear();w.bullets.clear();w.blasts.clear();w.boss.active=false;w.pending_events.clear()
	w.player=Vector2(240.,w.floor_at(240.));w.invulnerable=999.
	w.spawn_enemy(CampaignHive.KIND,x,y,960)
	w.enemies[0].wait=1000.;w.enemies[0].pass_dir=0.
	return w
func advance(w: AionCampaignWorld,seconds: float,dt: float=.01) -> void:
	for tick in ceili(seconds/dt):w.step(dt)
func crashed(w) -> int:return w.pending_events.count("hive_crash")
func run() -> void:
	# Destroy a hive during a committed pass: the one released bomb survives,
	# while the two queued releases and windup stop immediately.
	var w:=arena();var e: Dictionary=w.enemies[0]
	e.drops_left=3;e.drop_clock=0.;e.pass_dir=1.;e.pass_end=1000.
	CampaignHive.step(w,e,.01)
	check(w.bullets.size()==1 and int(e.drops_left)==2,"A live hive fixture really releases one honeycomb and queues two")
	var committed: Dictionary=w.bullets[0].duplicate(true);var live_y: float=e.y
	var live_frame:=CampaignHive.live_frame(e,true)
	w.damage_enemy(e,CampaignHive.HP)
	check(bool(e.defeated) and w.kills==1 and w.score>0,"Actual damage awards the hive kill once")
	check(int(e.hive_last_live)==live_frame,"The first defeat beat retains the exact last attack cel before disarming")
	check(int(e.get("hive_death_revision",0))==CampaignHive.DEATH_REVISION and absf(float(e.y)-live_y-CampaignHive.live_foot_offset())<.001,"Defeat converts the old optical root once into the new footprint")
	check(float(e.windup)==0. and int(e.get("drops_left",99))==0 and float(e.get("drop_clock",99.))==0.,"Defeat immediately cancels windup and uncommitted pass bombs")
	check(w.bullets.size()==1 and w.bullets[0]==committed,"Defeat leaves the already released honeycomb untouched")
	CampaignHive.drop(w,e);CampaignHive.step(w,e,.5)
	check(w.bullets.size()==1,"Calling the old live entry points cannot release bombs after death")
	var points: int=w.score;var kills: int=w.kills;var frames: Dictionary={};var hull_clear:=true
	for tick in 190:
		w.step(.01);frames[CampaignHive.death_frame(e)]=true
		var bottom: float=float(e.y)+CampaignHive.DEFEAT_ART.support(CampaignHive.death_frame(e))
		hull_clear=hull_clear and bottom<=w.floor_at(float(e.x))+.001
	check(frames.size()==12 and frames.has(0) and frames.has(7) and frames.has(8) and frames.has(11),"Actual world ticks expose stumble, fracture/fall, impact, secondary collapse and settled artwork")
	check(hull_clear,"The real falling main hull contacts support before any source cel penetrates the floor")
	check(str(e.get("hive_death_phase",""))=="grounded" and absf(float(e.y)-w.floor_at(float(e.x)))<.001,"The wreck lands on the actual collision ground")
	check(CampaignHive.death_visible(e) and float(e.dead_age)>1.,"A supported wreck survives the old one-second death cull")
	check(crashed(w)==1 and bool(e.get("hive_contact_pulse",false)),"One actual contact emits one cosmetic/audio event")
	check(w.pending_events.count("hive_drop")==1 and w.pending_events.count("hive_splash")==1,"Only the originally committed bomb falls and splashes after its launcher dies")
	w.damage_enemy(e,999);advance(w,1.)
	check(w.score==points and w.kills==kills and crashed(w)==1,"A settled death cannot rescore, rekill or replay its impact event")
	w.player=Vector2(float(e.x),float(e.y));w.invulnerable=0.;w.hp=1;advance(w,.1)
	check(w.hp==1 and w.state=="playing","The wreck and its contact dust add no damage or active enemy collision")
	w=arena();e=w.enemies[0];w.player=Vector2(float(e.x),w.floor_at(float(e.x)));w.invulnerable=0.
	CampaignHive.drop(w,e);w.damage_enemy(e,CampaignHive.HP);advance(w,1.)
	check(w.hp==0 and w.pending_events.count("hive_splash")==1,"An already committed honeycomb still applies its original damage after its launcher dies")
	# Real one-way support, then removal: the wreck cannot float on a vanished deck.
	w=arena();e=w.enemies[0];w.platforms.append(Rect2(700.,-80.,300.,18.));w.damage_enemy(e,CampaignHive.HP);advance(w,1.7)
	check(str(e.get("hive_death_phase",""))=="grounded" and absf(float(e.y)+80.)<.001,"Swept death contact uses a real elevated platform before the lower floor")
	w.platforms.clear();advance(w,.02)
	check(str(e.hive_death_phase)=="fall" and float(e.y)>-80.,"Removing the supporting platform restarts an actual fall")
	advance(w,1.)
	check(str(e.hive_death_phase)=="grounded" and absf(float(e.y))<.001 and crashed(w)==1 and CampaignHive.death_frame(e)==11,"The lower floor supports the wreck without duplicating the one-shot impact")
	# A genuine pit has no fake floor at VOID_HEIGHT and no ground impact sound.
	w=arena();e=w.enemies[0];w.pits.append(Vector2(650.,1050.));w.damage_enemy(e,CampaignHive.HP)
	advance(w,1.05)
	check(str(e.get("hive_death_phase",""))=="fall" and CampaignHive.death_visible(e),"A falling hive remains visible beyond one second over a real pit")
	advance(w,1.5)
	check(str(e.hive_death_phase)=="gone" and not CampaignHive.death_visible(e) and crashed(w)==0,"A hive falls out of the real pit instead of settling at the void sentinel")
	check(w.score>0 and w.kills==1,"A pit exit never removes the already awarded defeat")
	# Sloped support and frame-rate independent swept landing.
	for dt in [.01,.025,.05]:
		w=arena(4000.,-310.);e=w.enemies[0];w.damage_enemy(e,CampaignHive.HP);advance(w,2.,dt)
		check(str(e.get("hive_death_phase",""))=="grounded" and absf(float(e.y)-w.floor_at(float(e.x)))<.001 and crashed(w)==1,"Variable timestep lands once on actual non-flat terrain: "+str(dt))
	w=arena(4000.,-310.);e=w.enemies[0];w.damage_enemy(e,CampaignHive.HP)
	for tick in 10:CampaignHive.step_death(w,e,.2)
	check(str(e.hive_death_phase)=="grounded" and absf(float(e.y)-w.floor_at(float(e.x)))<.001 and crashed(w)==1,"An oversized direct death tick still sweeps real support without tunneling")
	# Save a new death while airborne: continuation keeps its real fall state,
	# pending bombs and score, and the first not-yet-seen contact still happens.
	w=arena();e=w.enemies[0];CampaignHive.drop(w,e);w.damage_enemy(e,CampaignHive.HP);advance(w,.5)
	var snapshot:=w.snapshot();var restored:=AionCampaignWorld.new()
	check(restored.restore(snapshot),"A new mid-fall hive death remains a valid offline save")
	var loaded: Dictionary=restored.enemies.filter(func(enemy):return enemy.kind==CampaignHive.KIND)[0]
	check(loaded.hive_death_phase==e.hive_death_phase and is_equal_approx(float(loaded.hive_death_vy),float(e.hive_death_vy)) and restored.bullets.size()==w.bullets.size(),"Restore preserves fall velocity, phase and committed projectiles")
	advance(restored,1.5)
	check(str(loaded.hive_death_phase)=="grounded" and crashed(restored)==1 and restored.score==w.score,"Mid-fall restore reaches its first impact without duplicating the award")
	snapshot=restored.snapshot();var settled:=AionCampaignWorld.new();check(settled.restore(snapshot),"A saved grounded wreck remains valid")
	advance(settled,1.)
	check(crashed(settled)==0,"Restoring an already landed wreck never replays the crash sound")
	# Old schema-4 enemy dictionaries had only dead_age and an optical root.
	for pit in [false,true]:
		w=arena();e=w.enemies[0];var optical: float=e.y;w.damage_enemy(e,CampaignHive.HP)
		for key in e.keys():
			if str(key).begins_with("hive_"):e.erase(key)
		e.y=optical;e.dead_age=2.;e.windup=.4;e.drops_left=2;e.drop_clock=0.
		if pit:w.pits.append(Vector2(650.,1050.))
		var legacy:=AionCampaignWorld.new();check(legacy.restore(w.snapshot()),"Legacy dead hive dictionary remains loadable: "+str(pit))
		var old: Dictionary=legacy.enemies.filter(func(enemy):return enemy.kind==CampaignHive.KIND)[0]
		advance(legacy,.05)
		check(int(old.get("drops_left",99))==0 and float(old.windup)==0. and legacy.kills==w.kills and legacy.score==w.score,"Legacy migration cancels stale attacks without changing earned progress")
		check(crashed(legacy)==0 and (str(old.get("hive_death_phase",""))=="gone" if pit else str(old.get("hive_death_phase",""))=="grounded"),"Legacy death safely settles or leaves a real pit without replay: "+str(pit))
	# Reduced motion changes the picture, never the fall/contact mechanics.
	w=arena();e=w.enemies[0];w.damage_enemy(e,CampaignHive.HP)
	check(CampaignHive.death_frame(e,false)==4,"Reduced motion displays one readable fractured airborne pose")
	w.state="paused";var age: float=e.dead_age;var y: float=e.y;advance(w,.5)
	check(float(e.dead_age)==age and float(e.y)==y,"Actual pause freezes the death progression and position")
	w.state="playing";advance(w,2.)
	check(CampaignHive.death_frame(e,false)==11 and crashed(w)==1,"Reduced-motion contact uses a stable grounded wreck and one event")
	print("RESULT: %d hive death world checks, %d failures"%[checks,failures]);quit(1 if failures else 0)
