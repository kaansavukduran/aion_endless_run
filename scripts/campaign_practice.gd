class_name CampaignPractice
extends RefCounted
## 0.75 section practice and boss rematch. A practice run is an ordinary
## world that starts at a reached section's entry checkpoint with the default
## rally stock (the same kit a checkpoint without a recorded rally restores:
## pistol 36, five grenades, a flock of one, no upgrade) and ends when the
## player leaves the section or the Root Engine falls.
##
## Section medals and hidden strawberries earned in practice are merged into
## the profile. Nothing else is written: the mission checkpoint, best score,
## fastest clear, S rank, daily result and daily streak stay exactly as they
## were, because CampaignSave.save_checkpoint hands every practice save to
## save_profile below instead of writing a snapshot.

## Practice entries in mission order; forks are passages, not sections.
const SECTIONS := ["shore","quay","canopy","causeway","water","terrace","roots","relay","arena"]
## Route choices that lead to a branch section (display only: `route` never
## changes play).
const ROUTE_TO := {"canopy":["canopy"],"causeway":["causeway"],"water":["water"],"terrace":["canopy","terrace"],"roots":["canopy","roots"]}

## Sections this profile has entered, in mission order. Everything comes from
## data saves already hold: the profile's section map (0.68+), earned medal and
## strawberry ids, and the checkpoint's own discovered map and position, so
## saves made before 0.68 list what they reached without a migration.
static func reached(profile: Dictionary) -> Array:
	var seen:={}
	if profile.is_empty():return []
	for key in ["sections","medals","berries"]:
		var record=profile.get(key,{})
		if record is Dictionary:
			for id in record:seen[str(id).get_slice(":",0)]=true
	var discovered=profile.get("discovered",{})
	if discovered is Dictionary:
		for id in discovered:
			if str(id).begins_with("map:section:"):seen[str(id).trim_prefix("map:section:")]=true
	if profile.get("checkpoint","") is String:seen[str(profile.get("checkpoint",""))]=true
	if bool(profile.get("completed",false)):seen["arena"]=true
	return SECTIONS.filter(func(id):return seen.has(id))

static func known(profile: Dictionary,key: String) -> Dictionary:
	var record=profile.get(key,{})
	return record.duplicate() if record is Dictionary else {}

static func active(host: AionCampaignGame) -> bool:
	return host.practice_section!=""

static func open_chooser(host: AionCampaignGame) -> void:
	host.release_all()
	host.menu_kind="practice"
	host.build_ui()

## Starts (or restarts) practice in `section` with the selected hero.
static func start(host: AionCampaignGame,section: String) -> void:
	if not section in reached(host.saved):return
	host.release_all()
	var w:=AionCampaignWorld.new()
	var warm: bool=host.world.prewarm_art
	# begin() always loads the shore first; only the practised section warms art.
	w.prewarm_art=false
	w.begin(host.selected_hero)
	w.prewarm_art=warm
	w.route.assign(ROUTE_TO.get(section,[]))
	w.load_section(section)
	w.state="playing"
	# What the profile held at the start, so the result can say what is new.
	w.set_meta("practice_known",{"medals":known(host.saved,"medals"),"berries":known(host.saved,"berries")})
	host.practice_section=section
	host.practice_result={}
	host.world=w;host.view.world=w
	host.menu_kind="";host.presentation_stage="";host.presentation_time=0.
	host.fade=-1.;host.fade_loaded=false;host.impact_hold=0.
	host.help_step=0;host.help_return="";host.boss_announced=false
	host.new_best=false;host.style_news=[]
	host.hud_goal_context="";host.walk_assist_needs_step=false;host.checkpoint_invalid=false
	host.view.camera_x=0.;host.view.camera_y=0.;host.camera_pan_x=0.
	host.update_campaign_camera(0.,true)
	host.sound("mission_start")
	host.build_ui()

static func retry(host: AionCampaignGame) -> void:
	start(host,host.practice_section)

## Leaves practice and puts an idle world back, as the briefing has.
static func stop(host: AionCampaignGame) -> void:
	if not active(host):return
	save_profile(host)
	host.release_all()
	host.run_live=false # The practice world is never the saved mission.
	host.practice_section=""
	host.practice_result={}
	host.fade=-1.;host.presentation_stage=""
	host.world=AionCampaignWorld.new();host.world.begin(host.selected_hero);host.view.world=host.world

static func choose_other(host: AionCampaignGame) -> void:
	stop(host)
	open_chooser(host)

static func leave(host: AionCampaignGame) -> void:
	stop(host)
	host.menu_kind="briefing"
	host.return_main()

