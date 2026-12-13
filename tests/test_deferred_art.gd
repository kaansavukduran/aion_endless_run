## Web builds ship the endless-run sheets in a second pack. The front menu, the
## hero roster and every Mission 1 section must draw without any of them, and
## the endless run must wait for the pack, then start with its art.
extends SceneTree
const ROUTE := ["shore","quay","canopy","fork_one","fork_two","causeway","water","terrace","roots","relay","arena"]
const CAMPAIGN_SIDE := ["campaign_","m1_","mission_","hero_preview.gd","front_presentation.gd","pixel_interface.gd","workshop_art.gd","forge_item_bank.gd","forge_vehicle_art.gd"]
var checks:=0
var failures:=0
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: "+label)
func settle(frames:=3) -> void:
	for i in frames:
		await process_frame;await physics_frame
func _initialize() -> void:call_deferred("run")

func classification() -> void:
	var seen:={}
	for path in RunnerDeferredArt.PATHS:
		check(not seen.has(path),"Listed once: "+path);seen[path]=true
		check(FileAccess.file_exists(path) and FileAccess.file_exists(path+".import"),"Deferred sheet is an imported source file: "+path)
		check(RunnerDeferredArt.deferred(path) and not RunnerSourcePixels.hero_sheet(path),"Deferred sheet is not resident hero art: "+path)
	var sections: Dictionary=load(RunnerSourcePixels.SECTION_SHEETS).data.sections
	for id in sections:
		for path in sections[id]:check(not RunnerDeferredArt.deferred(str(path)),"Mission 1 warm-up list holds no deferred sheet: "+str(path))
	for name in DirAccess.get_files_at("res://scripts"):
		if not name.ends_with(".gd") or not CAMPAIGN_SIDE.any(func(prefix):return name.begins_with(prefix)):continue
		var source:=FileAccess.get_file_as_string("res://scripts/"+name)
		for path in RunnerDeferredArt.PATHS:
			var named:=RegEx.create_from_string("(?<![\\w-])"+path.get_file().replace(".","\\.")).search(source)!=null
			check(not named,"Campaign-side script does not name a deferred sheet: %s in %s"%[path.get_file(),name])
	var game_source:=FileAccess.get_file_as_string("res://scripts/game.gd")
	for path in RunnerDeferredArt.PATHS:check(not game_source.contains(path),"The boot scene does not preload deferred art: "+path)
	check(not RunnerDeferredArt.deferred("res://assets/polish-aion.png") and not RunnerDeferredArt.deferred("res://assets/aionverse-flora.png"),"Menu and campaign art stays in the first download")

func front_menu() -> void:
	for hero in ["aion","sheep","rabbit","eren","armadillo","frog"]:
		var cfg:=ConfigFile.new();cfg.set_value("prefs","character",hero);cfg.save("user://save.cfg")
		var game=load("res://main.tscn").instantiate();root.add_child(game);await settle(8)
		game.front.skip_intro();await settle(4)
		game.show_page("characters");await settle(4)
		for other in game.FRIENDS:
			game.select_character(other);await settle(3)
		game.show_page("main");await settle(3)
		game.open_subpage("help");await settle(2)
		game.queue_free();await settle(1)
	check(RunnerDeferredArt.early_reads.is_empty(),"Front menu and hero roster read no deferred sheet: "+str(RunnerDeferredArt.early_reads.keys()))

