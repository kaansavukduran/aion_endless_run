extends SceneTree

## Each lesson uses viewport inputs, with the regular host tick run at 60 Hz.
const DT := 1. / 60.
var game: AionCampaignGame
var keys: Dictionary = {}
var cursor := Vector2.ZERO
var checks := 0
var failures := 0
var elapsed := 0.

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", message)
	return ok

func tick(count: int = 1) -> void:
	elapsed+=count*DT
	for i in count: game._process(DT)

func key(code: int, pressed: bool) -> void:
	if bool(keys.get(code, false)) == pressed: return
	keys[code] = pressed
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	root.push_input(event, true)

func tap(code: int) -> void:
	key(code, true)
	tick()
	key(code, false)

func move_to(x: float, max_steps: int = 320) -> void:
	var left := game.world.player.x > x
	var code := KEY_A if left else KEY_D
	key(code, true)
	for i in max_steps:
		if absf(game.world.player.x - x) <= 4. or (game.world.player.x > x) != left: break
		tick()
	key(code, false)
	tick()

func aim(point: Vector2) -> void:
	var screen: Vector2 = game.view.get_global_transform_with_canvas() * game.view.at(point - Vector2(0., game.view.camera_y))
	var event := InputEventMouseMotion.new()
	event.position = screen
	event.global_position = screen
	event.relative = screen - cursor
	cursor = screen
	root.push_input(event, true)
	tick()

func click(button: Button) -> void:
	var point: Vector2 = button.get_global_transform_with_canvas() * (button.size * .5)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)

func lesson(expected: String) -> bool:
	return check(game.workshop != null and game.workshop.lesson == expected,
		"%s δx=%.1f expected lesson %s, got %s" % [game.world.character,game.world.player.x,expected, null if game.workshop == null else game.workshop.lesson])

func quick_course(hero: String) -> bool:
	elapsed=0.
	move_to(218.)
	key(KEY_D,true)
	tap(KEY_SPACE)
	for i in 58:
		if game.workshop.lesson!="jump":break
		tick()
	key(KEY_D,false)
	if not lesson("aim"):return false
	move_to(477.)
	aim(game.workshop.marker)
	tap(KEY_F)
	tick(28)
	if not lesson("bomb"):return false
	move_to(game.workshop.marker.x-375.)
	aim(game.workshop.marker)
	key(KEY_G,true)
	tick(15)
	check(not game.view.grenade_preview.is_empty(),"Held grenade shows the real aiming arc during quick practice")
	key(KEY_G,false)
	tick(79)
	if not lesson("exit"):return false
	key(KEY_D,true)
	for i in 540:
		tick()
		if game.workshop==null:break
	key(KEY_D,false)
	return check(game.workshop==null and game.world.section=="shore" and game.world.character==hero,
		"Three actions lead to the selected hero's Mission 1 after %.1f seconds"%elapsed)

func fast_jump() -> void:
	move_to(215.)
	key(KEY_D,true)
	key(KEY_SHIFT,true)
	tap(KEY_SPACE)
	move_to(510.)
	key(KEY_SHIFT,false)
	check(game.workshop.lesson=="aim","A fast jump that clears the plank without planting on it still unlocks shooting")
	check(not FileAccess.file_exists("user://campaign.json"),"The practice jump does not save the mission")

func course(hero: String) -> bool:
	move_to(218.)
	key(KEY_D, true)
	tap(KEY_SPACE)
	for i in 58:
		if game.workshop.lesson != "jump": break
		tick()
	key(KEY_D, false)
	if not lesson("crawl"): return false
	key(KEY_S, true)
	move_to(657.)
	key(KEY_S, false)
	if not lesson("dash"): return false
	key(KEY_SHIFT, true)
	move_to(805.)
	key(KEY_SHIFT, false)
	if not lesson("aim"): return false
	move_to(920.)
	aim(game.workshop.marker)
	tap(KEY_F)
	tick(36)
	if not lesson("high"): return false
	move_to(1300.)
	aim(game.workshop.marker)
	tap(KEY_F)
	tick(34)
	if not lesson("punch"): return false
	move_to(1586.)
	aim(game.workshop.marker)
	tap(KEY_F)
	tick(27)
	if not lesson("bomb"): return false
	move_to(game.workshop.marker.x - 375.)
	aim(game.workshop.marker)
	tap(KEY_G)
	tick(100)
	if not lesson("rescue"): return false
	if hero == "aion":
		move_to(2152.)
		# Horizontal aim points the measured blade through the visible rope.
		aim(Vector2(2200., game.world.muzzle_offset().y))
	else:
		move_to(1985.)
		aim(Vector2(2200., -61.))
	tap(KEY_F)
	tick(50)
	if not lesson("gift"): return false
	move_to(float(game.world.npcs[0].x) - 10.)
	tick(66)
	move_to(game.workshop.marker.x)
	if not lesson("hero"): return false
	move_to(2520.)
	match hero:
		"aion":
			for i in 3:
				tap(KEY_SPACE)
				tick(7)
		"sheep": move_to(2690.)
		"rabbit", "eren", "frog":
			key(KEY_SPACE, true)
			tick(110)
			key(KEY_SPACE, false)
			tick(135)
			if hero == "frog":
				aim(game.workshop.marker)
				tap(KEY_E)
				tick(74)
				tap(KEY_E)
				tick(25)
			else:
				key(KEY_SHIFT, true)
				move_to(2730.)
				key(KEY_SHIFT, false)
		"armadillo":
			aim(game.workshop.marker)
			tap(KEY_E)
			tick(85)
	if not lesson("moving_fire"): return false
	move_to(game.workshop.marker.x-355.)
	aim(game.workshop.marker)
	key(KEY_F,true);tick(30);key(KEY_F,false)
	if not lesson("moving_fire"): return false
	aim(game.workshop.marker)
	key(KEY_D,true);tick(10);key(KEY_F,true);tick(28);key(KEY_F,false);key(KEY_D,false)
	return lesson("exit")

