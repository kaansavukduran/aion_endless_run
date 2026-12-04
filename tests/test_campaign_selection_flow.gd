extends SceneTree

var checks := 0
var failures := 0
var last_pointer := Vector2.ZERO

func check(ok: bool,message: String) -> void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: "+message)

func _initialize() -> void:call_deferred("run")

func settle() -> void:
	for _i in 4:await process_frame

func key(code: Key,pressed: bool=true) -> void:
	var event:=InputEventKey.new();event.keycode=code;event.physical_keycode=code;event.pressed=pressed
	root.push_input(event,true)

func pointer(at: Vector2) -> void:
	var event:=InputEventMouseMotion.new();event.position=at;event.global_position=at
	event.relative=at-last_pointer;last_pointer=at
	root.push_input(event,true)

func click(button: Button) -> void:
	var at: Vector2=button.get_global_transform_with_canvas()* (button.size*.5)
	pointer(at)
	for pressed in [true,false]:
		var event:=InputEventMouseButton.new();event.position=at;event.global_position=at;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=pressed
		root.push_input(event,true)

func check_centre_aim(game: AionCampaignGame) -> void:
	game.set_process(false)
	for hero in AionCampaignWorld.HEROES:
		game.world.character=hero;game.world.player=Vector2(400.,-140.)
		game.world.velocity.y=0.;game.world.air_time=.24
		for facing in [-1,1]:
			game.world.facing=facing;game.world.aim_direction=Vector2(facing,0.)
			game.mouse_point=game.view.get_global_transform_with_canvas()*game.view.at(game.world.player+Vector2(4.,-83.))
			check(game.pointer_aim().x>0.,"Pointer near the body aims toward the same side before and after mirroring: "+hero)

func actual_pointer_crouch(g) -> void:
	if g.menu_kind=="briefing":
		click(g.ui.find_child("CampaignBegin",true,false));await settle()
	for _step in 12:
		if g.menu_kind!="help":break
		for example in g.ui.find_children("*","Control",true,false):
			if example is CampaignPresentation and example.is_visible_in_tree():
				check(example.rendered_source.begins_with("mission-hero-"),"Normal newhero Help draws its actual identity: topic "+str(example.topic_index))
		click(g.ui.find_child("CampaignGo",true,false));await settle()
	var deadline: int=Time.get_ticks_msec()+10000
	while (g.presentation_stage!="" or g.world.state!="playing") and Time.get_ticks_msec()<deadline:await process_frame
	check(g.menu_kind=="" and g.world.state=="playing","The real campaign UI reaches a live actor for the pointer/crouch regression")
	if g.world.state!="playing":return
	key(KEY_F);key(KEY_D)
	deadline=Time.get_ticks_msec()+6000
	while g.world.player.x<340. and g.world.state=="playing" and Time.get_ticks_msec()<deadline:
		pointer(g.view.get_global_transform_with_canvas()*g.view.at(g.world.player+Vector2(300,-38)))
		await process_frame
	key(KEY_D,false)
	check(g.world.player.x>=340. and g.world.hp>0,"Normal movement and fire create room for both backpedal directions")
	for direction in [1,-1]:
		key(KEY_S,false)
		pointer(g.view.get_global_transform_with_canvas()*g.view.at(g.world.player+Vector2(direction*300,-38)))
		deadline=Time.get_ticks_msec()+3000
		while g.world.aim_direction.x*direction<.8 and g.world.state=="playing" and Time.get_ticks_msec()<deadline:await process_frame
		var move: Key=KEY_A if direction==1 else KEY_D
		var shots: int=g.world.shots
		var until: float=g.world.time+.55
		var frames: Dictionary={};var observed:=0;var aim_preserved:=true;var gait_correct:=true
		var accepted: Dictionary={}
		for frame in 6:
			var cel: Dictionary=M1HeroArt.metrics(g.world.character,"crouch_walk_back",frame)
			accepted[str(cel.source_key)+":"+str(cel.source_row)]=true
		key(KEY_S);key(move)
		deadline=Time.get_ticks_msec()+6000
		while g.world.time<until and g.world.state=="playing" and Time.get_ticks_msec()<deadline:
			pointer(g.view.get_global_transform_with_canvas()*g.view.at(g.world.player+Vector2(direction*300,-38)))
			if g.world.crouching() and g.world.grounded() and absf(g.world.velocity.x)>10.:
				observed+=1;aim_preserved=aim_preserved and g.world.aim_direction.x*direction>.8
				var marker: Dictionary=g.view.hero_marker
				if not marker.is_empty():
					var source: String=str(marker.source)+":"+str(marker.row)
					gait_correct=gait_correct and accepted.has(source)
					frames[int(marker.frame)]=true
			await process_frame
		key(move,false);key(KEY_S,false)
		check(observed>0 and aim_preserved,"Actual pointer + S + opposite movement preserves aim: "+str(direction))
		check(gait_correct and frames.size()>=2,"Actual rendered low backpedal gait advances through authored frames: "+str(direction))
		check(g.world.shots>shots,"Actual fire continues through pointer-locked crouch backpedal: "+str(direction))
	key(KEY_F,false)