## Called every frame before the simulation (through the host's result-score
## forwarder). A section is cleared when its exit walk reaches the edge, just
## before the travel fade would load the next section (with reduced motion
## that fade loads within the same frame); the arena is cleared when the Root
## Engine falls.
static func step(host: AionCampaignGame,dt: float) -> void:
	if not active(host) or not host.practice_result.is_empty():return
	var w:=host.world
	if w.section!=host.practice_section:
		# Missed exit (a frame longer than the walk step): the next section
		# loaded already. Its medals were recorded on the way out.
		finish(host,false);return
	if w.section=="arena":
		if w.state=="victory":finish(host,false)
	elif w.state=="travel" and (host.fade>=0. or exit_reached(w,dt)):
		finish(host,true)

## True when this frame's exit walk would reach the section edge.
static func exit_reached(w: AionCampaignWorld,dt: float) -> bool:
	if w.mount_transition!="" or bool(w.mount.ridden):return false
	var end_x: float=CampaignRoutes.EXIT_X+140. if CampaignRoutes.is_fork(w.section) else w.length()-12.
	var next_x: float=w.player.x+235.*clampf(dt,0.,.05)+1.
	return next_x>=end_x or not CampaignGround.has_floor(CampaignVehicles.support_below(w,minf(next_x,end_x),w.player.y))

static func finish(host: AionCampaignGame,section_exit: bool) -> void:
	var w:=host.world
	var section: String=host.practice_section
	# The arena win already ran finish_section inside damage_boss.
	if section_exit:CampaignProgress.finish_section(w)
	var start: Dictionary=w.get_meta("practice_known",{})
	var before: Dictionary=start.get("medals",{})
	var berries: Dictionary=start.get("berries",{})
	var medals: Array=[]
	var fresh: Array=[]
	for medal in CampaignProgress.offered(section):
		var id: String=section+":"+str(medal)
		if w.run_medals.has(id):
			medals.append(medal)
			if not before.has(id):fresh.append(medal)
	var berry_id: String=section+":berry"
	if w.section!=section:w.state="paused"
	host.practice_result={"section":section,"time":w.time,"kills":w.kills,"chain":w.best_chain,"medals":medals,"new":fresh,
		"berry":w.run_berries.has(berry_id),"berry_new":w.run_berries.has(berry_id) and not berries.has(berry_id)}
	save_profile(host)
	if section_exit:
		host.fade=-1.
		if is_instance_valid(host.fade_panel):host.fade_panel.color.a=0.
		w.state="paused"
	w.stop_inputs()
	CampaignInput.capture_report_inputs(host)
	host.release_all()
	host.menu_kind="practice_result"
	host.sound("complete")
	host.build_ui()

## The only write a practice run makes: medals, strawberries and reached
## sections merged into the saved profile, which keeps every mission field.
static func save_profile(host: AionCampaignGame) -> void:
	if host.saved.is_empty():return
	var w:=host.world
	var changed:=false
	for pair in [["medals",w.run_medals],["berries",w.run_berries]]:
		var merged: Dictionary=host.saved.get(pair[0],{}).duplicate() if host.saved.get(pair[0],{}) is Dictionary else {}
		for id in pair[1]:
			if not merged.has(id):merged[id]=true;changed=true
		host.saved[pair[0]]=merged
	var sections: Dictionary=host.saved.get("sections",{}).duplicate() if host.saved.get("sections",{}) is Dictionary else {}
	for id in w.discovered:
		var key: String=str(id)
		if key.begins_with("map:section:") and not sections.has(key.trim_prefix("map:section:")):
			sections[key.trim_prefix("map:section:")]=true;changed=true
	host.saved["sections"]=sections
	if changed or not host.save_ok:host.save_ok=host.persist_profile()

static func medal_count(profile: Dictionary,section: String) -> int:
	var medals=profile.get("medals",{})
	if not medals is Dictionary:return 0
	return CampaignProgress.offered(section).filter(func(m):return medals.has(section+":"+str(m))).size()

static func caption(host: AionCampaignGame,section: String) -> String:
	var name: String=host.t("practice_boss") if section=="arena" else host.t(section)
	var text: String=name+" · %d/%d"%[medal_count(host.saved,section),CampaignProgress.offered(section).size()]
	var berries=host.saved.get("berries",{})
	if berries is Dictionary and berries.has(section+":berry"):text+=" · "+host.t("practice_berry")
	return text

