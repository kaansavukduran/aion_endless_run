class_name CampaignMenus
extends RefCounted
## Campaign menu page builders: briefing, help, pause, restart prompt, game
## over, result report and details, settings and the continue picker. Pages
## are built into the AionCampaignGame host's menu and column, using its
## label, paragraph and action helpers.

static func build_menu(host: AionCampaignGame) -> void:
	host.release_all()
	if host.menu_kind=="continue_offer":
		build_continue_picker(host)
		return
	var shade:=ColorRect.new();shade.color=Color("12101caa");shade.size=Vector2(host.view_w,host.view_h);host.ui.add_child(shade)
	host.menu=PanelContainer.new();host.menu.name="CampaignMenu";host.ui.add_child(host.menu);host.menu.add_theme_stylebox_override("panel",host.options.menu_panel(16))
	var life_menu:=host.menu_kind=="dead"
	if life_menu:host.menu.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	host.menu.custom_minimum_size.x=minf(host.view_w-32,(570. if life_menu else 840.) if not host.portrait else 508.)
	host.menu.size.x=host.menu.custom_minimum_size.x
	host.column=VBoxContainer.new();host.column.add_theme_constant_override("separation",10);host.menu.add_child(host.column)
	if host.menu_kind in ["paused","map","equipment"] and host.options.text_scale>1.5 and host.view_h<760.:
		host.column.add_theme_constant_override("separation",6)
		host.menu.add_theme_stylebox_override("panel",host.options.menu_panel(12))
	var rematch_result:=host.menu_kind=="practice_result" and host.practice_section=="arena"
	if host.menu_kind!="complete" and not rematch_result:
		var title:=host.label(host.menu_title(),26)
		title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		host.column.add_child(title)
	match host.menu_kind:
		"workshop_map":
			host.column.add_child(host.paragraph(host.workshop_word("map_here")))
			host.column.add_child(host.paragraph(host.workshop_word("map_route")))
			host.column.add_child(host.paragraph(host.workshop_word("map_hint")))
			host.action(host.old("resume"),host.close_menu,true).name="WorkshopMapReturn"
		"briefing":
			if host.checkpoint_invalid:host.column.add_child(host.paragraph(host.t("save_corrupt"),17))
			host.column.add_child(host.paragraph(host.t("mission")+" · "+host.old("name_"+host.selected_hero),18))
			CampaignSave.collect_style_news(host)
			# Large text on a short screen: the story line gives way to the actions.
			var short_screen: bool=host.options.text_scale>1.5 and host.view_h<760.
			if host.style_news.is_empty():
				if not short_screen:host.column.add_child(host.paragraph(host.t("brief")))
			else:add_style_news(host)
			if host.saved_can_resume():
				host.action(host.t("continue")+" · "+host.old("name_"+str(host.saved.get("character","aion"))),host.resume_saved,true).name="CampaignContinue"
			host.action(host.t("restart") if host.saved_can_resume() else host.t("start"),host.request_restart,true).name="CampaignBegin"
			var today:=CampaignProgress.daily_key()
			var today_best: int=int(Dictionary(host.saved.get("daily_best",{})).get(today,0))
			var days:=CampaignProgress.streak(host.saved,today)
			var daily_label: String=host.t("daily_route")+" · "+host.old("name_"+CampaignProgress.daily_hero(today))+(" · "+host.t("daily_best")%today_best if today_best>0 else "")+(" · "+host.t("streak_days")%days if days>0 else "")
			host.action(daily_label,host.request_restart.bind(today)).name="CampaignDaily"
			var report: Button=null
			if not host.saved.is_empty() and bool(host.saved.get("completed",false)):
				report=host.action(host.t("report"),func():
					if host.world.restore(host.saved):host.menu_kind="complete";host.new_best=false;host.build_ui())
				report.name="CampaignLastReport"
			# Creation order is the focus order: rows read left to right.
			var practice: Button=null
			if not CampaignPractice.reached(host.saved).is_empty():
				practice=host.action(host.t("practice"),func():CampaignPractice.open_chooser(host))
				practice.name="CampaignPractice"
			var style:=host.action(host.t("style")+" · "+host.t("style_"+host.cosmetic),func():host.menu_kind="style";host.build_ui())
			style.name="CampaignStyle"
			var main:=host.action(host.t("back"),host.return_main)
			main.name="CampaignBriefingMain"
			# Paired rows keep the briefing as short as it was before the style page.
			if report!=null and practice!=null:
				CampaignFieldUI.pair(host,report,practice)
				CampaignFieldUI.pair(host,style,main)
			elif report!=null:
				CampaignFieldUI.pair(host,report,style)
				host.column.move_child(main,-1)
			elif practice!=null and not host.portrait:
				# Practice, style and main menu share one row: no taller than before.
				CampaignPractice.add_row(host,[practice,style,main])
			elif practice!=null:
				CampaignFieldUI.pair(host,practice,style)
				host.column.move_child(main,-1)
			else:CampaignFieldUI.pair(host,style,main)
		"help":
			# Two short instruction pairs keep the real chosen font and 200%
			# text readable. System fonts have different line heights on Linux,
			# Windows and mobile; do not shrink text or hide the Skip action.
			var pages: Array[String]=[]
			var sentences: PackedStringArray=host.t("help").split(". ",false)
			for index in range(0,sentences.size(),2):
				var message: String=". ".join(sentences.slice(index,mini(index+2,sentences.size())))
				if not message.ends_with(".") and not message.ends_with("。"):message+="."
				pages.append(message)
			pages.append(host.t("touch") if host.touch_mode else CampaignInput.pad_help(host) if not Input.get_connected_joypads().is_empty() else host.t("keys"))
			pages.append(host.t("help_rescue"))
			pages.append(host.t("help_route"))
			if host.world.character in host.world.CHARGE_HEROES:pages.append(host.t("rabbit_jump_help"))
			if host.world.character in ["aion","sheep","rabbit","eren","frog","armadillo"]:pages.append(RunnerFrontText.mission_ability(host.language,host.world.character))
			if host.world.character=="owl":pages.append(host.t("owl"))
			host.column.add_child(host.paragraph(pages[clampi(host.help_step,0,pages.size()-1)]))
			if host.options.text_scale<=1.5:
				var example:=CampaignPresentation.new();example.host=host;example.tutorial_topic="help";example.topic_index=mini(host.help_step,4);example.custom_minimum_size=Vector2(180,68);example.mouse_filter=Control.MOUSE_FILTER_IGNORE;host.column.add_child(example)
			host.action(host.t("next"),func():
				host.help_step+=1
				if host.help_step>=pages.size():host.finish_help()
				else:host.build_ui(),true).name="CampaignGo"
			host.action(host.old("story_skip"),host.finish_help)
			host.action(host.workshop_word("open"),host.open_workshop_replay).name="CampaignWorkshopPractice"
		"paused":
			host.action(host.old("resume"),host.close_menu,true).name="CampaignResume"
			if host.workshop!=null:
				host.action(host.workshop_word("retry"),host.begin_workshop).name="WorkshopRestart"
				host.action(host.workshop_word("map"),host.open_workshop_map).name="WorkshopPauseMap"
				host.action(host.workshop_exit_label(),host.finish_workshop).name="WorkshopPauseExit"
				if host.workshop_return==null:
					host.action(host.t("back"),host.return_main).name="WorkshopPauseMain"
			elif CampaignPractice.active(host):
				CampaignFieldUI.add_pause_actions(host)
				CampaignPractice.add_pause_actions(host)
			else:
				CampaignFieldUI.add_pause_actions(host)
				var controls:=host.action(host.t("controls"),func():host.help_return="paused";host.menu_kind="help";host.help_step=0;host.build_ui())
				var settings:=host.action(host.t("settings"),func():host.menu_previous="paused";host.menu_kind="settings";host.settings_page=0;host.build_ui())
				controls.name="CampaignControls";settings.name="CampaignSettings"
				var restart:=host.action(host.t("restart_mission"),func():host.request_restart(host.world.daily));restart.name="CampaignRestart"
				var main:=host.action(host.t("back"),host.return_main);main.name="CampaignPauseMain"
				if host.touch_mode or (host.view_h<620. and host.options.text_scale>=1.5):
					CampaignFieldUI.pair(host,controls,settings)
					CampaignFieldUI.pair(host,restart,main)
		"confirm_restart":
			var warning:=host.paragraph(host.t("confirm_restart_body"),18)
			warning.accessibility_name=warning.text
			host.column.add_child(warning)
			host.action(host.t("confirm_restart_cancel"),host.cancel_restart,true).name="CampaignCancelRestart"
			var confirm_key: String="restart" if host.restart_from in ["","workshop_pause","briefing"] else "restart_mission"
			host.action(host.t(confirm_key),host.confirm_restart).name="CampaignConfirmRestart"
		"map":CampaignFieldUI.build_map(host)
		"equipment":CampaignFieldUI.build_equipment(host)
		"style":CampaignCosmetics.build_page(host)
		"dead" when CampaignPractice.active(host):CampaignPractice.build_dead(host)
		"practice":CampaignPractice.build_chooser(host)
		"practice_result" when not rematch_result:CampaignPractice.build_result(host)
		"dead":
			host.column.add_child(host.paragraph(host.old("score")+" %05d · " % host.world.score+host.t(host.world.checkpoint),20))
			host.action(host.t("restart"),func():host.begin_new(host.world.daily),true).name="CampaignRestart"
			host.action(host.t("back"),host.return_main)
		"complete","practice_result":
			host.menu.custom_minimum_size.x=minf(host.view_w-32.,480.)
			host.menu.size.x=host.menu.custom_minimum_size.x
			add_result_head(host)
			host.action(host.t("back"),host.return_main,true).name="CampaignReportMain"
		"settings":build_settings(host)
	if not host.save_ok:
		host.save_message=host.paragraph(host.t("save_failed"),16);host.column.add_child(host.save_message)
		host.action(host.t("save_retry"),func():host.save_checkpoint();host.build_ui())
	if host.menu_kind=="complete" or rematch_result:
		var center:=CenterContainer.new()
		center.mouse_filter=Control.MOUSE_FILTER_IGNORE
		center.size=Vector2(host.view_w,host.view_h)
		host.ui.add_child(center)
		host.menu.reparent(center,false)
		host.buttons[0].grab_focus()
		host.focus_index=0
	else:
		host.fit_menu.call_deferred(host.menu)