func check_six_previews() -> void:
	for hero in ["aion","sheep","rabbit","eren","armadillo","frog"]:
		var preview:=RunnerHeroPreview.new();preview.hero=hero;preview.size=Vector2(180,130);root.add_child(preview)
		for state in ["idle","focus","select","launch"]:
			preview.set_select_state(state);preview.clock=.27;preview.set_paused(true)
			await settle()
			check(preview.rendered_frame==preview.current_frame(),hero+" "+state+" renders the active clip frame")
			check(not preview.rendered_pose.is_empty() and preview.rendered_pose.texture.get_size().x>0.,hero+" "+state+" supplies an actual body texture")
		if hero in ["armadillo","frog"]:
			preview.set_select_state("");preview.action="ability";preview.clock=1.22;await settle()
			var authored: Dictionary=M1HeroArt.metrics(hero,"skill",preview.current_frame())
			check(str(preview.playback_spec().body_action)=="skill" and str(preview.rendered_pose.source_key)==str(authored.source_key) and int(preview.rendered_pose.source_row)==int(authored.source_row) and int(preview.rendered_pose.source_frame)==int(authored.source_frame),hero+" help renders its actual authored skill atlas, row and frame")
			var frame: int=preview.current_frame();preview.step_frame();preview.set_paused(false);preview.set_paused(true)
			check(str(preview.playback_spec().body_action)=="skill" and preview.current_frame()==frame+1,hero+" stepping and resume preserve the active skill clip")
			check(RunnerFrontText.ability("tr",hero)!=RunnerFrontText.ability("en",hero),hero+" has localized skill descriptions")
		preview.free()

