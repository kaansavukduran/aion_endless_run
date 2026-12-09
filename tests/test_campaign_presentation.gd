extends SceneTree
var checks:=0
var failures:=0
func check(ok: bool,message: String) -> void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: "+message)
func _initialize() -> void:call_deferred("run")
func joy(button: int) -> InputEventJoypadButton:
	var value:=InputEventJoypadButton.new();value.button_index=button;value.pressed=true;return value
func run() -> void:
	var game:=AionCampaignGame.new();root.add_child(game);await process_frame;game.set_process(false);game.audio_enabled=false
	for locale in GameText.LANGUAGES:
		for key in AionCampaignText.UI.data.en:
			check(AionCampaignText.UI.data.has(locale) and AionCampaignText.UI.data[locale].has(key) and AionCampaignText.word(locale,key)!=key,"UI copy is present in actual locale: "+locale+"/"+key)
	game.begin_new()
	check(game.presentation_stage=="" and game.menu_kind=="" and game.world.state=="playing","New mission becomes playable without a briefing or cinematic")
	game.world.load_section("arena");game.start_presentation("boss_reveal")
	var hp: int=game.world.hp;var time: float=game.world.time
	game.world.damage_player();game._process(.5)
	check(game.world.hp==hp and game.world.time==time,"Boss reveal freezes simulation and protects health")
	var intro_time: float=game.presentation_time
	root.size=Vector2i(393,873);await process_frame;game.resize()
	check(game.presentation_stage=="boss_reveal" and game.presentation_time==intro_time,"Rotation does not restart the boss presentation")
	game._input(joy(JOY_BUTTON_A))
	check(game.presentation_stage=="" and game.world.state=="playing" and game.world.boss.engaged,"Gamepad confirmation skips into the active boss encounter")
	for locale in ["tr","en"]:
		game.language=locale;game.begin_new();game.world.load_section("arena");game.boss_announced=true
		game.world.boss.active=true;game.world.boss.engaged=true;game.world.boss.hp=.5;game.world.boss.phase=3
		game.build_ui()
		var amount: String="0,5/202,5" if locale=="tr" else "0.5/202.5"
		check(game.boss_health.value==.5 and game.boss_health.max_value==202.5 and game.boss_health.accessibility_name.contains(amount),"Native health preserves the displayed half point for "+locale)
		game.world.damage_boss(1);game._process(.01)
		check(game.menu_kind=="complete" and game.presentation_stage=="" and game.world.victory_time<.1,"The report opens on the first post-hit update for "+locale)
		check(game.result_score.text==game.old("score")+" %05d"%game.world.score and game.result_badge.grade==CampaignRank.grade(game.world),"The first rendered report state already shows the final score and full rank for "+locale)
		check(game.menu.find_children("*","Label",true,false)==[game.result_score] and game.buttons.size()==1,"Only the grade, score and exit appear for "+locale)
	game.begin_new();check(game.menu_kind=="" and game.presentation_stage=="" and game.world.section=="shore","Restart goes directly to the first encounter")
	game.world.weapon="heavy";game.world.ammunition=7;game.world.attempts_remaining=2;game.world.rescued.append("shore:keeper")
	game.update_hud()
	check(game.hud_panel.summary.contains("7") and game.hud_panel.summary.contains(game.t("reserve_lives")+" 1") and game.hud_panel.summary.contains("1"),"HUD responds to actual weapon, reserve and rescue values")
	var hp_band: float=game.hud_panel.strip_height
	game.world.shield_charge=CampaignLives.SHIELD_CHARGE_SECONDS;game.update_hud()
	check(game.hud_panel.shield_fill==4 and game.hud_panel.summary.contains(game.t("shield_ready")) and game.hud_panel.strip_height==hp_band,"Ready shield uses the compact icon without growing the HUD")
	game.world.shield_charge=0.;game.update_hud()
	check(game.hud_panel.shield_fill==0 and game.hud_panel.summary.contains(game.t("shield_charging")),"Spent shield updates the icon and accessible status")
	game.world.mount.ridden=true;game.world.mount.type="shell";game.update_hud();await process_frame
	check(game.hud_panel.summary.contains("∞") and not game.hud_panel.summary.contains(game.t("heavy")),"Mounted HUD shows the actual unlimited vehicle weapon rather than stowed hero ammunition")
	for locale in GameText.LANGUAGES:
		game.language=locale
		for vehicle in CampaignVehicles.TYPES:
			game.world.mount.type=vehicle
			game.update_hud()
			var labels:=PackedStringArray()
			for row in game.hud_panel.rows:
				for field in row:labels.append(field.text)
			var vehicle_name:=game.t(vehicle)
			var hull:=game.t("vehicle_hull")+" %d/%d"%[game.world.mount.hp,CampaignVehicles.MAX_HP]
			check(vehicle_name!=vehicle and " ".join(labels).count(vehicle_name)==1,"Mounted status names each vehicle once in "+locale)
			check(hull in labels and game.hud_panel.summary.contains(hull),"Visible and accessible hull condition agree in "+locale)
	game.world.mount.ridden=false
	for viewport in [Vector2i(393,873),Vector2i(873,393),Vector2i(1152,648)]:
		root.size=viewport;await process_frame
		for text_scale in [1.,1.5,2.]:
			game.options.text_scale=text_scale
			for locale in GameText.LANGUAGES:
				game.language=locale;game.resize();game.world.state="paused"
				for kind in ["paused","settings","complete","help","continue_offer","dead"]:
					game.menu_kind=kind;game.build_ui();await process_frame;await process_frame
					var area:=Rect2(Vector2.ZERO,Vector2(game.view_w,game.view_h))
					check(area.encloses(game.menu.get_global_rect()),"Complete menu fits: "+str(viewport)+" "+str(text_scale)+" "+locale+" "+kind)
					if kind=="continue_offer":
						check(game.menu.position==Vector2(12.,12.) and game.menu.size.x<game.view_w*.8 and game.menu.size.y<game.view_h*.5,"Continue stays compact in the top-left")
					for button in game.buttons:check(area.encloses(button.get_global_rect()),"Actual action fits: "+button.text)
	# A won run with every optional summary row used to clip the replay button
	# at 200% on a nearly square window.
	root.size=Vector2i(700,701);await process_frame;game.resize()
	game.options.text_scale=2.;game.new_best=true;game.world.completed=true
	game.world.rescued.assign(["a","b","c","d","e","f"])
	game.world.score=99999;game.world.awarded["mission:1"]=true;game.menu_kind="complete"
	var system_font: Font=game.ui.theme.default_font
	for report_font: Font in [system_font,preload("res://assets/fonts/NotoSans-Game.ttf")]:
		game.ui.theme.default_font=report_font
		for locale in GameText.LANGUAGES:
			game.language=locale;game.build_ui();await process_frame;await process_frame;await process_frame
			var area:=Rect2(Vector2.ZERO,Vector2(game.view_w,game.view_h))
			check(area.encloses(game.menu.get_global_rect()),"Full clear fits at 200% in a near-square viewport: "+locale+" / "+report_font.get_font_name())
			for button in game.buttons:check(area.encloses(button.get_global_rect()),"Final action fits without scroll: "+button.text)
			# 0.75: the rank is the centre of the result: a stamped badge and a new-best highlight.
			var badge: CampaignRankBadge=game.menu.find_child("CampaignRankBadge",true,false)
			check(badge!=null and game.menu.get_global_rect().encloses(badge.get_global_rect()) and badge.grade==CampaignRank.grade(game.world),"The rank badge fits the near-square 200% result: "+locale)
			check(badge!=null and badge.size.x>=game.font_size(28) and is_equal_approx(badge.size.x,badge.size.y),"The rank badge is a large square: "+(str(badge.size) if badge else "missing"))
			check(badge.accessibility_name==game.t("rank_label")%badge.grade,"Grade is accessible in "+locale)
	game.ui.theme.default_font=system_font
	for reduced in [true,false]:
		game.options.reduced_motion=reduced;game.build_ui()
		check(game.result_score.text.ends_with("99999") and game.result_badge.grade==CampaignRank.grade(game.world),"Final values appear immediately for either motion setting")
	game.options.reduced_motion=false
	root.size=Vector2i(393,873);await process_frame
	game.options.text_scale=1.;game.touch_mode=true;game.resize();await process_frame;await process_frame
	var ui_font:=game.ui.theme.default_font as FontFile
	var ui_transform:=root.get_final_transform()*game.screen_transform
	# 0.72: glyphs rasterise at the real on-screen scale, also below 1:1.
	check(ui_font!=null and is_equal_approx(ui_font.oversampling,clampf(ui_transform.x.length(),.25,8.)),"Portrait campaign raster matches the composed UI scale")
	check(game.actions.attack.font==ui_font,"Portrait touch labels reuse the scaled menu font")
	check(game.menu.find_children("*","Button",true,false).size()==1 and game.buttons[0].name=="CampaignReportMain","One exit on portrait")
	check(Rect2(Vector2.ZERO,Vector2(game.view_w,game.view_h)).encloses(game.menu.get_global_rect()),"Portrait result fits")
	game.world.completed=false;game.world.rescued.clear();game.world.awarded.clear();game.new_best=false
	# Junctions share the real HUD rather than presenting a choice dialog.
	for section in CampaignRoutes.FORKS:
		game.world.load_section(section);game.menu_kind="";game.presentation_stage="";game.build_ui();await process_frame;await process_frame
		check(game.menu==null and game.world.state=="playing","Physical junction has no blocking presentation: "+section)
		check(game.ui.find_children("Route_*","Button",true,false).is_empty(),"Route labels cannot become gameplay choice buttons")
	game.options.text_scale=1.;game.language="en";game.menu_kind="";game.presentation_stage="";game.world.completed=true;game.world.boss.active=false;game.world.state="victory";game.world.victory_time=0.
	game._process(.05)
	check(game.presentation_stage=="" and game.menu_kind=="complete" and game.world.state=="victory","Mission report stays available while the existing world collapse plays behind it")
	var report_generation:=game.ui_generation
	for frame in 66:game._process(.05)
	check(game.menu_kind=="complete" and game.world.state=="complete" and game.ui_generation==report_generation,"Cosmetic completion never reopens the report or changes its focus")
	game.world.weapons_used.assign(["heavy"]);game.world.vehicles_used.assign(["shell"]);game.world.losses=2;game.world.kills=17;game.world.time=91.;game.world.rescue_roles={"shore:keeper":"keeper"}
	var lines:=game.report_lines()
	check(" ".join(lines).contains("17") and " ".join(lines).contains("01:31"),"Report reads actual kill count and active completion time")
	game.save_checkpoint();check(game.save_ok and game.saved.performance.has("hero:aion"),"Completed actual metrics persist by hero without changing Endless save")
	var best:=JSON.stringify(game.saved.performance);game.save_checkpoint()
	check(JSON.stringify(game.saved.performance)==best,"Repeated saving never manufactures a higher personal best")
	# Synthetic controller events exercise the actual Godot focus handlers.
	for button in [JOY_BUTTON_A,JOY_BUTTON_START]:
		var released:=joy(button);released.pressed=false;game._input(released)
	game.world.begin("aion");game.world.state="continue_offer";game.world.attempts_remaining=0
	game.world.hp=0;game.world.continue_remaining=6.;game.menu_kind="continue_offer";game.build_ui()
	await process_frame;await process_frame
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	game._process(.5)
	check(game.world.continue_remaining==6.,"The native focus-loss path freezes the offer")
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	game._process(.5)
	check(is_equal_approx(game.world.continue_remaining,5.5),"The offer resumes from its existing value on focus return")
	game._input(joy(JOY_BUTTON_DPAD_RIGHT))
	check(game.world.continue_hero=="sheep" and game.world.continues_used==0,"D-pad browses directly while the countdown is active")
	game._input(joy(JOY_BUTTON_A))
	game._input(joy(JOY_BUTTON_A))
	check(game.world.continues_used==1 and game.world.character=="sheep","Fresh gamepad confirmation consumes one credit for the chosen hero, even with a repeated press")
	game.queue_free();await process_frame
	print("RESULT: %d campaign presentation checks, %d failures"%[checks,failures]);quit(1 if failures else 0)
