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