func campaign_tour() -> void:
	for hero in AionCampaignWorld.HEROES:
		var game:=AionCampaignGame.new();game.language="en";game.selected_hero=hero;root.add_child(game);await settle(2)
		game.world.begin(hero)
		game.options.text_scale=1.
		game.motion_enabled=true
		game.options.reduced_motion=false
		game.menu_kind="help"
		for topic in 5:
			game.help_step=topic;game.build_ui()
			var example: CampaignPresentation
			for child in game.column.get_children():
				if child is CampaignPresentation:example=child
			check(example!=null and example.topic_index==topic,"Controls displays the lesson for %s/%d"%[hero,topic])
			if example==null:continue
			var pose:=example.lesson_pose(.5)
			var action:=example.lesson_action(hero)
			for index in int(M1HeroArt.clip_spec(hero, action).frames):
				var registered:=M1HeroArt.metrics(hero,action,index)
				check(example.lesson_height(hero)>=-registered.offset.y, "One scale fits every cel of "+hero+" "+action)
			check(not str(pose.source_key).begins_with("runner-"), "Help never substitutes a legacy drawing: "+hero)
			check(pose.texture.get_width()>1 and pose.texture.get_height()>1,"Controls loads a visible pose without the Endless pack for %s/%d"%[hero,topic])
			if DisplayServer.get_name()!="headless":
				example.set_process(false)
				example.clock=.5
				example.queue_redraw()
				await process_frame
				await RenderingServer.frame_post_draw
				check(example.rendered_source==pose.source_key and example.rendered_frame==pose.source_frame,"Controls draws the registered lesson frame for %s/%d"%[hero,topic])
			if hero=="eren" and topic==4:
				for tick in 7:
					var actual:=example.lesson_pose(tick/6.)
					var canonical:=M1HeroArt.metrics(hero,"crouch_fire",tick%6)
					check(actual.source_key==canonical.source_key and actual.source_row==canonical.source_row and actual.source_frame==canonical.source_frame,"Eren demonstrates the installed charged-jump pose at tick %d"%tick)
		check(RunnerDeferredArt.early_reads.is_empty(),"Controls read no Endless sheet for "+hero+": "+str(RunnerDeferredArt.early_reads.keys()))
		game.world.state="playing";game.menu_kind="";game.build_ui()
		for id in ROUTE if hero=="aion" else ["shore"]:
			game.world.run_seed=4242;game.world.load_section(id)
			var steps:=mini(int(game.world.length()/90.),180)
			for f in steps:
				if game.world.section!=id:break
				game.world.player.x=minf(140.+f*90.,game.world.length()-140.);game.world.player.y=game.world.floor_at(game.world.player.x)
				game.world.invulnerable=999.;game.world.fire_held=f%3!=0;game.world.move_axis=Vector2.RIGHT
				if f%20==10:game.world.melee_time=.28
				await process_frame
		game.queue_free();await settle(1)
	check(RunnerDeferredArt.early_reads.is_empty(),"Every Mission 1 section and hero draws without a deferred sheet: "+str(RunnerDeferredArt.early_reads.keys()))

func endless_gate() -> void:
	var game=load("res://main.tscn").instantiate();root.add_child(game);await settle(6)
	game.front.skip_intro();game.character="aion";await settle(2)
	game.start_run();await settle(2)
	check(game.page=="run_art" and game.world.state=="ready","Without its pack the endless run waits on the download page")
	check(RunnerDeferredArt.state=="failed","A native build with no split pack reports a failure instead of hanging")
	check(game.menu_layer.find_child("RunArtRetry",true,false)!=null and game.menu_layer.find_child("RunArtBack",true,false)!=null,"The failure offers retry and a way back")
	game.cancel_run_art();await settle(2)
	check(game.page=="main" and game.world.state=="ready" and not game.pending_run.is_valid(),"Back returns to the main menu without starting")
	game.start_boss_practice(1);await settle(2)
	check(game.page=="run_art" and not game.world.practice,"Boss practice waits for the pack too")
	RunnerDeferredArt.state="downloading";game.rebuild();await settle(2)
	check(game.menu_layer.find_child("RunArtProgress",true,false)!=null,"A download in progress shows a progress bar")
	# The pack arrives: the pending action continues by itself.
	RunnerDeferredArt.simulate_missing=false
	RunnerDeferredArt.state="idle";game.retry_run_art();await settle(4)
	check(game.page=="" and game.world.state=="running" and game.world.practice,"Once mounted the pending boss practice starts")
	var decoded: int=game.deferred_sheets_loaded()
	check(decoded==RunnerDeferredArt.PATHS.size(),"Every deferred sheet decodes once mounted: %d/%d"%[decoded,RunnerDeferredArt.PATHS.size()])
	await settle(30)
	check(game.world.state in ["running","paused","fire","ice","bonk","fall"],"The endless run keeps playing with its art")
	game.queue_free();await settle(1)

func run() -> void:
	classification()
	RunnerDeferredArt.simulate_missing=true;RunnerDeferredArt.early_reads.clear()
	RunnerSourcePixels.sheets.clear();RunnerSourcePixels.recent.clear();RunnerFrameBank.frames.clear()
	await front_menu()
	await campaign_tour()
	await endless_gate()
	check(RunnerDeferredArt.available(),"Source tree: all deferred art is present")
	print("RESULT: %d deferred art checks, %d failures"%[checks,failures]);quit(1 if failures else 0)
