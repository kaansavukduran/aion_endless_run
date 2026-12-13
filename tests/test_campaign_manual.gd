extends SceneTree

var checks:=0
var failures:=0

func check(ok: bool,message: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: "+message)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game:=AionCampaignGame.new()
	game.launch_on_ready=true
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.audio_enabled=false
	game.touch_mode=true
	game.begin_new()
	var w:=game.world
	w.enemies.clear()
	w.hazards.clear()
	game.stick_touch=2
	game.stick.axis=Vector2.RIGHT
	game._process(.016)
	check(w.boost_held and w.velocity.x>300.,"Stick edge sprints")
	game.cancel_web_touch([])
	game._process(.016)
	check(not w.boost_held and w.velocity.x==0.,"Canceled stick releases sprint")
	game.set_action("boost","keyboard",true)
	game.mouse_stick=true
	game.mouse_axis=Vector2.RIGHT
	game._process(.016)
	game.mouse_stick=false
	game._process(.016)
	check(w.boost_held,"Physical sprint survives releasing the virtual stick")
	game.set_action("boost","keyboard",false)
	game.release_all()
	for canceled in [true,false]:
		w.player=Vector2(140.,w.floor_at(140.)-1.)
		w.velocity=Vector2(0,140)
		w.jumps=w.AION_JUMPS
		w.coyote_timer=0.
		game.set_action("jump","touch4",true)
		check(w.jump_buffer_timer>0.,"Late jump queues before landing")
		game.set_action("jump","touch4",false,canceled)
		w.step(.016)
		check(w.grounded() if canceled else w.velocity.y<0.,"Only a deliberate tap jumps on landing")
	game.release_all()
	w.player=Vector2(145.,-95.)
	w.platforms.assign([Rect2(80.,-95.,160.,12.)])
	w.velocity=Vector2.ZERO
	var down:=InputEventKey.new()
	down.physical_keycode=KEY_S
	down.pressed=true
	game._unhandled_input(down)
	game.set_action("jump","keyboard",true)
	check(w.drop_through_time>0. and w.velocity.y>0.,"Same-frame Down and Jump descend through the deck")
	game.release_all()
	w.player=Vector2(145.,-95.)
	w.velocity=Vector2.ZERO
	w.drop_through_time=0.
	w.move_axis=Vector2.DOWN
	game.set_action("jump","keyboard",true)
	check(w.velocity.y<0.,"An old downward axis cannot swallow the next jump")
	game.release_all()
	w.player=Vector2(140.,w.floor_at(140.))
	w.velocity=Vector2.ZERO
	var stock:=w.grenades
	for aiming in [false,true]:
		game.grenade_drag_origin=Vector2(100,100)
		game.set_action("grenade","touch1",true)
		if aiming:
			for step in 5:w.step(.04)
		CampaignInput.update_grenade_drag(game,Vector2(181,64))
		CampaignInput.update_grenade_drag(game,Vector2(101,100))
		game.set_action("grenade","touch1",false)
		check(w.grenade_throw.is_empty() and w.grenades==stock and w.bombs.is_empty(),"Drag back cancels before and after aim appears")
	game.set_action("grenade","touch1",true)
	game.set_action("grenade","touch1",false)
	for step in 5:w.step(.04)
	check(w.grenades==stock-1 and w.bombs.size()==1,"Simple tap still spends one")
	game.release_all()
	var center:=game.stick.position+game.stick.size*.5
	var radius:=game.stick.size.x*.37
	check(game.stick.value(center+Vector2(.17,0.)*radius)==Vector2.ZERO,"Resting thumb stays centered")
	var slow:=game.stick.value(center+Vector2(.21,0.)*radius)
	check(slow.x>0. and slow.x<.04,"Walking starts gently outside center")
	check(game.stick.value(center+Vector2(.05,-.95)*radius).x==0.,"Nearly vertical aiming stays in place")
	for side in [-1.,1.]:
		check(game.stick.value(center+Vector2(side,0.)*radius).x*side>AionCampaignStick.SPRINT,"Both edges reach sprint")
	var stride:=w.walk_distance
	w.player=Vector2(140.,-180.)
	w.velocity=Vector2(0.,-240.)
	w.move_axis=Vector2.RIGHT
	w.step(.032)
	check(w.player.x>140. and w.walk_distance==stride,"Air travel holds the last ground stride")
	w.player=Vector2(140.,w.floor_at(140.))
	w.velocity=Vector2.ZERO
	var foot:=w.player
	w.step(.032)
	check(w.walk_distance>stride and is_equal_approx(w.walk_distance-stride,foot.distance_to(w.player)),"A grounded step tracks actual travel")
	w.move_axis=Vector2.ZERO
	var previous_fill:=-1
	for stage in 5:
		w.shield_charge=CampaignLives.SHIELD_CHARGE_SECONDS*stage/4.
		game.hud_panel.refresh()
		var fill:=game.hud_panel.shield_rows()
		check(fill>previous_fill and (fill==10)==w.shield_ready(),"Only a ready shield looks full")
		previous_fill=fill
	for hero in w.CHARGE_HEROES:
		w.begin(hero)
		w.state="playing"
		w.jump_press()
		w.step_jump_charge(.12,true)
		check(w.jump_meter()==0.,"Tap stays clear for "+hero)
		w.step_jump_charge(.68,true)
		check(w.jump_meter()>0. and w.jump_meter()<.25 and not w.charging,"Hold progress before crouch for "+hero)
		w.step_jump_charge(.20,true)
		check(w.charging and is_equal_approx(w.jump_meter(),.25),"First notch at one second for "+hero)
		w.step_jump_charge(w.charge_duration(),true)
		game.update_hud()
		check(w.jump_meter()==1. and game.actions.jump.cooldown==0.,"Full power matches touch meter for "+hero)
		w.jump_release(false)
		check(w.jump_meter()==0. and not w.charging,"Cancel clears jump meter for "+hero)
	game.toggle_pause()
	await process_frame
	await process_frame
	game.menu.find_child("CampaignSettings",true,false).pressed.emit()
	await process_frame
	await process_frame
	game.menu.find_child("CampaignSetting_font",true,false).pressed.emit()
	for frame in 3:await process_frame
	check(root.gui_get_focus_owner()==game.menu.find_child("CampaignSetting_font",true,false),"Changing a setting keeps focus on its row")
	game.build_ui()
	for frame in 3:await process_frame
	check(root.gui_get_focus_owner()==game.menu.find_child("CampaignSetting_font",true,false),"Rebuilding a settings screen preserves focus")
	game.menu_back()
	for frame in 3:await process_frame
	check(root.gui_get_focus_owner()==game.menu.find_child("CampaignSettings",true,false),"Back focuses Settings on the pause menu")
	for locale in ["tr","en"]:
		game.language=locale
		for viewport in [Vector2i(393,873),Vector2i(844,390)]:
			root.size=viewport
			await process_frame
			game.options.text_scale=2.
			game.resize()
			for frame in 3:await process_frame
			game.menu.find_child("CampaignSettings",true,false).pressed.emit()
			var returning:=false
			for page in [0,1,2,1,0]:
				for frame in 3:await process_frame
				check(game.menu_title().ends_with("%d/3"%[page+1]),"Visible and accessible page number matches")
				check(game.settings_page==page,"Paging works both ways in "+locale)
				var back:=game.menu.find_child("CampaignSettingsBack",true,false) as Button
				var prev:=game.menu.find_child("CampaignSettingsPrevious",true,false) as Button
				var next:=game.menu.find_child("CampaignSettingsNext",true,false) as Button
				check((prev!=null)==(page>0) and (next!=null)==(page<2),"Only available page actions are visible")
				check(back.text==game.old("back"),"Back identifies the pause menu return")
				for button in [back,prev,next]:
					if button!=null:check(Rect2(0,0,game.view_w,game.view_h).encloses(button.get_global_rect()),"Page controls stay visible")
				if page==2:check(game.menu.find_child("CampaignSetting_haptics",true,false)!=null,"Sound and vibration share one page")
				if page==2 or (page==1 and returning):
					returning=true
					prev.pressed.emit()
				elif page==0 and returning:
					back.pressed.emit()
				else:next.pressed.emit()
			for frame in 3:await process_frame
	game.queue_free()
	print("RESULT: %d manual gameplay checks, %d failures"%[checks,failures])
	quit(int(failures>0))