static func add_result_head(host: AionCampaignGame) -> void:
	var head:=HBoxContainer.new()
	head.add_theme_constant_override("separation",16)
	host.column.add_child(head)
	var grade:=CampaignRank.grade(host.world)
	var badge:=CampaignRankBadge.new()
	badge.name="CampaignRankBadge"
	badge.grade=grade
	badge.font=host.ui.theme.default_font
	badge.palette=host.options.colors.duplicate()
	var side:=float(host.font_size(34))*1.9
	badge.custom_minimum_size=Vector2(side,side)
	badge.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	badge.mouse_filter=Control.MOUSE_FILTER_IGNORE
	badge.accessibility_name=host.t("rank_label")%grade
	head.add_child(badge)
	host.result_badge=badge
	host.result_score=host.headline(host.old("score")+" %05d"%host.world.score,30)
	host.result_score.name="CampaignResultScore"
	host.result_score.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	host.result_score.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	host.result_score.add_theme_color_override("font_color",host.options.color("accent"))
	head.add_child(host.result_score)

static func elapsed_time(seconds: float) -> String:
	return "%02d:%02d"%[int(seconds)/60,int(seconds)%60]

static func result_tally(host: AionCampaignGame) -> Dictionary:
	var rescue_points:=host.world.life_rescues()*AionCampaignWorld.KEEPER_BONUS
	var tally_bonus:=AionCampaignWorld.CLEAR_BONUS+rescue_points
	if not host.world.awarded.has("mission:1") or host.world.score<tally_bonus:return {}
	return {"field_points":host.world.score-tally_bonus,"clear_bonus":AionCampaignWorld.CLEAR_BONUS,"rescue_bonus":rescue_points}

