extends SceneTree
var checks:=0
var failures:=0
func check(ok: bool,message: String) -> void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: "+message)
func _initialize() -> void:call_deferred("run")
func event(button: int,down: bool=true) -> InputEventJoypadButton:
	var input:=InputEventJoypadButton.new();input.button_index=button;input.pressed=down;return input
func key(code: Key,down: bool=true) -> InputEventKey:
	var input:=InputEventKey.new();input.keycode=code;input.physical_keycode=code;input.pressed=down;return input
func advance(world: AionCampaignWorld,seconds: float) -> void:
	# World.step caps a caller's coarse delta; advance the real game clock in
	# ordinary physics steps rather than pretending one .17 call is .17 seconds.
	for frame in ceili(seconds*120.):world.step(1./120.)
func run() -> void:
	var game:=AionCampaignGame.new();game.language="tr";root.add_child(game);await process_frame;game.set_process(false)
	game.touch_mode=true
	for viewport in [Vector2i(320,568),Vector2i(393,873),Vector2i(844,390),Vector2i(1280,720)]:
		root.size=viewport;await process_frame
		for scale in [1.,1.5,2.]:
			game.options.text_scale=scale;game.ui.theme=game.options.theme(game.FONT)
			for language in GameText.LANGUAGES:
				game.language=language;game.resize()
				for kind in ["briefing","help","paused","dead","complete"]:
					if kind=="help":game.help_step=0
					game.menu_kind=kind;game.build_ui();await process_frame;await process_frame
					var view:=Rect2(0,0,game.view_w,game.view_h)
					check(view.encloses(game.menu.get_global_rect()),"Whole dialog fits without scrolling: "+str(viewport)+" "+str(scale)+" "+language+" "+kind+" "+str(game.menu.get_global_rect()))
					for button in game.buttons:check(view.encloses(button.get_global_rect()),"Dialog action is visible and reachable")
					if kind=="help":
						var steps:=0
						while game.menu_kind=="help" and steps<8:
							game.buttons[0].pressed.emit();steps+=1;await process_frame;await process_frame
							if game.menu_kind=="help":
								check(view.encloses(game.menu.get_global_rect()),"Every tutorial page fits the selected system font: "+language+" "+str(scale))
								for button in game.buttons:check(view.encloses(button.get_global_rect()),"Next and Skip stay reachable on later tutorial pages")
						check(game.menu_kind=="","Actual Next actions eventually enter gameplay without scrolling")
	for viewport in [Vector2i(393,873),Vector2i(844,390)]:
		root.size=viewport;await process_frame
		for scale in [1.,2.]:
			game.options.text_scale=scale
			for language in GameText.LANGUAGES:
				game.language=language;game.world.load_section("arena");game.menu_kind="";game.resize();game.update_hud();await process_frame
				check(not game.subtitle.get_global_rect().intersects(game.boss_health.get_global_rect()),"Boss health and localized mission/inventory text never overlap in rotated layouts")
				check(not game.pause_button.get_global_rect().intersects(game.boss_health.get_global_rect()),"The boss health strip does not share the Pause hit area")
				game.boss_announced=false;game.fade=-1.
				game.world.player=Vector2(float(game.world.boss.x)-140.,game.world.floor_at(float(game.world.boss.x)-140.))
				game._process(.016);await process_frame
				check(game.presentation_stage=="boss_reveal" and game.world.state=="story" and game.menu_kind=="","Entering the arena starts a reveal in the active world without a modal")
				check(not game.world.boss.engaged and game.world.boss.clock==0.,"The engine launches no threats during the reveal")
				check(Rect2(0.,0.,game.view_w,game.view_h).encloses(game.presentation_skip.get_global_rect()),"Skip stays accessible in the rotated boss reveal")
				if scale==1.:game.presentation_skip.pressed.emit()
				else:
					for i in 35:game._process(.05)
				check(game.presentation_stage=="" and game.world.state=="playing" and game.world.boss.engaged and game.world.boss.attack==0,"Natural and skipped reveals both enter the same fresh boss fight")
	game.saved.clear()
	game.options.text_scale=1.;game.language="tr";game.menu_kind="briefing";game.build_ui();await process_frame;await process_frame
	game._input(event(JOY_BUTTON_A));await process_frame
	check(game.menu_kind=="" and game.world.state=="playing","Xbox A / PS Cross starts a fresh run immediately even from the fallback briefing")
	game.toggle_pause();await process_frame;await process_frame
	game.ui.find_child("CampaignControls",true,false).grab_focus()
	game._input(event(JOY_BUTTON_A));await process_frame;await process_frame
	check(game.menu_kind=="help","Controls are still available from the real Pause menu")
	game._input(event(JOY_BUTTON_X));await process_frame
	check(game.help_step==1,"Xbox X / PS Square activates actual tutorial next button")
	game.finish_help();game.close_menu()
	game._input(event(JOY_BUTTON_START));await process_frame;await process_frame;await process_frame
	check(game.menu_kind=="paused" and game.world.state=="paused","Controller Start pauses actual mission")
	game._input(event(JOY_BUTTON_A));await process_frame
	check(game.menu_kind=="" and game.world.state=="playing","Controller confirm really resumes actual mission")
	game.world.load_section("arena");game.boss_announced=true;game.world.boss.engaged=true;game.world.boss.hp=.5;game.world.boss.phase=3
	game.world.damage_boss(1);game._process(.016);await process_frame;await process_frame
	check(game.menu_kind=="complete" and game.menu_title()==game.t("report"),"The winning update shows the actual mission report")
	var details:=game.ui.find_child("CampaignReportDetails",true,false) as Button
	check(details!=null,"The report opens with the existing Details action")
	if details!=null:
		details.grab_focus()
		game._input(event(JOY_BUTTON_A));await process_frame
		check(game.menu_kind=="complete","A repeated still-held confirmation cannot activate the focused report action")
		var released:=event(JOY_BUTTON_A);released.pressed=false;game._input(released)
		game._input(event(JOY_BUTTON_A));await process_frame
		check(game.menu_kind=="result_details","A fresh confirmation after release opens the selected report action")
		game.menu_back();await process_frame;await process_frame
		game.report_mouse_down=true
		game.cancel_web_touch([])
		check(not game.report_mouse_down,"Touch cancellation clears an emulated mouse guard even without a tracked finger")
		game.report_mouse_down=true;game.report_touches_down[0]=true
		game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
		check(not game.report_mouse_down and game.report_touches_down.is_empty() and game.confirm_buttons_down.is_empty(),"Focus loss clears report guards when the original releases cannot arrive")
		var reconnected:=event(JOY_BUTTON_A);reconnected.device=7
		game.confirm_buttons_down[Vector2i(7,JOY_BUTTON_A)]=true
		game.on_pad_connection(7,false);game.on_pad_connection(7,true)
		var fresh_details:=game.ui.find_child("CampaignReportDetails",true,false) as Button
		if fresh_details!=null:fresh_details.grab_focus()
		game._input(reconnected);await process_frame
		check(game.menu_kind=="result_details","A reconnected controller's first press can open the report action")
	game.begin_new()
	# The old Route_* buttons intentionally no longer exist. Entering a real
	# junction keeps simulation active, and only physical exit contact selects.
	game.presentation_stage="";game.fade=-1.
	for pair in [["fork_one","canopy",-195.],["fork_one","water",90.],["fork_two","terrace",-195.],["fork_two","roots",90.]]:
		game.world.load_section(str(pair[0]));game.world.enemies.clear();game.menu_kind="";game.build_ui();await process_frame;await process_frame
		var clock: float=game.world.time;game._process(.016)
		check(game.world.time>clock and game.menu_kind=="","Actual fork remains live gameplay instead of opening a modal")
		check(game.ui.find_children("Route_*","Button",true,false).is_empty(),"No text-choice controls exist at a physical route fork")
		if str(pair[1])=="roots":CampaignContent.hit_object(game.world,Vector2(CampaignRoutes.HATCH_LOCK_X,-35.),4)
		game.world.player=Vector2(1490.,float(pair[2]));game.world.velocity=Vector2.ZERO;game.world.step(.016)
		check(game.world.travel_target==str(pair[1]),"Actual feet at the branch exit choose "+str(pair[1]))
		game.fade=-1.
	game.fade=-1.;game.world.load_section("shore");game.close_menu()
	game.world.load_section("shore");game.world.enemies.clear();game.world.gates.clear();game.world.player.x=140.;game.world.move_axis=Vector2.ZERO
	game._input(event(game.pad.bindings.shoot));game.world.step(.05)
	check(game.world.shots>0,"Mapped shoulder input reaches real projectile creation")
	game._input(event(game.pad.bindings.shoot,false));var shots:=game.world.shots;game.world.step(.05);check(not game.world.fire_held and game.world.shots==shots,"Controller release really stops fire")
	var grenade:=game.world.grenades;game._input(event(game.pad.bindings.duck))
	check(game.world.grenades==grenade and game.world.bombs.is_empty() and not game.world.grenade_throw.is_empty(),"Campaign B / Circle starts the real grenade anticipation without early consumption")
	advance(game.world,.08)
	check(game.world.grenades==grenade and game.world.bombs.is_empty(),"Controller grenade anticipation does not create a premature projectile")
	advance(game.world,.14)
	check(CampaignGrenade.aiming(game.world) and game.world.grenades==grenade,"Campaign B / Circle holds aim and preserves stock")
	game._input(event(game.pad.bindings.duck,false))
	check(game.world.grenades==grenade-1 and game.world.bombs.size()==1 and not MissionHeroAbilities.active(game.world),"Releasing Campaign B / Circle throws exactly one grenade")
	game.world.stop_inputs();game.touch_mode=true;game.resize();game.menu_kind="";game.build_ui()
	var rect: Rect2=game.actions.jump.get_global_rect();var touch:=InputEventScreenTouch.new();touch.index=1;touch.position=game.screen_transform*rect.get_center();touch.pressed=true;game._input(touch)
	check(game.world.jump_held and game.world.velocity.y<0.,"Real touch handler reaches common jump action")
	touch.pressed=false;touch.canceled=true;game._input(touch);check(not game.world.jump_held and game.touch_actions.is_empty(),"Touch cancellation releases captured action")
	game.world.begin("eren");game.world.state="playing";touch.index=2;touch.pressed=true;touch.canceled=false;game._input(touch);game.world.step(.05)
	check(game.world.waiting_to_charge and not game.world.charging,"Rabbit initially waits without showing a charge pose")
	touch.pressed=false;touch.canceled=true;game._input(touch);check(not game.world.charging and game.world.velocity.y==0.,"Canceled rabbit touch discards charge without launching an unintended jump")
	touch.pressed=true;touch.canceled=false;game._input(touch)
	advance(game.world,1.2)
	check(game.world.charging and game.world.charge_ratio()>0.,"The same real touch begins charging after a full second")
	touch.pressed=false;game._input(touch)
	check(game.world.velocity.y< -900. and not game.world.charging,"Releasing the charged touch launches exactly one higher jump")
	game.world.begin("aion");game.world.state="playing";game.world.invulnerable=0.;game.application_active=true
	game.world.enemies.clear();game.world.gates.clear();game.world.objects.clear();game.world.hazards.clear()
	game.auto_walk=true;game.touch_mode=false;game.release_all();game.close_menu()
	var start:=game.world.player.x
	game._process(.016)
	check(game.auto_walk_moving and game.world.player.x>start,"Enabled assist walks through a supported straight section")
	game.on_web_page_hidden([])
	start=game.world.player.x;game._process(.016)
	check(game.auto_walk and not game.application_active and not game.auto_walk_moving and game.world.player.x==start,"Hiding the tab releases movement without erasing the saved preference")
	game.on_web_page_visible([])
	game._unhandled_input(key(KEY_ESCAPE));game._process(.016)
	check(game.application_active and game.menu_kind=="" and game.auto_walk_moving and game.world.player.x>start,"Returning and resuming restores the existing walk preference")
	game._unhandled_input(key(KEY_A));game._process(.016)
	check(not game.auto_walk_moving and game.world.velocity.x<0. and game.world.facing==-1,"Fresh left input overrides assist and turns immediately")
	game._unhandled_input(key(KEY_LEFT))
	game._unhandled_input(key(KEY_A,false));game._process(.016)
	check(not game.auto_walk_moving and game.world.move_axis.x==-1.,"Releasing A keeps moving left while the left arrow is held")
	game._unhandled_input(key(KEY_D));game._process(.016)
	check(not game.auto_walk_moving and game.world.move_axis==Vector2.ZERO,"Holding opposite horizontal directions stops instead of enabling assist")
	game._unhandled_input(key(KEY_LEFT,false));game._unhandled_input(key(KEY_D,false))
	game._unhandled_input(key(KEY_W));game._unhandled_input(key(KEY_S));game._process(.016)
	check(not game.auto_walk_moving and game.world.move_axis==Vector2.ZERO,"Holding opposite vertical directions keeps the player still")
	game._unhandled_input(key(KEY_W,false));game._unhandled_input(key(KEY_DOWN))
	game._unhandled_input(key(KEY_S,false));game._process(.016)
	check(not game.auto_walk_moving and game.world.move_axis.y==1.,"Releasing S keeps crouch while the down arrow is held")
	game.on_web_page_hidden([]);game.on_web_page_visible([])
	game._unhandled_input(key(KEY_ESCAPE));game._process(.016)
	check(game.auto_walk_moving and game.world.move_axis.y==0.,"Focus recovery clears held directions and restores walk assist")
	game.world.state="respawn_pending"
	game._process(.016)
	for frame in 45:game._process(.016)
	check(game.world.state=="playing" and game.world.entry_guard,"The actual scene lands the revived hero with protection")
	start=game.world.player.x
	for frame in 235:game._process(.016)
	check(game.auto_walk and not game.auto_walk_moving and not game.world.entry_guard and game.world.player.x==start,"The protected hero stays where they landed after the protection expires")
	game._unhandled_input(key(KEY_D));game._process(.016)
	check(game.world.player.x>start and not game.auto_walk_moving,"A fresh movement input immediately moves the revived hero")
	game._unhandled_input(key(KEY_D,false));game._process(.016)
	check(game.auto_walk_moving,"The enabled preference returns after the first deliberate step")
	game.auto_walk=false
	game.world.aim_direction=Vector2.RIGHT;game.world.facing=1;game.pad_look=Vector2.RIGHT;game.pad_axis=Vector2.LEFT
	game._input(event(game.pad.bindings.shoot));game.update_arcade_aim(.016);game.world.step(.016)
	check(game.world.velocity.x<0. and game.world.facing==1 and game.world.aim_direction.x>.9,"Independent gamepad aim remains locked during actual backwalking fire")
	game._input(event(game.pad.bindings.shoot,false));game.release_all();game.auto_walk=true
	game.world.pits.assign([Vector2(game.world.player.x+53.,game.world.player.x+123.)]);game._process(.016)
	check(not game.auto_walk_moving,"Assist stops at a real gap before walking over the edge")
	game.auto_walk=false;game.touch_mode=true
	for hero in AionCampaignWorld.HEROES:
		game.world.begin(hero);game.world.state="playing";game.world.enemies.clear();game.world.gates.clear();game.world.objects.clear();game.world.hazards.clear();game.world.pickups.clear();game.world.crates.clear()
		var npc: Dictionary=game.world.npcs[0];game.world.player=Vector2(float(npc.x)-48.,float(npc.y));game.world.velocity=Vector2.ZERO;game.world.facing=1
		game.close_menu();game.update_hud()
		check(game.actions.attack.action=="cut","Contextual button visibly changes to Cut: "+hero)
		var attack_rect: Rect2=game.actions.attack.get_global_rect();touch.index=6;touch.position=game.screen_transform*attack_rect.get_center();touch.pressed=true;touch.canceled=false;game._input(touch)
		check(game.world.rescue_time>0. and game.world.shots==0,"Real touch fire starts the hero's knife action: "+hero)
		touch.pressed=false;game._input(touch)
		for frame in 36:game.world.step(.01)
		check(npc.freed and game.world.rescued.has(str(npc.id)),"Touch release does not cancel the one valid knife cut: "+hero)
		game.release_all();game.world.load_section(game.world.checkpoint);game.world.enemies.clear();var approach_x: float=float(game.world.npcs[1].x)-48.
		game.world.player=Vector2(approach_x,game.world.floor_at(approach_x));game.world.facing=1
		game._input(event(game.pad.bindings.shoot));check(game.world.rescue_time>0.,"Saved gamepad fire mapping uses the same knife action: "+hero);game._input(event(game.pad.bindings.shoot,false))
	game.audio_enabled=true;game.world.load_section("water");game.world.state="playing";game.menu_kind="";game.update_ambient()
	check(game.ambient.playing and not game.ambient.stream_paused,"Actual regional music stream starts with audio enabled")
	game.menu_kind="paused";game.update_ambient();check(game.ambient.stream_paused,"Pause suspends regional ambient playback")
	var starts:=game.ambient_starts
	for frame in 400:game.update_ambient()
	check(game.ambient_starts==starts,"A paused regional music stream is never restarted on each update")
	check(game.ambient.playback_type==AudioServer.PLAYBACK_TYPE_STREAM,"Campaign loops use stream playback instead of allocating WebAudio samples repeatedly")
	game.audio_enabled=false;game.update_ambient();check(not game.ambient.playing,"Existing mute preference really stops new music")
	game.audio_enabled=true;game.menu_kind="";game.update_ambient();check(game.ambient_starts==starts+1,"Unmuting starts exactly one music stream")
	for frame in 200:game.update_ambient()
	check(game.ambient_starts==starts+1,"Ordinary music updates do not restart a running track")
	for section in AionCampaignGame.REGION_MUSIC:
		game.world.load_section(section);game.world.state="respawn";game.update_ambient()
		check(game.ambient_key==AionCampaignGame.REGION_MUSIC[section] and game.ambient.stream is AudioStreamOggVorbis and game.ambient.stream.loop and not game.ambient.stream_paused,"Regional score continues across re-entry: "+section)
		game.application_active=false;game.update_ambient()
		check(game.ambient.stream_paused,"A hidden tab suspends its regional score: "+section)
		game.application_active=true
	game.world.load_section("arena");game.world.boss.engaged=true;game.update_ambient()
	check(game.ambient_key=="boss-battle" and game.ambient.stream is AudioStreamOggVorbis and game.ambient.stream.loop,"New boss soundtrack activates as a looping Vorbis stream")
	game.world.completed=true;game.world.state="complete";game.world.score=12345
	game.world.rescued.assign(["a","b","c","d","e","f"]);game.world.rescue_life_start=0
	game.world.awarded["mission:1"]=true
	game.motion_enabled=true;game.options.reduced_motion=false
	game.options.text_scale=2.;game.menu_kind="complete";game.result_elapsed=0.;game.resize()
	await process_frame;await process_frame
	check(game.result_score.text.ends_with("00000"),"Tally starts at zero on the real result label")
	game.update_result_score(.8)
	check(not game.result_score.text.ends_with("00000") and not game.result_score.text.ends_with("12345"),"Tally has a visible intermediate value")
	game.update_result_score(1.1)
	check(game.result_score.text.ends_with("12345"),"Tally ends on the exact recorded score")
	check(Rect2(0,0,game.view_w,game.view_h).encloses(game.menu.get_global_rect()),"Large text fits the real result with bonus and rating")
	game.options.reduced_motion=true;game.result_elapsed=0.;game.update_result_score(0.)
	check(game.result_score.text.ends_with("12345"),"Reduced motion reveals the same result immediately")
	game.queue_free();await process_frame
	print("RESULT: %d campaign UI checks, %d failures" % [checks,failures]);quit(1 if failures else 0)
