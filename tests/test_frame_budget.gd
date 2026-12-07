## Headless CPU budget for the code that runs every frame in Mission 1 play.
## Each figure is the median of several identical, seeded runs. The limits are
## many times the cost measured on a slow, shared 4-core machine, so only an
## order-of-magnitude regression (a per-frame scan, a cache that stopped
## hitting, a rebuilt node tree) fails. Measured numbers are always printed.
extends SceneTree

const RUNS := 5
const FRAME := 1./60.
## Limits in microseconds.
const WORLD_STEP_LIMIT := 4000.
const PREVIEW_FULL_LIMIT := 10000.
const PREVIEW_CACHED_LIMIT := 1500.
const HUD_LIMIT := 2500.
const CAMERA_LIMIT := 400.
const AIM_LIMIT := 400.
const GAME_FRAME_LIMIT := 8000.
const VIEW_DRAW_LIMIT := 25000.
const FLOOR_RUNS_LIMIT := 150.

var checks := 0
var failures := 0

func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: "+label)

func _initialize() -> void:call_deferred("run")

func median(values: Array) -> float:
	var sorted:=values.duplicate()
	sorted.sort()
	return float(sorted[sorted.size()/2])

func budget(label: String,samples: Array,limit: float) -> void:
	var value:=median(samples)
	var spread:="min %.0f max %.0f"%[float(samples.min()),float(samples.max())]
	print("BUDGET %-28s median %8.1f us  (%s, limit %.0f us)"%[label,value,spread,limit])
	check(value<limit,"%s median %.1f us stays under %.0f us"%[label,value,limit])

func busy_world(section: String) -> AionCampaignWorld:
	var w:=AionCampaignWorld.new()
	w.prewarm_art=false
	w.begin("aion")
	w.run_seed=7719
	w.load_section(section)
	w.invulnerable=999.
	w.player.x=w.length()*.3
	return w

## Average cost of one world.step over four scripted seconds: walking right,
## firing two frames in three and jumping every 45 frames.
func world_step_sample(section: String) -> float:
	seed(41)
	var w:=busy_world(section)
	for i in 30:
		w.move_axis=Vector2.RIGHT;w.step(FRAME);w.pending_events.clear()
	var frames:=240
	var start:=Time.get_ticks_usec()
	for i in frames:
		w.move_axis=Vector2.RIGHT
		w.fire_held=i%3!=0
		if i%45==0:w.jump_press()
		elif i%45==8:w.jump_release(true)
		w.step(FRAME)
		w.pending_events.clear()
	return float(Time.get_ticks_usec()-start)/frames

func check_world_step() -> void:
	for section in ["water","terrace","roots"]:
		var samples:=[]
		for run in RUNS:samples.append(world_step_sample(section))
		budget("world.step "+section,samples,WORLD_STEP_LIMIT)

func aiming_world() -> AionCampaignWorld:
	var w:=AionCampaignWorld.new()
	w.prewarm_art=false
	w.begin("aion")
	w.run_seed=7719
	w.load_section("shore")
	w.invulnerable=999.
	CampaignGrenade.prepare(w)
	CampaignGrenade.step(w,.25)
	return w

func check_grenade_preview() -> void:
	var w:=aiming_world()
	check(CampaignGrenade.aiming(w),"The preview fixture is holding an aimed grenade")
	var full:=[]
	var cached:=[]
	for run in RUNS:
		# A changing aim misses the cache and simulates the whole arc each call.
		var calls:=40
		var start:=Time.get_ticks_usec()
		for i in calls:
			var angle:=lerpf(CampaignGrenade.ANGLE_MIN,CampaignGrenade.ANGLE_MAX,float(i)/calls)
			CampaignGrenade.choose_aim(w,1,angle,lerpf(CampaignGrenade.FORCE_MIN,CampaignGrenade.FORCE_MAX,float(i%7)/6.))
			CampaignGrenade.preview(w)
		full.append(float(Time.get_ticks_usec()-start)/calls)
		# A steady hand reuses the previous physical path.
		var previous:=CampaignGrenade.preview(w)
		start=Time.get_ticks_usec()
		for i in calls:previous=CampaignGrenade.preview(w,previous)
		cached.append(float(Time.get_ticks_usec()-start)/calls)
	check(not CampaignGrenade.preview(w).is_empty(),"The aimed grenade produces a preview")
	budget("CampaignGrenade.preview full",full,PREVIEW_FULL_LIMIT)
	budget("CampaignGrenade.preview cached",cached,PREVIEW_CACHED_LIMIT)

