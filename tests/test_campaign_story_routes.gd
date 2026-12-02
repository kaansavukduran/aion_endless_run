extends SceneTree

var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + description)

func world_in(section: String) -> AionCampaignWorld:
	var w := AionCampaignWorld.new()
	w.begin("aion")
	w.load_section(section)
	w.state = "playing"
	return w

func first_signal() -> void:
	var w := world_in("shore")
	w.player = Vector2(855., w.floor_at(855.))
	var first: Dictionary = w.enemies.filter(func(e): return e.id == CampaignStory.FIRST_CROW)[0]
	check(first.kind == "crow" and CampaignStory.signal_crow(w).is_empty(), "The authored first crow owns the opening signal and its idle state is silent")
	w.enemies.assign([first])
	w.spawn_enemy("crow", 1000., -180., 940)
	var reserve: Dictionary = w.enemies.back()
	reserve.active = true
	w.enemy_shot(reserve)
	CampaignStory.step(w)
	check(CampaignStory.signal_crow(w).is_empty() and not w.discovered.has("story:signal"), "A later crow alone cannot send the opening code")
	w.enemies.pop_back()
	for i in 210:
		w.step_enemies(1. / 60.)
		if not CampaignStory.signal_crow(w).is_empty():
			CampaignStory.step(w)
			break
	check(CampaignStory.signal_crow(w).get("id") == CampaignStory.FIRST_CROW and w.discovered.has("story:signal"), "The ordinary attack windup drives both the prop and the persistent clue")

	var shelter: Rect2 = CampaignRoutes.SHELTERS.shore.front()
	var hit_x := shelter.get_center().x
	w.player = Vector2(hit_x, w.floor_at(hit_x))
	first.home = Vector2(hit_x, -185.)
	first.x = hit_x
	first.y = -185.
	first.windup = 0.
	first.wait = 0.
	w.step_enemies(1. / 60.)
	for i in 90:
		w.step_enemies(1. / 60.)
		if first.has("roof_deflection"):
			break
	var contact: Vector2 = first.get("roof_deflection", Vector2.INF)
	check(contact.is_finite() and is_equal_approx(contact.y, shelter.position.y), "The physical deflection emits a cue at the exact collision deck")
	check(is_zero_approx(float(first.dive)) and CampaignStory.signal_crow(w).is_empty(), "Deflection stops the real attack and extinguishes the active cabinet signal")
	var deflection_y: float = first.y
	w.step_enemies(1. / 60.)
	check(float(first.y) < deflection_y and absf(deflection_y - float(first.y)) < 8., "The deflected crow rebounds from the roof without snapping back to flight height")

func committed_dive() -> void:
	var w := world_in("shore")
	w.enemies.clear()
	w.spawn_enemy("crow", 980., -185., 941)
	var crow: Dictionary = w.enemies.front()
	var initial := Vector2(820., w.floor_at(820.))
	w.player = initial
	w.invulnerable = 0.
	w.shield_charge = 0.
	crow.wait = 0.
	w.step_enemies(1. / 60.)
	var mark := initial + CampaignEnemies.CROW_DIVE_OFFSET
	check(crow.get("dive_aim") == mark and int(crow.facing) == -1, "Windup commits to the original target and faces down the marked line")
	var restored := AionCampaignWorld.new()
	check(restored.restore(w.snapshot()) and restored.enemies.front().get("dive_aim") == mark, "An exact Continue keeps the warned dive location")

	w.move_axis = Vector2.LEFT
	for frame in 34: w.step(1. / 60.)
	w.move_axis = Vector2.ZERO
	for frame in ceili(CampaignEnemies.CROW_WARNING_SECONDS * 60.) - 32:
		w.step_enemies(1. / 60.)
	check(crow.get("dive_target") == mark and int(crow.facing) == -1, "Moving away after the warning does not redirect the live dive")
	for frame in ceili(CampaignEnemies.CROW_DIVE_SECONDS * 30.) + 1:
		w.step_enemies(1. / 60.)
	check(w.player.x < initial.x - 95. and w.state == "playing" and w.hp == 1 and not CampaignEnemies.crow_descending(crow), "Ordinary left input escapes the real descending strike")
	w.player = Vector2(float(crow.x), float(crow.y)) - CampaignEnemies.CROW_DIVE_OFFSET
	for frame in 19:
		w.step_enemies(1. / 60.)
	check(w.state == "playing" and w.hp == 1, "The retreat arc gives the player a safe counterattack window")

	var saved_crow: Dictionary = restored.enemies.front()
	saved_crow.erase("dive_aim")
	restored.player = initial
	restored.invulnerable = 0.
	restored.shield_charge = 0.
	restored.step_enemies(1. / 60.)
	check(saved_crow.get("dive_aim") == mark, "A 0.58.9 windup without a cue acquires its aim on resume")
	for frame in 90:
		restored.step_enemies(1. / 60.)
		if restored.state == "dying": break
	check(restored.state == "dying" and restored.hp == 0, "Standing inside the marked strike still takes the real hit")

