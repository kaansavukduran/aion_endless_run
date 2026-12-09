## 0.83 play-through fixes: equal jump height at phone frame rates, protected
## pit falls back on the lip, a second finger can press Pause, restarts keep
## the Route of the Day, a blocked leech bite does not slow, the Continue countdown survives a hidden tab, a thumb
## on the stick steers out of a respawn, and "new best" means the Best line.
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
	leech_checks()
	warden_checks()
	causeway_checks()
	review_checks()
	g=AionCampaignGame.new();g.launch_on_ready=true
	root.add_child(g)

func apex(dt: float) -> float:
	var w:=AionCampaignWorld.new();w.prewarm_art=false;w.begin("sheep");w.load_section("shore");w.step(.5)
	var start:=w.player.y;var top:=start
	w.jump_press()
	for i in int(1.2/dt):
		w.step(dt);top=minf(top,w.player.y)
	return start-top

func world_checks() -> void:
	var desktop:=apex(1./60.)
	check(absf(apex(1./30.)-desktop)<.5,"30 fps jump reaches the 60 fps height")
	check(apex(.05)>desktop-1.,"20 fps jump keeps the 60 fps height")
	for dt in [1./60.,.05]:
		var w:=AionCampaignWorld.new();w.prewarm_art=false;w.begin("sheep");w.load_section("shore")
		var pit: Vector2=w.pits[0]
		w.platforms.clear();w.enemies.clear();w.bullets.clear()
		w.player=Vector2(pit.x-40.,w.floor_at(pit.x-40.));w.velocity=Vector2.ZERO
		w.invulnerable=3.;w.move_axis=Vector2.RIGHT
		var losses: int=w.losses
		var deepest:=-INF;var t:=0.;var returned:=false
		while t<2. and w.state=="playing":
			w.step(dt);t+=dt;deepest=maxf(deepest,w.player.y)
			if deepest>100. and w.player.x<pit.x:returned=true;break
		check(w.state=="playing" and w.losses==losses,"protected pit fall costs no life")
		check(returned and w.player.y<=w.floor_at(w.player.x)+.1,"protected pit fall puts the hero back on the near lip")
		check(deepest<400.,"protected hero never walks along the pit floor")

func leech_checks() -> void:
	var w:=AionCampaignWorld.new();w.prewarm_art=false;w.begin("aion");w.load_section("water")
	var leech: Dictionary={}
	for e in w.enemies:
		if e.kind=="leech":leech=e;break
	check(not leech.is_empty(),"water has a leech to test")
	if leech.is_empty():return
	w.enemies=[leech];leech.age=1.;leech.active=true
	w.player=Vector2(float(leech.x)+10.,float(leech.y));w.velocity=Vector2.ZERO;w.invulnerable=3.
	for i in 60:w.step(1./60.)
	check(float(w.buffs.get("slow",0.))==0.,"a leech bite blocked by i-frames does not slow the hero")
	# Canopy deck authored for flat ground is lifted above its hill.
	var c:=AionCampaignWorld.new();c.prewarm_art=false;c.begin("sheep");c.load_section("canopy")
	var buried:=0
	for deck in c.platforms:
		var floor: float=c.floor_at(deck.get_center().x)
		if CampaignGround.has_floor(floor) and floor<0. and deck.position.y>floor-6. and not CampaignGround.guarded(c,deck):buried+=1
	check(buried==0,"no empty canopy deck is drawn inside the hill")

## 0.85: a player who holds fire at the terrace Warden from close range used
## to empty the pistol on its closed armour and leave it on 1-4 HP.
func warden_fight(hero: String,dist: float,dt: float) -> Dictionary:
	var w:=AionCampaignWorld.new();w.prewarm_art=false;w.begin(hero);w.run_seed=7719;w.load_section("terrace")
	var warden: Dictionary={}
	for e in w.enemies:
		if CampaignWardens.applies(e):warden=e
	w.enemies.assign(w.enemies.filter(func(e):return e==warden))
	var x: float=float(warden.x)-dist
	w.player=Vector2(x,w.floor_at(x));w.facing=1;w.aim_direction=Vector2.RIGHT
	w.attack_press()
	var t:=0.;var hurt:=false
	while t<40. and not bool(warden.defeated):
		var hp:=w.hp
		w.steer_aim(Vector2.RIGHT,dt);w.step(dt);t+=dt;w.player.x=x
		if w.hp<hp or w.state!="playing":hurt=true
	return {"defeated":bool(warden.defeated),"seconds":t,"hurt":hurt}