## The floor of a section is fixed, so its draw runs come from a per-chunk
## cache. A cached chunk must equal the freshly sampled one and cost almost nothing.
func check_floor_runs() -> void:
	var terrain:=RunnerTerrainView.new()
	var samples:=[]
	var same:=true
	for section in ["shore","canopy","causeway","arena"]:
		var w:=busy_world(section)
		for chunk in range(0,int(w.length()/RunnerTerrainView.RUN_CHUNK)):
			var fresh:=terrain.campaign_draw_runs(terrain.campaign_surface_strips(w,chunk*RunnerTerrainView.RUN_CHUNK,RunnerTerrainView.RUN_CHUNK))
			same=same and terrain.campaign_chunk_runs(w,chunk)==fresh and terrain.campaign_chunk_runs(w,chunk)==fresh
		samples.append(timed(func():
			for chunk in 6:terrain.campaign_chunk_runs(w,chunk),200))
	check(same,"Cached floor chunks equal freshly sampled runs in every section")
	var fork:=busy_world("fork_one")
	terrain.campaign_chunk_runs(fork,2)
	check(terrain._run_cache.is_empty() or terrain._run_key[1]!="fork_one","A fork floor follows its mechanisms and is never cached")
	budget("six cached floor chunks",samples,FLOOR_RUNS_LIMIT)

func timed(callable: Callable,calls: int) -> float:
	var start:=Time.get_ticks_usec()
	for i in calls:callable.call()
	return float(Time.get_ticks_usec()-start)/calls

func check_game_frame() -> void:
	root.size=Vector2i(844,390)
	var game:=AionCampaignGame.new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.audio_enabled=false
	game.touch_mode=true
	game.resize()
	seed(41)
	game.begin_new("2026-12-05")
	game.world.invulnerable=999.
	await process_frame
	await process_frame
	check(game.world.state=="playing" and game.menu_kind=="","The game fixture is in play")
	check(game.actions.size()==4 and is_instance_valid(game.hud_panel),"Touch controls and the HUD strip are built")
	var hud:=[]
	var camera:=[]
	var aim:=[]
	var frame:=[]
	var draw:=[]
	var drawn:=true
	for run in RUNS:
		hud.append(timed(game.update_hud,120))
		camera.append(timed(func():game.update_campaign_camera(FRAME),120))
		aim.append(timed(func():game.update_arcade_aim(FRAME),120))
		var frames:=60
		var start:=Time.get_ticks_usec()
		for i in frames:
			game.world.move_axis=Vector2.RIGHT
			game._process(FRAME)
		frame.append(float(Time.get_ticks_usec()-start)/frames)
		# The world view redraws through the real canvas notification.
		game.view.hero_marker={}
		var before:=Time.get_ticks_usec()
		game.view.queue_redraw()
		await process_frame
		draw.append(float(Time.get_ticks_usec()-before))
		drawn=drawn and not game.view.hero_marker.is_empty()
	budget("AionCampaignGame.update_hud",hud,HUD_LIMIT)
	budget("update_campaign_camera",camera,CAMERA_LIMIT)
	budget("update_arcade_aim",aim,AIM_LIMIT)
	budget("AionCampaignGame._process",frame,GAME_FRAME_LIMIT)
	check(drawn,"Every timed engine frame really ran the world view's _draw")
	budget("engine frame with view redraw",draw,VIEW_DRAW_LIMIT)
	game.queue_free()
	await process_frame

func run() -> void:
	check_world_step()
	check_grenade_preview()
	check_floor_runs()
	await check_game_frame()
	print("RESULT: %d frame budget checks, %d failures"%[checks,failures])
	quit(1 if failures else 0)