## Chooser: one button per reached section (the boss as its own entry).
static func build_chooser(host: AionCampaignGame) -> void:
	var compact: bool=host.options.text_scale>1.5 and host.view_h<760.
	if compact:
		host.column.add_theme_constant_override("separation",6)
		host.menu.add_theme_stylebox_override("panel",host.options.style("surface","border",12))
	else:
		var note: Label=host.paragraph(host.t("practice_note"),17)
		note.name="CampaignPracticeNote"
		host.column.add_child(note)
	var grid:=GridContainer.new()
	grid.name="CampaignPracticeGrid"
	# Three columns keep all nine entries on one short screen; large text uses two.
	grid.columns=1 if host.portrait else (2 if compact else 3)
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",6 if compact else 8)
	host.column.add_child(grid)
	var list:=reached(host.saved)
	if list.is_empty():host.column.add_child(host.paragraph(host.t("practice_none"),17))
	for section in list:
		var text:=caption(host,section)
		var button: Button=host.action(text,func():start(host,section),section=="arena")
		button.name="CampaignPractice_"+section
		button.accessibility_name=text
		button.reparent(grid,false)
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var back: Button=host.action(host.t("back"),func():stop(host);host.menu_kind="briefing";host.build_ui())
	back.name="CampaignPracticeBack"
	if not host.portrait and list.size()%grid.columns!=0:
		back.reparent(grid,false)
		back.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	else:back.set_meta("menu_pin",true)

static func medal_names(host: AionCampaignGame,list: Array) -> String:
	return ", ".join(list.map(func(m):return host.t("practice_medal_"+str(m))))

## Short practice result: time, kills, best chain, medals and strawberry.
static func build_result(host: AionCampaignGame) -> void:
	var result: Dictionary=host.practice_result
	var compact: bool=host.options.text_scale>1.5 and host.view_h<760.
	if compact:
		host.column.add_theme_constant_override("separation",6)
		host.menu.add_theme_stylebox_override("panel",host.options.style("surface","border",12))
	var section: String=str(result.get("section",host.practice_section))
	var head: Label=host.headline(host.t("practice_boss") if section=="arena" else host.t(section),24 if compact else 28)
	head.name="CampaignPracticeSection"
	head.add_theme_color_override("font_color",host.options.color("accent"))
	host.column.add_child(head)
	var stats: Label=host.paragraph(host.t("elapsed")+" "+CampaignMenus.elapsed_time(float(result.get("time",0.)))+" · "+host.t("practice_kills")%int(result.get("kills",0))+" · "+host.t("best_chain")+" "+str(int(result.get("chain",0))),18)
	stats.name="CampaignPracticeStats"
	host.column.add_child(stats)
	var medals: Array=result.get("medals",[])
	var line: String=host.t("practice_medals")%medal_names(host,medals) if not medals.is_empty() else host.t("practice_no_medal")
	var fresh: Array=result.get("new",[])
	if not fresh.is_empty():line+=" · "+host.t("practice_new")%fresh.size()
	var medal_line: Label=host.paragraph(line,18)
	medal_line.name="CampaignPracticeMedals"
	medal_line.add_theme_color_override("font_color",host.options.color("success" if not medals.is_empty() else "muted"))
	host.column.add_child(medal_line)
	if bool(result.get("berry",false)):
		var berry: Label=host.paragraph(host.t("berry_found"),17)
		berry.name="CampaignPracticeBerry"
		berry.add_theme_color_override("font_color",host.options.color("success"))
		host.column.add_child(berry)
	var again: Button=host.action(host.t("practice_retry"),func():retry(host),true);again.name="CampaignPracticeRetry"
	var other: Button=host.action(host.t("practice_other"),func():choose_other(host));other.name="CampaignPracticeOther"
	var main: Button=host.action(host.t("practice_main"),func():leave(host));main.name="CampaignPracticeMain"
	add_row(host,[again,other,main])

## Death and pause in practice offer the practice actions instead of a new mission.
static func build_dead(host: AionCampaignGame) -> void:
	host.column.add_child(host.paragraph(host.t("practice")+" · "+(host.t("practice_boss") if host.practice_section=="arena" else host.t(host.practice_section)),20))
	var again: Button=host.action(host.t("practice_retry"),func():retry(host),true);again.name="CampaignPracticeRetry"
	var other: Button=host.action(host.t("practice_other"),func():choose_other(host));other.name="CampaignPracticeOther"
	var main: Button=host.action(host.t("practice_main"),func():leave(host));main.name="CampaignPracticeMain"
	add_row(host,[again,other,main])

static func add_pause_actions(host: AionCampaignGame) -> void:
	var again: Button=host.action(host.t("practice_retry"),func():retry(host));again.name="CampaignPracticeRetry"
	var other: Button=host.action(host.t("practice_other"),func():choose_other(host));other.name="CampaignPracticeOther"
	CampaignFieldUI.pair(host,again,other)
	var settings: Button=host.action(host.t("settings"),func():host.menu_previous="paused";host.menu_kind="settings";host.settings_page=0;host.build_ui())
	settings.name="CampaignSettings"
	var main: Button=host.action(host.t("practice_main"),func():leave(host));main.name="CampaignPracticeMain"
	CampaignFieldUI.pair(host,settings,main)

## Three actions share a row in landscape; portrait stacks them.
static func add_row(host: AionCampaignGame,list: Array) -> void:
	if host.portrait:return
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",8)
	host.column.add_child(row)
	for button in list:
		button.reparent(row,false)
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