static func result_breakdown(host: AionCampaignGame) -> String:
	var tally:=host.result_tally()
	var values: Array[String]=[]
	for key: String in tally:values.append(host.t(key)+" %d"%tally[key])
	return " · ".join(values)

static func report_lines(host: AionCampaignGame) -> Array[String]:
	var gun_names: Array=[]
	var vehicle_names: Array=[]
	for key in host.world.weapons_used:gun_names.append(host.t(key))
	for key in host.world.vehicles_used:vehicle_names.append(host.t(key))
	var roles: Dictionary={}
	for role in host.world.rescue_roles.values():roles[str(role)]=int(roles.get(str(role),0))+1
	var roles_text: Array[String]=[]
	for role in roles:roles_text.append(host.t(str(role))+" ×"+str(roles[role]))
	var record: Dictionary=Dictionary(Dictionary(host.saved.get("performance",{})).get("hero:"+host.world.character,{}))
	var values: Array[String]=[host.t("route")+": "+" → ".join(host.world.route.map(func(s):return host.t(s))),
		host.t("elapsed")+": "+elapsed_time(host.world.time)+" · "+host.t("defeated")+": "+str(host.world.kills)+" · "+host.t("best_chain")+": "+str(host.world.best_chain),
		host.t("damage_taken")+": "+str(host.world.losses)+" · "+host.t("secrets_found")+": "+str(CampaignStory.secret_count(host.world)),
		host.t("keepers")+": "+str(host.world.rescued.size())+" · "+host.t("arena")+": "+host.t("won"),
		host.old("best")+": %05d"%int(host.saved.get("best_score",host.world.score)),
		host.t("fastest")+": "+elapsed_time(float(record.get("time",host.world.time)))+" · "+host.t("best_rescues")+": "+str(record.get("rescues",host.world.rescued.size()))]
	var tally:=host.result_breakdown()
	if not tally.is_empty():values.append(tally)
	values.append(host.t("progress_run")%[host.world.run_medals.size(),host.world.run_berries.size()])
	values.append(host.t("rank_label")%CampaignRank.grade(host.world)+" · "+host.t("rank_breakdown")%[CampaignRank.total(host.world),
		CampaignRank.part_points(host.world,"rescue"),CampaignRank.part_points(host.world,"damage"),
		CampaignRank.part_points(host.world,"secret"),CampaignRank.part_points(host.world,"chain"),
		CampaignRank.part_points(host.world,"continue")])
	values.append(host.t("life_rescues")+" %d · "%host.world.life_rescues()+host.t("continue_count")+" %d"%host.world.continues_used)
	if host.new_best:values.append(host.t("new_best"))
	# Long inventories are individual facts, so ten weapons cannot create one
	# unbounded paragraph at 200% text in a short landscape viewport.
	for group in [["used_weapons",gun_names],["used_vehicles",vehicle_names],["rescued_roles",roles_text]]:
		if group[1].is_empty():values.append(host.t(group[0])+": —")
		else:
			for entry in group[1]:values.append(host.t(group[0])+": "+str(entry))
	return values