func advanced() -> void:
	move_to(CampaignWorkshop.WORKBENCH)
	tap(KEY_E)
	if not lesson("board"): return
	tap(KEY_E)
	tick(44)
	if not lesson("drive"): return
	move_to(3740.)
	if not lesson("dismount"): return
	tap(KEY_E)
	tick(44)
	if not lesson("equip"): return
	move_to(3865.)
	if not lesson("last_round"): return
	tap(KEY_F)
	tick(40)
	if not lesson("empty"): return
	move_to(4090.)
	aim(Vector2(4220., -34.))
	tap(KEY_F)
	tick(25)
	check(lesson("exit") and game.workshop.advanced_finished, "Advanced practice tracks physical dismount, new weapon, last round and punch")

func run() -> void:
	root.size = Vector2i(1152,648)
	var wide:=load("res://assets/workshop-paper.png") as Texture2D
	var tall:=load("res://assets/workshop-paper-portrait.png") as Texture2D
	check(wide.get_height()>=1024 and wide.get_width()>wide.get_height() and tall.get_width()>=1024 and tall.get_height()>tall.get_width(),"The notebook loads its two independently composed pages at native resolution")
	var studies: Image=load("res://assets/workshop-drawings.png").get_image()
	for source: Rect2 in [WorkshopArt.PLANK,WorkshopArt.BULLSEYE,WorkshopArt.BEACON,WorkshopArt.BENCH,WorkshopArt.DUMMY,WorkshopArt.BROKEN]:
		var marks:=studies.get_region(Rect2i(source)).get_used_rect().size
		check(marks.x>=275 and marks.y>=75,"Graphite drawing is visible at native density within its atlas window")
	var atlas := WorkshopArt.elder_texture().get_image()
	var size:=WorkshopArt.ELDER_CELL
	check(atlas.get_size() == Vector2i(size*4,size), "Elder uses four fixed-size animation cells")
	for frame in [0,1,2,3]:
		var pose:=atlas.get_region(Rect2i(frame*size,0,size,size))
		var support:=pose.get_region(Rect2i(0,WorkshopArt.ELDER_FLOOR-4,size,4)).get_used_rect()
		check(pose.get_used_rect().end.y==WorkshopArt.ELDER_FLOOR and support.position.x==89,
			"The planted sole keeps its floor and lateral anchor in Elder cel %d" % frame)
	check(WorkshopArt.elder_frame(.4,.4,false,true)==0 and WorkshopArt.elder_frame(.4,.4,true,true)==2, "Reduced motion uses the still Elder and the welcome uses its drawn greeting")
	for hero in AionCampaignWorld.HEROES:
		keys.clear()
		game = AionCampaignGame.new()
		game.selected_hero = hero
		game.workshop_on_ready = true
		root.add_child(game)
		game.set_process(false)
		await process_frame
		check(not FileAccess.file_exists("user://campaign.json"), "Practice entered without a campaign save")
		check(game.workshop.quick and game.world.length()==CampaignWorkshop.QUICK_LENGTH,"First launch uses the short three-action course")
		if hero == "aion":
			move_to(CampaignWorkshop.QUICK_EXIT+10.,540)
			check(game.world.player.x>=CampaignWorkshop.QUICK_EXIT and game.workshop!=null and game.workshop.lesson=="jump", "Walking to the lantern early keeps the marked lesson available at x %.1f" % game.world.player.x)
			check(not FileAccess.file_exists("user://campaign.json"), "An early walk through the workshop does not replace a checkpoint")
			game.begin_workshop()
			fast_jump()
			game.begin_workshop()
		if quick_course(hero):
			check(is_instance_valid(game.start_banner) and game.start_banner.visible,"The real workshop exit shows the mission title")
			check(game.start_banner.text==game.t("mission_start_banner"),"Mission title uses the selected language")
			check(game.t("mission_start_banner") in ["GÖREV 1 BAŞLA","MISSION 1 START"],"The localized title resolves")

			check(game.start_banner.mouse_filter==Control.MOUSE_FILTER_IGNORE,"The mission title leaves controls active")
			print("QUICK WORKSHOP ",hero," ",snappedf(elapsed,.1)," seconds")
			check(elapsed<=14.5,"The quick course fits the 14.5-second input budget for "+hero)
			check(game.world.ammunition == CampaignWeapons.PISTOL_START and game.world.grenades == 5 and game.world.score == 0, "Tutorial gains and spending stay out of the mission")
			tick(108)
			check(not game.start_banner.visible and game.world.state=="playing","The title clears automatically during play")
			game.toggle_pause()
			var save := FileAccess.get_file_as_string("user://campaign.json")
			var previous := game.world
			game.open_workshop_replay()
			check(game.world != previous and game.workshop != null and not game.workshop.quick,"Practice opens the full course in a separate world")
			if course(hero) and hero=="aion":
				advanced()
				check(game.ambient_key=="workshop","The full practice course has the Elder's original theme")
			game.finish_workshop()
			check(game.start_banner==null,"Returning from practice does not announce a new mission")
			check(game.world == previous and game.world.state == "paused" and save == FileAccess.get_file_as_string("user://campaign.json"),"Returning from practice preserves the waiting checkpoint")
			DirAccess.remove_absolute("user://campaign.json")
		game.queue_free()
		await process_frame
	print("RESULT: %d workshop checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