func warden_checks() -> void:
	for dt in [1./60.,1./30.]:
		for dist in [150.,260.]:
			var r:=warden_fight("sheep",dist,dt)
			check(bool(r.defeated) and float(r.seconds)<25.,"terrace Warden falls to held fire from %d px at %d fps" % [dist,roundi(1./dt)])
			check(not bool(r.hurt),"standing fire at the terrace Warden is safe from %d px" % dist)
	var w:=AionCampaignWorld.new();w.prewarm_art=false;w.begin("sheep");w.run_seed=7719;w.load_section("terrace")
	var warden: Dictionary={}
	for e in w.enemies:
		if CampaignWardens.applies(e):warden=e
	w.enemies.assign([warden])
	CampaignWardens.prepare(w,warden)
	var x: float=float(warden.x)-150.
	w.player=Vector2(x,w.floor_at(x));w.facing=1;w.aim_direction=Vector2.RIGHT
	var rounds:=CampaignWeapons.sidearm_stock(w)
	w.attack_press()
	for i in 30:
		warden.warden.phase="wait";warden.wait=9.;warden.recover=0.
		w.steer_aim(Vector2.RIGHT,1./60.);w.step(1./60.);w.player.x=x
	w.attack_release()
	for i in 90:
		warden.warden.phase="wait";warden.wait=9.;warden.recover=0.
		w.step(1./60.);w.player.x=x
	check(CampaignWeapons.sidearm_stock(w)==rounds,"rounds that strike closed Warden armour come back")
	check(int(warden.hp)==int(warden.max_hp) if warden.has("max_hp") else true,"closed Warden armour still takes no damage")

## The middle stair after the pier house reaches the causeway for every hero.
func causeway_checks() -> void:
	for hero in AionCampaignWorld.HEROES:
		var w:=AionCampaignWorld.new();w.prewarm_art=false;w.begin(hero);w.load_section("fork_one")
		w.enemies.clear();w.bullets.clear()
		w.player=Vector2(1230.,CampaignRoutes.LOWER_FLOOR);w.velocity=Vector2.ZERO;w.invulnerable=99.
		for i in 10:w.step(1./60.)
		w.move_axis=Vector2.RIGHT;w.jump_press()
		for i in 6:w.step(1./60.)
		w.jump_release()
		var route:=""
		for i in 900:
			w.step(1./60.)
			if w.state!="playing":route=str(w.route.back()) if not w.route.is_empty() else "";break
		check(route=="causeway","%s reaches the causeway from the middle stair" % hero)

func ledge_tap(hero: String,hold_frames: int) -> float:
	var w:=AionCampaignWorld.new();w.prewarm_art=false;w.begin(hero);w.load_section("water")
	var pit: Vector2=w.pits[0]
	w.platforms.clear();w.enemies.clear();w.bullets.clear()
	w.player=Vector2(pit.x-20.,w.floor_at(pit.x-20.));w.velocity=Vector2.ZERO;w.invulnerable=0.;w.move_axis=Vector2.RIGHT
	w.step(1./60.);w.jump_press()
	var minv:=0.
	for i in hold_frames:w.step(1./60.);minv=minf(minv,w.velocity.y)
	w.jump_release()
	for i in 60:w.step(1./60.);minv=minf(minv,w.velocity.y)
	return minv