static func settings_change(host: AionCampaignGame,key: String) -> void:
	match key:
		"theme":host.options.theme_mode=["dark","light","system"][( ["dark","light","system"].find(host.options.theme_mode)+1)%3];host.options.resolve_theme()
		"font":host.options.font_mode="readable" if host.options.font_mode=="pixel" else "pixel"
		"text":
			var sizes:=[1.,1.25,1.5,2.]
			var at:=sizes.find(host.options.text_scale)
			host.options.text_scale=sizes[(at+1)%sizes.size()] if at>=0 else 1.
		"motion":host.options.reduced_motion=not host.options.reduced_motion
		"audio":host.audio_enabled=not host.audio_enabled
		"haptics":host.pad.haptics=not host.pad.haptics
		"language":
			var locales: Array=GameText.LANGUAGES
			host.language=str(locales[(locales.find(host.language)+1)%locales.size()])
			if OS.has_feature("web"):
				# The web update offer reads its language from the canvas.
				var canvas=JavaScriptBridge.get_interface("document").getElementById("canvas")
				if canvas!=null:canvas.setAttribute("lang",host.language)
	var cfg:=ConfigFile.new();cfg.load("user://save.cfg");RunnerBrowserSave.restore(cfg);host.options.save_to(cfg)
	cfg.set_value("prefs","audio",host.audio_enabled)
	cfg.set_value("prefs","pad_haptics",host.pad.haptics)
	cfg.set_value("prefs","language",host.language)
	if key=="language":cfg.set_value("prefs","language_override",true);cfg.set_value("prefs","language_mode_revision",2)
	host.settings_ok=CampaignSave.persist_preferences(cfg)
	host.ui.theme=host.options.theme(AionCampaignGame.FONT);host.view.font=host.options.font_for(AionCampaignGame.FONT);host.build_ui("CampaignSetting_"+key)

const SETTINGS_PAGES := [["language","theme","font"],["text","motion"],["audio","haptics"]]

static func build_settings(host: AionCampaignGame) -> void:
	if not host.settings_ok:host.column.add_child(host.paragraph(host.t("prefs_failed"),17))
	for key: String in SETTINGS_PAGES[host.settings_page]:
		var value: String
		match key:
			"language":value=str(GameText.LANGUAGE_NAMES.get(host.language,host.language))
			"theme":value=host.old("theme_"+host.options.theme_mode)
			"font":value=host.old("font_"+host.options.font_mode)
			"text":value=str(roundi(host.options.text_scale*100.))+"%"
			"motion":value=host.old("on" if host.options.reduced_motion else "off")
			"audio":value=host.old("on" if host.audio_enabled else "off")
			"haptics":value=host.old("on" if host.pad.haptics else "off")
		var setting_label:=host.old("language") if key=="language" else host.old("pad_haptics") if key=="haptics" else host.t("setting_"+key)
		host.action(setting_label+": "+value,settings_change.bind(host,key)).name="CampaignSetting_"+key
	var nav:=HBoxContainer.new()
	nav.add_theme_constant_override("separation",8)
	nav.set_meta("menu_pin",true)
	host.column.add_child(nav)
	for direction in [-1,1]:
		var destination: int=host.settings_page+direction
		if destination<0 or destination>=SETTINGS_PAGES.size():continue
		var page:=host.action(host.old("page_previous" if direction<0 else "page_next"),
			func():host.settings_page=destination;host.build_ui())
		page.name="CampaignSettingsPrevious" if direction<0 else "CampaignSettingsNext"
		page.reparent(nav,false)
		page.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var back:=host.action(host.old("back"),host.menu_back)
	back.name="CampaignSettingsBack"
	back.set_meta("menu_pin",true)