func run() -> void:
	await check_six_previews()
	var preview:=RunnerHeroPreview.new();preview.size=Vector2(180,130);preview.set_select_state("focus");root.add_child(preview)
	await settle()
	while preview.current_frame()<2:await process_frame
	preview.set_paused(true)
	var frozen: int=preview.current_frame()
	var frozen_clock: float=preview.clock
	await settle()
	check(preview.current_frame()==frozen and preview.clock==frozen_clock,"Pausing an attached preview preserves its visible nonzero frame and clock")
	check(preview.rendered_frame==frozen,"Renderer draws the frozen frame rather than jumping to zero")
	check(preview.step_frame()==posmod(frozen+1,int(preview.playback_spec().frames)),"Step starts from the actual paused clip frame")
	await settle()
	check(preview.rendered_frame==preview.manual_frame,"Frame step reaches the renderer")
	var stepped: int=preview.current_frame()
	preview.set_paused(false)
	while preview.current_frame()==stepped:await process_frame
	check(preview.manual_frame==-1 and preview.current_frame()!=stepped,"Resume clears manual stepping and advances from the held frame")
	preview.set_select_state("launch");preview.clock=.26;preview.set_paused(true)
	var launch_frozen: int=preview.current_frame();await settle()
	check(launch_frozen==2 and preview.rendered_frame==launch_frozen,"Pausing a one-shot launch preserves the current rendered frame")
	preview.step_frame(999)
	check(preview.current_frame()==int(preview.playback_spec().frames)-1,"One-shot stepping clamps at its actual last frame")
	preview.step_frame(-999)
	check(preview.current_frame()==0,"One-shot stepping clamps at its first frame")
	preview.free()

	var game=load("res://scripts/game.gd").new();root.add_child(game);current_scene=game
	await settle();game.front.skip_intro();game.front.stop_demo();game.motion=true;game.interface_options.reduced_motion=false;game.rebuild();await settle()
	check(game.FRIENDS==["aion","sheep","rabbit","eren","armadillo","frog"],"The current roster keeps the original four identities followed by the two new heroes")
	check(game.page=="characters","Fresh install opens directly on the six portraits")
	check(game.ui.find_child("StartRun",true,false)==null,"Arcade entrance exposes no retired game mode")
	check(game.menu_layer.find_children("Select_*","Button",true,false).size()==6,"All six portraits are visible at once")
	for hero in game.FRIENDS:
		var choice: Button=game.menu_layer.find_child("Select_"+hero,true,false)
		check(is_instance_valid(choice) and choice.is_visible_in_tree(),hero+" is reachable without paging")
		if not is_instance_valid(choice):continue
		click(choice);await settle()
		var image: RunnerHeroPreview=game.pixel_ui.roster_previews[hero]
		check(game.character==hero and image.select_state=="select",hero+" is selected by its actual portrait click")
		image.set_paused(true);image.clock=.18;image.queue_redraw();await settle()
		check(str(image.rendered_pose.get("source_key",""))=="m1-selection-portraits","Portrait uses its dedicated sprite sheet "+hero)
		check(image.current_frame()==2,"Selected portrait renders its closed-eye cel "+hero)
		var source: Rect2=image.rendered_pose.source_rect
		var card: Control=image.get_parent()
		check(is_equal_approx(source.size.aspect(),image.size.aspect()) and absf(image.position.x+image.size.x*.5-card.size.x*.5)<=1. and image.position.y==2.,"Portrait is centered in the card without stretching: "+hero)
		image.set_paused(false)
	var selected: String=game.character
	var other: Button=game.menu_layer.find_child("Select_aion",true,false)
	other.grab_focus();await settle()
	pointer(other.get_global_transform_with_canvas()*(other.size*.5));await settle()
	check(other.has_focus() and game.character==selected,"Hover and focus keep the current hero selection")
	click(game.menu_layer.find_child("ConfirmHero",true,false))
	check(current_scene!=game and current_scene.get("selected_hero")==selected,"A normal Play click opens the selected hero's first workshop")
	if current_scene==game:
		game.free();quit(1);return
	check(current_scene.world.state=="playing" and current_scene.world.section==CampaignWorkshop.SECTION,"The first workshop frame is playable")
	check(not FileAccess.file_exists("user://campaign.json"),"The first workshop does not write a campaign checkpoint")
	await settle()
	click(current_scene.ui.find_child("WorkshopGo",true,false))
	check(current_scene.world.state=="playing" and current_scene.world.section=="shore" and current_scene.menu_kind=="","Start mission enters the first playable shore frame")
	check(current_scene.world.notice=="story_hero_"+selected,"The chosen hero's opening line is shown during playable Mission 1")
	for _i in 3:key(KEY_ENTER);key(KEY_ENTER,false)
	await settle()
	var campaigns:=0
	for child in root.get_children():
		if child.get_script()==load("res://scripts/campaign_game.gd"):campaigns+=1
	check(campaigns==1,"Repeated confirmation creates exactly one campaign")
	await actual_pointer_crouch(current_scene)
	var checkpoint: Dictionary=current_scene.world.snapshot()
	current_scene.free()
	var checkpoint_file:=FileAccess.open("user://campaign.json",FileAccess.WRITE)
	checkpoint_file.store_string(JSON.stringify(checkpoint));checkpoint_file.close()
	var previous_settings:=ConfigFile.new()
	previous_settings.load("user://save.cfg")
	previous_settings.set_value("prefs","workshop_revision",1)
	previous_settings.save("user://save.cfg")
	game=load("res://scripts/game.gd").new();root.add_child(game);current_scene=game;await settle()
	game.front.skip_intro();game.front.stop_demo();game.motion=true;game.rebuild();await settle()
	check(game.page=="characters","An existing campaign still opens directly on the portraits")
	var continue_button: Button=game.menu_layer.find_child("ContinueCampaign",true,false)
	check(is_instance_valid(continue_button),"A valid saved campaign exposes Continue")
	var checkpoint_details: Label=game.menu_layer.find_child("CheckpointDetails",true,false)
	check(is_instance_valid(checkpoint_details) and checkpoint_details.text.contains(game.character_name(str(checkpoint.character))) and checkpoint_details.text.contains(AionCampaignText.word(game.language,str(checkpoint.checkpoint))),"The roster names the saved hero and section")
	click(continue_button)
	check(current_scene!=game and game.campaign_started,"Continue completes immediately without waiting for the launch clip")
	await settle()
	check(current_scene.resume_on_ready and current_scene.world.character==str(checkpoint.character),"Quick Continue uses the same selected checkpoint flow")
	var resumed:=current_scene as AionCampaignGame
	resumed.toggle_pause()
	await settle()
	var before_restart:=FileAccess.get_file_as_string("user://campaign.json")
	click(resumed.menu.find_child("CampaignRestart",true,false))
	await settle()
	check(resumed.menu_kind=="confirm_restart" and resumed.world.state=="paused","Restart asks for confirmation and holds gameplay")
	key(KEY_ESCAPE);key(KEY_ESCAPE,false)
	await settle()
	check(resumed.menu_kind=="paused" and FileAccess.get_file_as_string("user://campaign.json")==before_restart,"Dismissing restart keeps the paused mission and its checkpoint")
	current_scene.free()

	game=load("res://scripts/game.gd").new();root.add_child(game);current_scene=game;await settle()
	game.front.skip_intro();game.front.stop_demo();game.motion=false;game.rebuild();await settle()
	var saved_before:=FileAccess.get_file_as_string("user://campaign.json")
	click(game.menu_layer.find_child("ConfirmHero",true,false))
	check(current_scene!=game and game.campaign_started,"Roster Play starts a new run despite a saved checkpoint")
	check(current_scene.world.section==CampaignWorkshop.SECTION and current_scene.menu_kind=="" and current_scene.world.player.x==140.,
		"Starting again includes the playable workshop")
	check(FileAccess.get_file_as_string("user://campaign.json")==saved_before,"Returning to training keeps an existing checkpoint until Start mission")
	await settle()
	var fresh:=current_scene as AionCampaignGame
	click(fresh.ui.find_child("WorkshopGo",true,false))
	await settle()
	check(fresh.menu_kind=="confirm_restart" and fresh.workshop!=null and FileAccess.get_file_as_string("user://campaign.json")==saved_before,"Starting a different hero waits for confirmation before replacing the save")
	click(fresh.menu.find_child("CampaignCancelRestart",true,false))
	await settle()
	check(fresh.menu_kind=="" and fresh.workshop!=null,"Cancel returns to the same lesson")
	click(fresh.ui.find_child("WorkshopGo",true,false))
	await settle()
	click(fresh.menu.find_child("CampaignConfirmRestart",true,false))
	await settle()
	check(fresh.menu_kind=="" and fresh.world.player.x==140. and fresh.world.section=="shore" and fresh.workshop==null,"Confirm starts the new hero in the shore")
	await settle();current_scene.free();await process_frame
	game=load("res://scripts/game.gd").new();root.add_child(game);current_scene=game;await settle()
	game.front.skip_intro();game.front.stop_demo();game.motion=false;game.character="frog";game.world.character="frog";game.rebuild();await settle()
	game.start_run()
	check(current_scene==game and game.page=="characters" and game.world.state=="ready","Unsupported Endless entry keeps the hero on the roster without a silent identity fallback")
	await settle()
	var focused: Control=root.gui_get_focus_owner()
	if is_instance_valid(focused):focused.release_focus()
	key(KEY_ENTER)
	check(current_scene!=game and game.campaign_started,"An ordinary Enter with no focus invokes the primary Mission 1 action")
	key(KEY_ENTER,false)
	await settle()
	check(current_scene.selected_hero=="frog","The keyboard primary-action fallback preserves the chosen new hero")
	check_centre_aim(current_scene)
	current_scene.free();await process_frame
	game=load("res://scripts/game.gd").new();root.add_child(game);current_scene=game;await settle()
	game.front.skip_intro();game.motion=false;game.rebuild();await settle()
	var y:=InputEventJoypadButton.new();y.button_index=JOY_BUTTON_Y;y.pressed=true
	check(game.page=="characters","Gamepad starts at the same pre-mission picker")
	root.push_input(y);await settle()
	check(current_scene!=game and is_instance_valid(current_scene) and current_scene.workshop!=null,"Xbox Y confirms the hero and enters the workshop")
	current_scene.free();await process_frame
	print("RESULT: ",checks," campaign selection flow checks, ",failures," failures")
	quit(1 if failures else 0)