func review_checks() -> void:
	for hero in ["rabbit","eren","frog"]:
		for hold in [3,6,9]:
			check(ledge_tap(hero,hold)<-600.,"%s jumps from a %d ms tap at a pit lip" % [hero,hold*17])
		var w:=AionCampaignWorld.new();w.prewarm_art=false;w.begin(hero);w.load_section("shore")
		w.platforms.clear();w.enemies.clear();w.bullets.clear();w.invulnerable=99.
		w.player=Vector2(300.,w.floor_at(300.)-60.);w.velocity=Vector2(0,300);w.jumps=1
		var pressed:=-1;var minv:=0.
		for i in 60:
			if pressed<0 and w.player.y>w.floor_at(w.player.x)-14.:w.jump_press();pressed=i
			w.step(1./60.)
			if pressed>=0 and i==pressed+6:w.jump_release()
			minv=minf(minv,w.velocity.y)
		check(minv<-600.,"%s keeps a jump pressed just before landing" % hero)
	var d:=AionCampaignWorld.new();d.prewarm_art=false;d.begin("sheep");d.load_section("shore")
	d.ammunition=0;CampaignWeapons.equip(d,"heavy");d.invulnerable=0.;d.shield_charge=0.;d.damage_player()
	check(d.weapon=="pistol" and d.ammunition>0,"dying with a special over an empty pistol respawns with rounds")
	var tops:=[]
	for dt in [1./60.,1./30.,.05]:
		var v:=AionCampaignWorld.new();v.prewarm_art=false;v.begin("sheep");v.load_section("quay")
		v.enemies.clear();v.bullets.clear();v.invulnerable=99.
		v.player=Vector2(float(v.mount.x),v.floor_at(float(v.mount.x)));v.interact()
		for i in 60:v.step(1./60.)
		var start:=v.player.y;var top:=start
		v.jump_press()
		for i in int(1.2/dt):v.step(dt);top=minf(top,v.player.y)
		tops.append(start-top)
	check(bool(tops.size()==3) and absf(float(tops[1])-float(tops[0]))<1. and absf(float(tops[2])-float(tops[0]))<1.,"mounted jump height does not depend on frame rate")
	var w:=AionCampaignWorld.new();w.prewarm_art=false;w.begin("sheep");w.run_seed=7719;w.load_section("terrace")
	var warden: Dictionary={}
	for e in w.enemies:
		if CampaignWardens.applies(e):warden=e
	w.enemies.assign([warden]);CampaignWardens.prepare(w,warden)
	var x: float=float(warden.x)-150.
	w.player=Vector2(x,w.floor_at(x));w.facing=1;w.aim_direction=Vector2.RIGHT;w.invulnerable=99.
	CampaignWeapons.equip(w,"harpoon");w.ammunition=1
	w.attack_press();w.attack_release()
	for i in 60:
		warden.warden.phase="wait";warden.wait=9.;warden.recover=0.
		w.step(1./60.);w.player.x=x
	check(w.weapon=="harpoon" and w.ammunition==1,"the last special round that strikes closed armour comes back")

func button(name: String) -> Button:
	return g.ui.find_child(name,true,false) as Button

func touch(index: int,point: Vector2,down: bool) -> void:
	var e:=InputEventScreenTouch.new();e.index=index;e.position=root.get_final_transform()*point;e.pressed=down
	root.push_input(e)

func _process(_delta: float) -> bool:
	frame+=1
	if frame==3:
		var key:=CampaignProgress.daily_key()
		g.begin_new(key)
		var daily_hero:=g.world.character
		g.toggle_pause()
		button("CampaignRestart").pressed.emit()
		if g.menu_kind=="confirm_restart":g.confirm_restart()
		check(g.world.daily==key and g.world.character==daily_hero,"pause restart keeps the Route of the Day")
		g.world.state="dead";g.menu_kind="dead";g.build_ui()
		button("CampaignRestart").pressed.emit()
		check(g.world.daily==key,"dead-menu restart keeps the Route of the Day")
		g.begin_new()
		g.touch_mode=true;g.build_ui()
	if frame==5:
		var stick: Rect2=Rect2(g.stick.position,g.stick.size)
		touch(0,g.screen_transform*(stick.get_center()),true)
		var pause:=button("CampaignPause")
		var at:=pause.get_global_transform_with_canvas()*(pause.size*.5)
		touch(1,at,true);touch(1,at,false)
	if frame==7:
		check(g.menu_kind=="paused","second finger presses Pause while a thumb holds the stick")
		touch(0,Vector2.ZERO,false)
		g.close_menu()
	if frame==9:
		g.world.state="respawn"
		var stick: Rect2=Rect2(g.stick.position,g.stick.size)
		touch(2,g.screen_transform*(stick.get_center()+Vector2(40.,0.)),true)
	if frame==11:
		check(g.stick_touch==2 and g.stick.axis.x>.3,"a thumb placed on the stick during respawn steers")
		touch(2,Vector2.ZERO,false)
	if frame==13:
		check(g.stick_touch==-1,"lifting that thumb releases the stick")
		g.world.state="continue_offer";g.world.continue_remaining=10.;g.menu_kind="continue_offer";g.build_ui()
		g._process(12.)
		check(g.world.state=="continue_offer" and g.world.continue_remaining>9.,"a hidden-tab frame does not spend the Continue countdown")
		g.world.state="playing";g.menu_kind="";g.build_ui()
		g.saved.best_score=99999;g.new_best=false
		g.world.completed=true;g.world.score=10
		CampaignSave.save_checkpoint(g)
		check(not g.new_best,"a run below the overall Best is not a new best")
		g.world.score=100000
		CampaignSave.save_checkpoint(g)
		check(g.new_best,"a run above the overall Best is a new best")
	if frame==15:
		print("RESULT: %d play fix checks, %d failures" % [checks,failures])
		quit(1 if failures else 0)
	return false