static func update_continue_offer(host: AionCampaignGame) -> void:
	var seconds:=ceili(host.world.continue_remaining)
	if is_instance_valid(host.offer_label) and seconds!=host.offered_second:
		host.offered_second=seconds
		host.offer_label.text=str(seconds)

static func build_continue_picker(host: AionCampaignGame) -> void:
	host.menu=PanelContainer.new();host.menu.name="CampaignMenu";host.ui.add_child(host.menu)
	host.menu.add_theme_stylebox_override("panel",host.options.menu_panel(10))
	host.menu.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	host.menu.custom_minimum_size.x=minf(host.view_w-24.,322.+76.*maxf(0.,host.options.text_scale-1.))
	host.menu.position=Vector2(12.,12.)
	host.column=VBoxContainer.new();host.column.add_theme_constant_override("separation",6);host.menu.add_child(host.column)
	var header:=HBoxContainer.new();host.column.add_child(header)
	var title:=host.label(host.menu_title(),17);title.size_flags_horizontal=Control.SIZE_EXPAND_FILL;header.add_child(title)
	host.offer_label=host.label("",26);host.offer_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	host.offer_label.custom_minimum_size.x=host.font_size(36)
	host.offer_label.add_theme_color_override("font_color",host.options.color("accent"));header.add_child(host.offer_label)
	host.offered_second=-1;update_continue_offer(host)
	var paging:=HBoxContainer.new();paging.add_theme_constant_override("separation",6);host.column.add_child(paging)
	var hit_size:=48.
	if host.touch_mode:
		var logical_to_screen:=host.screen_transform.x.x
		if OS.has_feature("web"):
			logical_to_screen*=float(JavaScriptBridge.eval("window.innerWidth"))/maxf(1.,host.get_viewport_rect().size.x)
		else:logical_to_screen/=maxf(1.,DisplayServer.screen_get_scale())
		hit_size=maxf(hit_size,44./maxf(.5,logical_to_screen))
	var confirm:=host.action(host.t("continue_enter"),host.confirm_continue,true);confirm.name="ArcadeConfirmHero"
	confirm.custom_minimum_size.y=maxf(confirm.custom_minimum_size.y,hit_size)
	for direction in [-1,1]:
		var button:=host.action("‹" if direction<0 else "›",func():host.page_continue_hero(direction))
		button.tooltip_text=host.t("previous_hero" if direction<0 else "next_hero")
		button.custom_minimum_size=Vector2(hit_size,maxf(button.custom_minimum_size.y,hit_size))
		button.name="ArcadePreviousHero" if direction<0 else "ArcadeNextHero"
		button.reparent(paging,false)
	host.picker_preview=AionCampaignGame.HeroPreview.new();host.picker_preview.portrait_art=true
	host.picker_preview.hero=host.world.continue_hero;host.picker_preview.animate=host.motion_enabled and not host.options.reduced_motion
	host.picker_preview.custom_minimum_size=Vector2(70.,56.);host.picker_preview.set_select_state("select")
	paging.add_child(host.picker_preview);paging.move_child(host.picker_preview,1)
	host.picker_info=host.paragraph(host.old("name_"+host.world.continue_hero),18)
	host.picker_info.size_flags_horizontal=Control.SIZE_EXPAND_FILL;host.picker_info.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	paging.add_child(host.picker_info);paging.move_child(host.picker_info,2)
	host.fit_menu.call_deferred(host.menu)

static func add_style_news(host: AionCampaignGame) -> void:
	var news:=host.paragraph(host.t("style_unlocked")%", ".join(host.style_news.map(func(id):return host.t("style_"+str(id)))),17)
	news.name="CampaignStyleUnlocked"
	news.add_theme_color_override("font_color",host.options.color("success"))
	host.column.add_child(news)