func crow_pair() -> AionCampaignWorld:
	var w := world_in("shore")
	w.enemies.clear()
	w.player = Vector2(1930., w.floor_at(1930.))
	w.invulnerable = 20.
	w.spawn_enemy("crow", 2130., -150., 970)
	w.spawn_enemy("crow", 2120., -165., 971)
	for bird: Dictionary in w.enemies: bird.wait = 0.
	return w

func crow_schedule() -> void:
	const DT := 1. / 120.
	var w := crow_pair()
	w.recovery_view = Rect2(1740., -280., 570., 460.)
	var lead: Dictionary = w.enemies[0]
	var follower: Dictionary = w.enemies[1]
	w.step_enemies(DT)
	check(is_equal_approx(float(lead.windup), .90) and is_zero_approx(float(follower.windup)), "Two ready crows share one 0.90-second visible warning")
	var release_frame := -1
	var descent_end_frame := -1
	var next_warning := -1
	var max_committed := 0
	var saved_during_gap: Dictionary = {}
	for frame in 350:
		w.step_enemies(DT)
		max_committed = maxi(max_committed, w.enemies.filter(func(e): return CampaignEnemies.crow_committed(e)).size())
		if release_frame < 0 and float(lead.get("dive",0.)) > 0.:
			release_frame = frame + 1
			check(is_equal_approx(float(lead.dive_duration),.95), "The complete descent and return use the new 0.95-second duration")
		if release_frame >= 0 and descent_end_frame < 0 and not CampaignEnemies.crow_descending(lead):
			descent_end_frame = frame + 1
			saved_during_gap = w.snapshot()
		if float(follower.windup) > 0.:
			next_warning = frame + 1
			break
	check(release_frame > 0 and absf(float(release_frame)*DT - .90) <= DT, "The first real release leaves the full 0.90 seconds of anticipation")
	check(max_committed == 1 and next_warning > descent_end_frame and float(next_warning-descent_end_frame)*DT >= .45, "No second commitment starts until both return and the 0.45-second spacing are clear")
	var copy := AionCampaignWorld.new()
	check(copy.restore(saved_during_gap), "The transition between crow attacks restores through the actual encounter save")
	var saved_lead: Dictionary = copy.enemies[0]
	var saved_follower: Dictionary = copy.enemies[1]
	check(is_equal_approx(float(saved_lead.get("crow_gap",0.)),.45), "The exact save retains the remaining flock spacing")
	for frame in 48: copy.step_enemies(DT)
	check(is_zero_approx(float(saved_follower.windup)), "Continue cannot skip the saved delay while the first bird returns")
	for frame in 22: copy.step_enemies(DT)
	check(float(saved_follower.windup) > 0., "The waiting crow can warn once the saved spacing is over")

	var legacy := crow_pair()
	var old_warning: Dictionary = legacy.enemies[0]
	var committed: Dictionary = legacy.enemies[1]
	old_warning.windup = .30
	CampaignEnemies.aim_crow_dive(legacy, old_warning)
	legacy.enemy_shot(committed)
	var older := AionCampaignWorld.new()
	check(older.restore(legacy.snapshot()), "A save with two older commitments still opens")
	older.step_enemies(DT)
	check(not CampaignEnemies.crow_committed(older.enemies[0]) and CampaignEnemies.crow_descending(older.enemies[1]), "Restore deterministically keeps the in-progress descent and clears the surplus older warning")

