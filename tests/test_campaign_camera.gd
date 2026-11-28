extends SceneTree

const APPROACHES := {"shore":2780.,"water":5020.,"roots":7480.,"relay":4230.}

var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: " + message)

func world_screen(game: AionCampaignGame, point: Vector2) -> Vector2:
	return game.view.at(point - Vector2(0., game.view.camera_y))

func scene_start(game: AionCampaignGame, section: String, x: float) -> void:
	game.release_all()
	game.world.load_section(section)
	game.world.player = Vector2(x, game.world.floor_at(x))
	game.world.velocity = Vector2.ZERO
	game.world.enemies.clear()
	game.world.gates.clear()
	game.world.objects.clear()
	game.world.hazards.clear()
	game.world.pending_events.clear()
	game.menu_kind = ""
	game.fade = -1.
	game.presentation_stage = ""
	game.boss_announced = section == "arena"
	game.update_hud()
	game.update_campaign_camera(0., true)

func press_walk(game: AionCampaignGame, pressed: bool) -> void:
	var direction := InputEventKey.new()
	direction.physical_keycode = KEY_D
	direction.keycode = KEY_D
	direction.pressed = pressed
	game._unhandled_input(direction)

func check_descent(game: AionCampaignGame, section: String) -> void:
	var lip := float(APPROACHES[section])
	scene_start(game, section, lip - 118.)
	var start := game.world.player
	press_walk(game, true)
	var visible_before_drop := false
	var point := Vector2.INF
	for frame in 52:
		game._process(1. / 60.)
		if game.world.player.x >= lip:
			break
		point = game.camera_landing
		if not point.is_finite():
			continue
		var landing := world_screen(game, point)
		var hero := world_screen(game, CampaignRoutes.foot(game.world))
		var limit := game.view.ground - 1. if game.touch_mode else game.view.scene_h - 20.
		visible_before_drop = visible_before_drop or (landing.x > 12. and landing.x < game.view.scene_w - 12. and landing.y <= limit and hero.x > 40. and hero.x < game.view.scene_w - 40. and hero.y - 77. >= game.camera_hud_edge() - 4.)
	check(game.world.player.x > start.x + 100., "Normal keyboard movement reaches the %s descent" % section)
	check(visible_before_drop and point.is_finite(), "%s landing is visible before the contact plane drops (%s, %s)" % [section, root.size, game.options.reduced_motion])
	press_walk(game, false)
	for frame in 90:game._process(1. / 60.)
	var stopped_camera := Vector2(game.view.camera_x,game.view.camera_y)
	for frame in 12:game._process(1. / 60.)
	check(stopped_camera.distance_to(Vector2(game.view.camera_x,game.view.camera_y)) < .12, "%s camera settles on release without alternating between frames" % section)

func check_arena(game: AionCampaignGame) -> void:
	scene_start(game, "arena", 2400.)
	game.world.boss.x = 2000.
	game.world.boss.y = game.world.floor_at(2000.)
	game.world.boss.engaged = true
	game.update_hud()
	game.update_campaign_camera(0., true)
	var pause_bounds := game.pause_button.get_global_rect()
	for x in [2000.,2300.,2580.,game.world.length()-170.]:
		game.world.boss.x = x
		game.world.boss.y = game.world.floor_at(x)
		game.update_campaign_camera(1. / 60.)
		var centre := world_screen(game, Vector2(x,float(game.world.boss.y)))
		var silhouette := AionCampaignGame.ARENA_CAMERA_BODY
		check(centre.x - silhouette.x >= 0. and centre.x + silhouette.x <= game.view.scene_w + 1., "Boss hull remains in view on both sides and near far edge: %s" % root.size)
		check(centre.y - silhouette.y >= game.camera_hud_edge() - 4., "The full final boss silhouette clears the anchored HUD: %s" % root.size)
	var hand := game.world.player + Vector2(M1CombatArt.placement(game.world).grip)
	var transform := game.view.get_global_transform_with_canvas()
	var delta := Vector2(170.,-65.)
	game.mouse_point = transform * (world_screen(game, hand) + delta)
	check(game.pointer_aim().distance_to(delta.normalized()) < .005, "Pointer and visible muzzle still share the rotated and panned viewport transform")
	check(game.pause_button.get_global_rect() == pause_bounds, "Camera framing does not move the anchored Pause control")

func check_continue(game: AionCampaignGame) -> void:
	scene_start(game, "water", 6000.)
	var supported := game.world.player
	game.world.recovery_view = Rect2(200.,-440.,1280.,500.)
	game.saved = game.world.snapshot()
	game.resume_saved()
	check(game.world.player.is_equal_approx(supported) and absf(world_screen(game,supported).y-game.view.ground) < 2., "Continue shows the restored lower shelf immediately after the aspect changes")
	game.world.mount.ridden = true
	game.world.player.y -= 42.
	game.update_campaign_camera(0., true)
	check(absf(world_screen(game,CampaignRoutes.foot(game.world)).y-game.view.ground) < 2., "Lower-route camera tracks a mounted vehicle's physical feet, not the saddle")

func run() -> void:
	var game := AionCampaignGame.new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.audio_enabled = false
	game.world.prewarm_art = false
	for shape in [Vector2i(393,873),Vector2i(873,393),Vector2i(1280,720)]:
		root.size = shape
		await process_frame
		game.touch_mode = shape != Vector2i(1280,720)
		game.resize()
		await process_frame
		check_continue(game)
		for reduced in [false,true]:
			game.options.reduced_motion = reduced
			for section in APPROACHES:check_descent(game,section)
			check_arena(game)
	game.queue_free()
	await process_frame
	print("RESULT: %d Mission 1 camera checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