func crow_visibility_and_reentry() -> void:
	const DT := 1. / 120.
	var w := crow_pair()
	var hidden: Dictionary = w.enemies[0]
	var seen: Dictionary = w.enemies[1]
	seen.x = 2000.
	w.recovery_view = Rect2(1790., -230., 290., 400.)
	w.step_enemies(DT)
	check(is_zero_approx(float(hidden.windup)) and float(seen.windup) > 0., "The visible ready bird gets the turn even when an earlier offscreen bird is in attack range")
	var exit := crow_pair()
	exit.enemies.pop_back()
	exit.recovery_view = Rect2(1790., -230., 290., 400.)
	for frame in 24: exit.step_enemies(DT)
	check(is_zero_approx(float(exit.enemies[0].windup)), "Horizontal range alone never attaches a warning outside the actual view")
	exit.recovery_view = Rect2(1740., -280., 570., 460.)
	exit.step_enemies(DT)
	check(float(exit.enemies[0].windup) > 0., "When the camera shows both bird and target, the warning can start normally")
	var demo := crow_pair()
	demo.recovery_view = Rect2()
	demo.step_enemies(DT)
	check(float(demo.enemies[0].windup) > 0., "A headless/demo view uses the bounded local targeting fallback")

	var e: Dictionary = exit.enemies[0]
	var mark := exit.player
	for frame in 130:
		exit.step_enemies(DT)
		if CampaignEnemies.crow_descending(e): break
	check(CampaignLives.crow_danger(exit,mark), "The original target is part of the incoming swept path during respawn analysis")
	exit.state = "respawn_pending"
	CampaignLives.start_entry(exit,Rect2(1610.,-330.,784.,490.))
	check(exit.state == "respawn" and not CampaignLives.crow_danger(exit,exit.entry_to) and exit.entry_to.distance_to(mark)>150., "The actual life entry chooses supported ground outside the remaining swept strike")

func lower_copy() -> void:
	var w := world_in("canopy")
	w.player = Vector2(CampaignStory.PLATE_X, w.floor_at(CampaignStory.PLATE_X))
	w.notice = "arc_checkpoint"
	w.notice_time = 1.
	CampaignStory.step(w)
	check(w.notice == "story_top" and w.notice_time == CampaignStory.NOTICE_SECONDS, "A read plate replaces the brief checkpoint line and displays for its full reading time")
	w.load_section("terrace")
	w.player = Vector2(CampaignStory.PLATE_X, w.floor_at(CampaignStory.PLATE_X))
	w.notice = "story_pump"
	w.notice_time = 1.
	CampaignStory.step(w)
	check(w.discovered.has("story:top") and w.discovered.has("story:terrace"), "Canopy and Terrace plates save distinct messages")
	check(w.notice == "story_pump", "Reading a plate does not interrupt a live keeper message")
	w.load_section("roots")
	w.player = Vector2(CampaignStory.PLATE_X, w.floor_at(CampaignStory.PLATE_X))
	CampaignStory.step(w)
	check(w.discovered.has("story:roots") and not w.discovered.has("story:roots_secret"), "The Roots entrance plate leaves the maintenance copy undiscovered")
	var approach_x := float(CampaignGround.BRANCH_ZONES.roots.x) - 15.
	w.player = Vector2(approach_x, w.floor_at(approach_x))
	CampaignStory.step(w)
	check(not w.discovered.has("story:roots_secret"), "The lower maintenance copy waits for the player to enter the actual dark lane")
	var copy_x := CampaignStory.ROOT_COPY_X
	var platforms := w.platforms.filter(func(deck): return deck.position.x <= copy_x and deck.end.x >= copy_x and deck.position.y < 0.)
	w.player = Vector2(copy_x, platforms.front().position.y)
	CampaignStory.step(w)
	check(w.grounded() and not w.discovered.has("story:roots_secret"), "Crossing the actual roof does not read the lower plate")
	w.player = Vector2(copy_x, w.floor_at(copy_x))
	w.velocity = Vector2.ZERO
	var secrets := CampaignStory.secret_count(w)
	CampaignStory.step(w)
	check(w.grounded() and not w.discovered.has("story:roots_secret"), "The closed cover conceals the floor clue")
	var cover := Vector2(CampaignContent.ROOT_COVER_X, w.floor_at(CampaignContent.ROOT_COVER_X) - 35.)
	CampaignContent.hit_object(w,cover,2)
	CampaignStory.step(w)
	check(w.grounded() and w.discovered.has("story:roots_secret"), "Opening the cover reveals the maintenance copy on the actual dark floor")
	var note := CampaignStory.latest_note(w, "en")
	check(note.contains("sealed later") and CampaignStory.latest_note(w, "tr").contains("sonradan"), "The map shows the actual lower discovery in both languages")
	CampaignStory.step(w)
	check(CampaignStory.secret_count(w) == secrets + 1, "Returning through the lower lane counts this discovery only once")
	var reopened := AionCampaignWorld.new()
	check(reopened.restore(w.snapshot()) and CampaignStory.latest_note(reopened, "en") == note, "The lower copy survives the exact Continue snapshot")

func pump_retry() -> void:
	var w := world_in("fork_one")
	w.player = Vector2(CampaignRoutes.PUMP_X, CampaignRoutes.LOWER_FLOOR)
	check(CampaignRoutes.pump_frame(w, false) == 0 and w.interact() and not CampaignRoutes.pump_open(w), "Inspecting a missing coupler leaves the pump off")
	w.collect({"id": CampaignRoutes.TECHNICIAN_ID + ":supply", "kind": "relay_part"})
	check(CampaignRoutes.pump_frame(w, false) == 1 and w.interact(), "The actual collected coupler primes the pump and the ordinary action starts it")
	check(CampaignRoutes.pump_frame(w, false) == 2 and CampaignRoutes.DRY_CACHE_DECK in w.platforms, "Reduced motion shows a stable running frame plus the real service shelf")
	w.invulnerable = 0.
	w.shield_charge = 0.
	w.damage_player("shot")
	for i in 90: w.step(1. / 60.)
	check(w.attempts_remaining < CampaignLives.ATTEMPTS and CampaignRoutes.pump_open(w), "An actual lost life preserves the opened pump")
	var restored := AionCampaignWorld.new()
	check(restored.restore(w.snapshot()) and CampaignRoutes.pump_frame(restored, false) == 2 and restored.floor_at(CampaignRoutes.DRY_EXIT_X) == CampaignRoutes.DRY_FLOOR, "A Continue preserves the pump animation state and the traversable dry exit")

func repair_and_isolate() -> void:
	var w:=world_in("shore")
	var x:=CampaignStory.LANTERN_X
	w.player=Vector2(x,w.floor_at(x))
	CampaignContent.hit_object(w,w.player-Vector2(0.,35.),3)
	check(not w.activated.has(CampaignStory.LANTERN_ID),"A passing shot cannot trip the first lantern's repair action")
	check(CampaignRoutes.context_action(w)=="arc_splice_lantern" and w.interact(),"The grounded context action repairs the actual first lantern")
	var lamp: Dictionary=w.objects.filter(func(o):return o.id==CampaignStory.LANTERN_ID).front()
	check(lamp.active and w.discovered.has("story:lantern_repaired") and not w.interact(),"The repair lights the actual lamp and is saved once")
	var restored:=AionCampaignWorld.new()
	check(restored.restore(w.snapshot()) and restored.activated.has(CampaignStory.LANTERN_ID) and restored.discovered.has("story:lantern_repaired"),"Continuing preserves the repaired lamp and its clue")
	w.load_section("relay")
	x=CampaignStory.relay_switch_x(w)
	w.player=Vector2(x,w.floor_at(x))
	check(CampaignRoutes.context_action(w)=="arc_isolate_signal" and w.interact(),"The relay switch is reachable on foot through the existing action")
	check(w.activated.has(CampaignStory.RELAY_SWITCH_ID) and w.discovered.has("story:relay_signal"),"The switch writes its physical state and forged-order clue")
	w.begin("armadillo");w.load_section("shore")
	w.player=Vector2(CampaignStory.LANTERN_X,0.)
	w.move_axis=Vector2.RIGHT
	check(w.interact() and w.roll_charges==2 and not w.activated.has(CampaignStory.LANTERN_ID),"Moving Doğukan keeps his roll input beside the repairable lantern")

func run() -> void:
	first_signal()
	committed_dive()
	crow_schedule()
	crow_visibility_and_reentry()
	lower_copy()
	pump_retry()
	repair_and_isolate()
	print("RESULT: %d campaign story and route checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
