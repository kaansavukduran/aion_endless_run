class_name AionCampaignGame
extends Node2D

const Words = preload("res://scripts/campaign_text.gd")
const FONT = preload("res://assets/fonts/Jersey10-Regular.ttf")
const TRAVEL_DURATION := .36
const REDUCED_TRAVEL_DURATION := .1
const ARENA_CAMERA_BODY := Vector2(175.,270.)
## Readability floor: no campaign text renders below this many CSS pixels.
const MIN_TEXT_PX := 16.
## The live HUD strip reads at least as large as this many CSS pixels of body text.
const HUD_TEXT_PX := 15.
## A 20-point paragraph renders at least this large on small screens.
const BODY_TEXT_PX := 16.
## Touch landscape draws the world larger. The ground keeps its world height
## (everything above it stays in view) and the camera anchor moves left so the
## distance visible ahead of the hero matches the unzoomed framing.
const TOUCH_WORLD_ZOOM := 1.12
const CAMERA_ANCHOR := .34
const MIN_DISPLAY_UNIT := .45
const GRENADE_SOUNDS := {
	"grenade":preload("res://assets/audio/grenade-release.wav"),
	"grenade_bounce":preload("res://assets/audio/grenade-bounce.wav"),
	"grenade_blast":preload("res://assets/audio/grenade-blast.wav"),
	"rocket_impact":preload("res://assets/audio/rocket-impact.wav"),
	"hero_roll":preload("res://assets/audio/hero-roll.wav"),
	"hero_tongue":preload("res://assets/audio/hero-tongue.wav"),
	"hero_contact":preload("res://assets/audio/hero-contact.wav"),
	"sprint_ignite":preload("res://assets/audio/sprint-ignite.wav"),
	"boss_charge_warning":preload("res://assets/audio/root-charge.wav")
}
const ENCOUNTER_SOUNDS := {
	"boss_phase_2":"res://assets/audio/m1-boss-phase-2.wav",
	"boss_phase_3":"res://assets/audio/m1-boss-phase-3.wav",
	"boss_wave":"res://assets/audio/m1-finale-forge-wave.wav",
	"boss_wave_echo":"res://assets/audio/m1-finale-forge-echo.wav",
	"boss_eruption":"res://assets/audio/m1-finale-forge-eruption.wav",
	"boss_core_open":"res://assets/audio/m1-finale-forge-core.wav",
	"boss_lantern":"res://assets/audio/m1-finale-forge-lantern.wav",
	"hive_crash":"res://assets/audio/m1-hive-impact.wav",
	"hive_ready":"res://assets/audio/m1-hive-ready.wav",
	"hive_drop":"res://assets/audio/m1-hive-drop.wav",
	"hive_splash":"res://assets/audio/m1-hive-splash.wav",
	"assist_stone":"res://assets/audio/m1-assist-stone.wav",
	"assist_bite":"res://assets/audio/m1-assist-bite.wav",
	"defeat_landing":"res://assets/audio/m1-defeat-landing.wav",
	"turret_ready":"res://assets/audio/m1-turret-ready.wav",
	"turret_fire":"res://assets/audio/m1-turret-fire.wav",
	"turret_hit":"res://assets/audio/m1-turret-hit.wav",
	"turret_break":"res://assets/audio/m1-turret-break.wav"
}
const WEAPON_SOUNDS := {
	"pistol":preload("res://assets/audio/fire-pistol.wav"),
	"heavy":preload("res://assets/audio/fire-heavy.wav"),
	"scatter":preload("res://assets/audio/fire-scatter.wav"),
	"arc":preload("res://assets/audio/fire-arc.wav"),
	"beam":preload("res://assets/audio/fire-beam.wav"),
	"disc":preload("res://assets/audio/fire-disc.wav"),
	"harpoon":preload("res://assets/audio/fire-harpoon.wav"),
	"seeker":preload("res://assets/audio/fire-seeker.wav"),
	"spore":preload("res://assets/audio/fire-spore.wav"),
	"rocket":preload("res://assets/audio/fire-rocket.wav"),
	"nova":preload("res://assets/audio/fire-nova.wav"),
	"skimmer":preload("res://assets/audio/fire-skimmer.wav"),
	"wind":preload("res://assets/audio/fire-wind.wav"),
	"shell":preload("res://assets/audio/fire-shell.wav"),
	"drill":preload("res://assets/audio/fire-drill.wav")
}
var world := AionCampaignWorld.new()
var workshop_on_ready := false
var workshop: CampaignWorkshop
var workshop_return: AionCampaignWorld
var workshop_camera := Vector3.ZERO
var workshop_go: Button
var workshop_advanced: Button
var workshop_map: Button
## CSS (device-independent) pixels per logical UI unit.
var display_unit := 1.
## Fraction of the scene width kept behind the hero.
var camera_anchor := CAMERA_ANCHOR
## Scene width of the unzoomed framing; distances promised to the player use it.
var reference_scene_w := 1152.
var workshop_title: Label
var workshop_portrait: TextureRect
var workshop_exit_blocked := false
var workshop_bomb_aim_seen := false
## Game feel (CampaignFeel): hit-stop seconds still to hold, the gap before the
## next freeze and the time already held in this one; shake and haptic timers.
var impact_hold := 0.
var impact_cooldown := 0.
var impact_spent := 0.
var shake_time := 0.
var shake_length := 0.
var shake_amp := 0.
var shake_clock := 0.
var haptic_wait := 0.
var haptic_pulses := 0
var handheld_vibration := -1
# Focus lost outside live play: show Pause the moment play resumes.
var pause_when_playing := false
# The world holds a started or resumed mission (not the briefing's fresh world).
var quit_on_close := true # tests probe the close-time save without quitting
var run_live := false
# Ignore a confirm press for a beat after a mission report opens.
var report_guard_until := 0
## Off only in tests that compare a run with and without feel.
var feel_enabled := true
## Main-menu "Gentle camera and lightning effects" (prefs/effects); gates shake.
var effects_enabled := true
## The touch sprint hint and the rule that retires it for the run.
var boost_hint: Label
var hint_play := 0.
var hint_done := false
var hint_alpha := 1.
var defeat_sound_wait := 0.
var native_diagnostics := preload("res://scripts/campaign_native_diagnostics.gd").new()
var options := RunnerInterfaceOptions.new()
var pad := RunnerGamepad.new()
var selected_hero := "aion"
var language := "en"
var view: AionCampaignView
var layer: CanvasLayer
var ui: Control
var menu: PanelContainer
var column: VBoxContainer
var start_banner: Label
var start_banner_left := 0.
var subtitle: Label
var boss_health: ProgressBar
var pause_button: Button
var stick: AionCampaignStick
var actions: Dictionary = {}
var screen_transform := Transform2D.IDENTITY
var view_w := 1152.
var view_h := 648.
var portrait := false
var touch_mode := false
var camera_section := ""
var camera_direction := 1.
var camera_landing := Vector2.INF
var camera_pan_x := 0.
var menu_kind := "briefing"
var restart_from := ""
var restart_daily := ""
var hud_goal_context := ""
var hud_goal_until := 0.
var saved: Dictionary = {}
var save_ok := true
var buttons: Array[Button] = []
var focus_index := 0
var stick_touch := -1
var touch_actions: Dictionary = {}
var grenade_source := ""
var grenade_drag_origin := Vector2.ZERO
var grenade_drag := Vector2.ZERO
var grenade_drag_started := false
var grenade_pad_neutral := false
var held: Dictionary = {}
var movement_keys := {}
var left_down := false
var right_down := false
var up_down := false
var down_down := false
var mouse_stick := false
var mouse_axis := Vector2.ZERO
# Desktop pointer aim: the held gun turns toward the mouse in the play area.
var mouse_aim := false
var mouse_point := Vector2.ZERO
var pad_axis := Vector2.ZERO
var pad_look := Vector2.ZERO
var fade := -1.
var fade_loaded := false
var fade_panel: ColorRect
var boss_announced := false
var last_state := ""
var telemetry_clock := 0.
var save_message: Label
var audio_enabled := true
var motion_enabled := true
var audio_volume := .45
var voices: Array[AudioStreamPlayer] = []
var weapon_voice: AudioStreamPlayer
var sound_cache: Dictionary = {}
static var ambient_cache: Dictionary = {}
var ambient: AudioStreamPlayer
var ambient_key:=""
var ambient_started:=false
var ambient_starts:=0
var accessibility_callback: JavaScriptObject
var accessibility_stamp := ""
var active_input := "keyboard"
var ui_generation := 0
var ui_ready := false
var leaving_scene := false
var pad_menu_wait := 0.0
var help_step := 0
var hud_panel: CampaignHUD
var hud_items := ForgeItemBank.new()
var presentation_stage := ""
var presentation_time := 0.0
var presentation_skip: Button
var result_score: Label
var help_return := ""
var settings_page := 0
var menu_previous := "paused"
var new_best := false
var resume_on_ready := false
var application_active := true
var checkpoint_invalid := false
var launch_on_ready := false
var settings_ok := true
## 0.73.0: the chosen visual style (validated against the profile on load) and
## styles unlocked since they were last announced.
var cosmetic := CampaignCosmetics.DEFAULT
var style_news: Array = []
## 0.75: the section a practice run plays ("" in a mission) and its result;
## the stamped rank badge and new-best highlight of the mission result.
var practice_section := ""
var practice_result: Dictionary = {}
var result_badge: CampaignRankBadge

# The large data-campaign QA mirror is for browser automation or ?aion-qa only.
var web_qa := false
var web_hidden_callback: JavaScriptObject
var web_touch_cancel_callback: JavaScriptObject
var web_visible_callback: JavaScriptObject
var web_update_callback: JavaScriptObject
const REGION_MUSIC := {
 "shore":"forest", "quay":"quay", "fork_one":"junction", "water":"water", "canopy":"canopy",
 "fork_two":"summit", "terrace":"terrace", "roots":"roots", "causeway":"causeway", "relay":"relay", "arena":"arena"
}
var offer_label: Label
var offered_second := -1
var picker_preview: RunnerHeroPreview
var picker_info: Label
var confirm_buttons_down: Dictionary={}
var report_touches_down: Dictionary={}
var report_mouse_down := false
const HeroPreview=preload("res://scripts/hero_preview.gd")

func _ready() -> void:
	native_diagnostics.host=self
	var cfg := ConfigFile.new(); cfg.load("user://save.cfg")
	RunnerBrowserSave.restore(cfg)
	options.load_from(cfg); pad.load_from(cfg)
	audio_enabled=bool(cfg.get_value("prefs","audio",true));audio_volume=float(cfg.get_value("prefs","volume",.45))
	motion_enabled=bool(cfg.get_value("prefs","motion",true))
	effects_enabled=bool(cfg.get_value("prefs","effects",true))
	touch_mode=OS.has_feature("mobile")
	if OS.has_feature("web"): touch_mode=bool(JavaScriptBridge.eval("matchMedia('(pointer:coarse)').matches"))
	load_checkpoint()
	view=AionCampaignView.new();view.host=self;view.world=world;view.font=options.font_for(FONT);add_child(view)
	layer=CanvasLayer.new();add_child(layer)
	ui=Control.new();ui.mouse_filter=Control.MOUSE_FILTER_IGNORE;ui.theme=options.theme(FONT);layer.add_child(ui)
	if OS.has_feature("web"):
		accessibility_callback=JavaScriptBridge.create_callback(accessible_action)
		JavaScriptBridge.get_interface("window").aionAccessibleAction=accessibility_callback
		web_qa=bool(JavaScriptBridge.eval("navigator.webdriver===true||/[?&]aion-qa(=|&|$)/.test(location.search)"))
		# Godot's Web platform reports no focus loss for a hidden tab.
		web_hidden_callback=JavaScriptBridge.create_callback(on_web_page_hidden)
		JavaScriptBridge.get_interface("window").aionPageHidden=web_hidden_callback
		web_visible_callback=JavaScriptBridge.create_callback(on_web_page_visible)
		JavaScriptBridge.get_interface("window").aionPageVisible=web_visible_callback
		web_update_callback=JavaScriptBridge.create_callback(prepare_web_update)
		JavaScriptBridge.get_interface("window").aionSaveForUpdate=web_update_callback
		# Campaign replaces the menu scene and takes over the capture-phase
		# callback before Godot can see a DOM cancellation as a normal release.
		web_touch_cancel_callback=JavaScriptBridge.create_callback(cancel_web_touch)
		JavaScriptBridge.get_interface("window").aionCancelTouches=web_touch_cancel_callback
		JavaScriptBridge.eval("if(!window.aionTouchCancelInstalled){window.aionTouchCancelInstalled=true;window.addEventListener('touchcancel',()=>window.aionCancelTouches?.(),{capture:true,passive:true})}")
		JavaScriptBridge.eval("if(!window.aionVisibilityInstalled){window.aionVisibilityInstalled=true;document.addEventListener('visibilitychange',()=>{if(document.hidden)window.aionPageHidden?.();else window.aionPageVisible?.()})}")
		JavaScriptBridge.eval("if(!window.aionPageHideInstalled){window.aionPageHideInstalled=true;window.addEventListener('pagehide',()=>window.aionPageHidden?.())}")
		JavaScriptBridge.eval("(()=>{const c=document.getElementById('canvas');if(!c)return;['data-state','data-page','data-ui-ready','data-ui'].forEach(k=>c.removeAttribute(k));c.dataset.mode='campaign'})()")
	get_viewport().size_changed.connect(resize)
	Input.joy_connection_changed.connect(on_pad_connection)
	resize(false)
	if workshop_on_ready:begin_workshop()
	elif launch_on_ready:begin_new()
	elif resume_on_ready and saved_can_resume():resume_saved()
	else:
		world.begin(selected_hero)
		build_ui()

func _exit_tree() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("(()=>{const c=document.getElementById('canvas');c?.removeAttribute('data-campaign');c?.removeAttribute('data-mode');window.aionAccessibleAction=null;window.aionPageHidden=null;window.aionPageVisible=null;window.aionSaveForUpdate=null;window.aionCancelTouches=null})()")

func cancel_web_touch(_arguments: Array) -> void:
	if menu_kind in CampaignInput.REPORT_MENUS:CampaignInput.clear_report_pointers(self)
	for index in touch_actions:
		set_action(str(touch_actions[index]),"touch"+str(index),false,true)
	touch_actions.clear()
	if stick_touch>=0:
		stick_touch=-1
		if is_instance_valid(stick):stick.axis=Vector2.ZERO;stick.active=false;stick.queue_redraw()

func on_web_page_hidden(_arguments: Array) -> void:
	if not is_inside_tree():return
	application_active=false
	cancel_unspent_actions();release_all()
	forget_report_inputs()
	if is_instance_valid(ui):
		if world.state=="playing":toggle_pause()
		else:
			pause_when_playing=menu_kind==""
			if world.state in CampaignLives.TRANSITIONS or world.state=="travel":save_checkpoint()

func on_web_page_visible(_arguments: Array) -> void:
	if not is_inside_tree():return
	application_active=true
	confirm_buttons_down.clear()

func prepare_web_update(_arguments: Array) -> bool:
	if world.state=="playing":
		toggle_pause()
	elif world.state in CampaignLives.TRANSITIONS or world.state=="travel" or (not save_ok and (menu_kind=="paused" or world.completed)):
		save_checkpoint()
	return save_ok

func t(key: String) -> String:
	if key.begins_with("arc_"):key=key.trim_prefix("arc_")
	var clue:=CampaignStory.line(language,key)
	if not clue.is_empty():return clue
	return Words.word(language,key)
func old(key: String) -> String: return GameText.get_text(language,key)
## Phone floors apply to touch play, where the screen is a phone or tablet;
## desktop windows keep the player's own text scale.
func text_scale() -> float:
	if not touch_mode:return options.text_scale
	# The player's own scale wins; small screens get a floor so body copy stays legible.
	return maxf(options.text_scale,clampf(BODY_TEXT_PX/(20.*display_unit),1.,1.5))
## Size floor in the reading face (paragraphs); the game face scales it.
func min_font() -> int: return ceili(MIN_TEXT_PX/display_unit) if touch_mode else 1
func reading_size(size: int) -> int: return maxi(roundi(size*text_scale()),min_font())
## Size for the game face: titles, buttons, HUD, captions.
func font_size(size: int) -> int: return roundi(reading_size(size)*options.face_scale(text_scale()))
func min_face_size() -> int: return roundi(min_font()*options.face_scale(text_scale()))
func hud_font_size() -> int:
	var floor_size:=ceili(HUD_TEXT_PX/display_unit) if touch_mode else 1
	return roundi(maxi(reading_size(18),floor_size)*options.face_scale(text_scale()))
func touch_landscape() -> bool: return touch_mode and not portrait
## Lowest edge, in scene units, of the anchored interface over the world
## span [left,right]: the strip plus any objective, boss bar or Pause above it.
func world_hud_bottom(left: float=-INF,right: float=INF) -> float:
	var to_scene:=view.scene_h/maxf(1.,view_h)
	var bottom:=hud_panel.strip_height if is_instance_valid(hud_panel) and hud_panel.visible else 0.
	for item in [subtitle,boss_health,pause_button]:
		if is_instance_valid(item) and item.visible:
			var area: Rect2=item.get_rect()
			if area.position.x*to_scene<right and area.end.x*to_scene>left:bottom=maxf(bottom,area.end.y)
	return bottom*to_scene
func menu_title() -> String:
	if menu_kind=="confirm_restart":return t("confirm_new_title" if restart_from in ["","workshop_pause","briefing"] else "confirm_restart_title")
	if menu_kind=="workshop_map":return workshop_word("map")
	if menu_kind=="map":
		return CampaignFieldUI.text(self,["map","passages","exploration"][clampi(int(get_meta("field_page",0)),0,2)])
	if menu_kind=="settings":return t("settings")+"  %d/%d"%[settings_page+1,CampaignMenus.SETTINGS_PAGES.size()]
	if menu_kind=="equipment":return CampaignFieldUI.text(self,menu_kind)
	if menu_kind in ["practice","practice_result"]:return t("practice" if menu_kind=="practice" else "practice_done")
	return t({"briefing":"title","help":"controls","paused":"pause","dead":"game_over","continue_offer":"continue_choose","complete":"report","style":"style_title"}.get(menu_kind,"title"))

func safe_rect(raw: Vector2) -> Rect2:
	if OS.has_feature("web"):
		var json = JavaScriptBridge.eval("(()=>{const d=document.createElement('div');"
			+"d.style.cssText='position:fixed;visibility:hidden;padding:env(safe-area-inset-top) env(safe-area-inset-right) env(safe-area-inset-bottom) env(safe-area-inset-left)';"
			+"document.body.append(d);const s=getComputedStyle(d),"
			+"a=[parseFloat(s.paddingLeft),parseFloat(s.paddingTop),parseFloat(s.paddingRight),parseFloat(s.paddingBottom),innerWidth,innerHeight];"
			+"d.remove();return JSON.stringify(a)})()")
		var a = JSON.parse_string(str(json))
		if a is Array and a.size()==6:
			var unit := Vector2(raw.x/maxf(1,float(a[4])),raw.y/maxf(1,float(a[5])))
			return Rect2(Vector2(float(a[0]),float(a[1]))*unit,raw-Vector2(float(a[0])+float(a[2]),float(a[1])+float(a[3]))*unit)
	if OS.has_feature("mobile"):return options.native_safe_layout(raw)
	return Rect2(Vector2.ZERO,raw)

func resize(rebuild: bool=true) -> void:
	if not is_instance_valid(ui):return
	release_all()
	var raw:=get_viewport_rect().size
	var safe:=safe_rect(raw)
	var aspect: float=safe.size.x/maxf(1.,safe.size.y)
	portrait=aspect<1.
	view_w=540. if portrait else maxf(960.,648.*aspect)
	view_h=view_w/aspect
	var factor: float=safe.size.x/view_w
	screen_transform=Transform2D(0,Vector2.ONE*factor,0,safe.position)
	if OS.has_feature("web"):display_unit=factor*float(JavaScriptBridge.eval("window.innerWidth"))/maxf(1.,raw.x)
	else:display_unit=factor*get_viewport().get_final_transform().x.x/maxf(1.,DisplayServer.screen_get_scale())
	# The smallest real phone is about .49 (568x320); a tiny or headless window
	# must not inflate text and targets without bound.
	display_unit=maxf(MIN_DISPLAY_UNIT,display_unit)
	layer.transform=screen_transform
	var reference_zoom:=.72 if portrait else 1.
	var zoom:=TOUCH_WORLD_ZOOM if touch_landscape() else reference_zoom
	reference_scene_w=view_w/reference_zoom
	# (1-anchor)*scene_w stays equal to the reference look-ahead.
	camera_anchor=1.-(1.-CAMERA_ANCHOR)*zoom/reference_zoom
	view.transform=screen_transform*Transform2D(0,Vector2.ONE*zoom,0,Vector2.ZERO)
	view.scene_w=view_w/zoom;view.scene_h=view_h/zoom
	# The ground keeps its world height; zooming shrinks the band under it.
	view.ground=(view_h-(220. if touch_mode else 92.))/reference_zoom
	ui.size=Vector2(view_w,view_h)
	if rebuild:build_ui()
	update_campaign_camera(0.,true)

func label(value: String,size: int=20) -> Label:
	var item:=Label.new();item.text=value;item.add_theme_font_size_override("font_size",font_size(size));item.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return item
func paragraph(value: String,size: int=20) -> Label:
	var item:=label(value,size);item.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	# Wrapped copy reads in the bundled text face; short labels keep the game face.
	if options.paragraph_font!=null:
		item.add_theme_font_override("font",options.paragraph_font)
		item.add_theme_font_size_override("font_size",reading_size(size))
	return item
## Wrapped text in the game face: scores, ranks and other headline values.
func headline(value: String,size: int=20) -> Label:
	var item:=label(value,size);item.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;return item
func touch_target() -> float:
	# 48 CSS (device-independent) pixels, measured like every other phone size.
	return ceilf(48./maxf(.01,display_unit)) if touch_mode else 0.

func action(value: String,callback: Callable,primary: bool=false) -> Button:
	var item:=Button.new();item.text=value;item.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	item.custom_minimum_size.y=maxf(48.,reading_size(20)*1.4+12.)
	if menu_kind in ["paused","map","equipment","settings","confirm_restart","style","briefing","complete","practice","practice_result"]:
		item.custom_minimum_size.y=maxf(item.custom_minimum_size.y,touch_target())
	item.add_theme_font_size_override("font_size",font_size(20));item.pressed.connect(func():sound("menu_confirm");callback.call())
	item.focus_entered.connect(func():sound("menu_focus"))
	if primary:options.primary_button(item,8)
	buttons.append(item);column.add_child(item);return item

func build_ui(preferred_focus: StringName=&"") -> void:
	var current:=get_viewport().gui_get_focus_owner()
	if preferred_focus.is_empty() and menu_kind=="settings" and current in buttons and is_instance_valid(current) and str(current.name).begins_with("CampaignSetting_"):
		preferred_focus=current.name
	ui.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR if options.font_mode=="readable" else CanvasItem.TEXTURE_FILTER_NEAREST
	var viewport_transform:=get_viewport().get_final_transform()
	RunnerInterfaceOptions.match_ui_font_sampling(ui.theme.default_font,viewport_transform*screen_transform)
	RunnerInterfaceOptions.match_ui_font_sampling(view.font,viewport_transform*view.transform)
	RunnerInterfaceOptions.match_ui_font_sampling(options.paragraph_font,viewport_transform*screen_transform)
	ui_generation+=1
	ui_ready=false
	for child in ui.get_children():
		child.name="RetiredCampaign_"+str(child.get_instance_id())
		if child is CanvasItem:child.hide()
		child.queue_free()
	buttons.clear();actions.clear(); menu=null
	hud_panel=CampaignHUD.new();hud_panel.host=self;hud_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE;ui.add_child(hud_panel);hud_panel.refresh()
	var band_height: float=hud_panel.strip_height
	pause_button=Button.new();pause_button.name="CampaignPause";pause_button.text="II";pause_button.tooltip_text=old("pause");pause_button.accessibility_name=old("pause");pause_button.add_theme_font_size_override("font_size",font_size(20));ui.add_child(pause_button)
	var pause_width:=maxf(64.,touch_target())
	pause_button.position=Vector2(view_w-pause_width-8.,4.);pause_button.size=Vector2.ONE*pause_width;pause_button.pressed.connect(toggle_pause)
	subtitle=paragraph("",19);ui.add_child(subtitle);subtitle.position=Vector2(12,band_height+6)
	var objective_backing:=StyleBoxFlat.new()
	objective_backing.bg_color=options.color("background")
	objective_backing.bg_color.a=.89
	objective_backing.set_content_margin_all(5.)
	objective_backing.content_margin_left=8.
	objective_backing.content_margin_right=8.
	if workshop!=null:
		objective_backing.bg_color=WorkshopArt.IVORY
		objective_backing.border_width_left=3
		objective_backing.border_color=WorkshopArt.GOLD
		subtitle.add_theme_color_override("font_color",WorkshopArt.INK)
	subtitle.add_theme_stylebox_override("normal",objective_backing)
	boss_health=ProgressBar.new();ui.add_child(boss_health);boss_health.show_percentage=false;boss_health.step=0.;boss_health.max_value=world.boss.max_hp
	boss_health.position=Vector2(12,band_height+6);boss_health.size=Vector2(minf(view_w-24.,340.),10.)
	boss_health.add_theme_stylebox_override("background",options.style("surface","border",1));boss_health.add_theme_stylebox_override("fill",options.style("primary","accent",1))
	start_banner=null
	if start_banner_left>0. and menu_kind=="" and workshop==null and world.state=="playing":
		start_banner=label(t("mission_start_banner"),int(clampf(view_w/13.,24.,54.)))
		start_banner.name="MissionStartBanner"
		start_banner.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		start_banner.add_theme_color_override("font_color",Color("ffdf97"))
		start_banner.add_theme_color_override("font_outline_color",Color("342137"))
		start_banner.add_theme_constant_override("outline_size",6)
		start_banner.position=Vector2(0.,maxf(band_height+54.,view_h*.28))
		start_banner.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		start_banner.size.x=view_w
		ui.add_child(start_banner)
	if touch_mode: build_touch()
	workshop_go=null;workshop_advanced=null;workshop_map=null;workshop_title=null;workshop_portrait=null
	if workshop!=null and menu_kind.is_empty(): build_workshop_controls()
	fade_panel=ColorRect.new();fade_panel.color=Color(0.06,.06,.09,0);fade_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE;fade_panel.size=Vector2(view_w,view_h);ui.add_child(fade_panel)
	presentation_skip=null
	if presentation_stage!="":build_presentation()
	if menu_kind!="":
		CampaignMenus.build_menu(self)
		if not preferred_focus.is_empty():menu.set_meta("preferred_focus",preferred_focus)
	update_hud()
	view.queue_redraw()
	finish_layout.call_deferred(ui_generation)

func finish_layout(generation: int) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_inside_tree() or generation!=ui_generation:return
	ui_ready=true
	metadata()

## Screen y (UI units) of the world's ground line.
func ground_line() -> float: return view.ground*view.transform.x.x/maxf(.01,screen_transform.x.x)

## Touch control rectangles in UI units. Landscape keeps every control in the
## band under the ground line, so nothing readable in the world sits beneath them.
func touch_layout() -> Dictionary:
	if not touch_landscape():
		var right_column := view_w - 120.0
		var left_column := view_w - 230.0
		return {"stick":Rect2(24,view_h-177,150,150),
			"jump":Rect2(right_column,view_h-111.,100,100),"attack":Rect2(right_column,view_h-218.,100,100),
			"grenade":Rect2(left_column,view_h-111.,100,100),"context":Rect2(left_column+5.,view_h-213.,90,90)}
	var band:=view_h-ground_line()
	var big:=clampf(band-30.,maxf(88.,touch_target()),104.)
	var small:=big
	var bottom:=view_h-maxf(8.,(band-big)*.5)
	var gap:=12.
	var jump:=Rect2(view_w-14.-big,bottom-big,big,big)
	var attack:=Rect2(jump.position.x-gap-big,bottom-big,big,big)
	var grenade:=Rect2(attack.position.x-gap-small,bottom-small,small,small)
	var context:=Rect2(grenade.position.x-gap-small,bottom-small,small,small)
	var stick_side:=minf(150.,band-8.)
	return {"stick":Rect2(24.,view_h-stick_side-maxf(4.,(band-stick_side)*.5),stick_side,stick_side),"jump":jump,"attack":attack,"grenade":grenade,"context":context}

func build_touch() -> void:
	var layout:=touch_layout()
	stick=AionCampaignStick.new();stick.name="CampaignJoystick";stick.mouse_filter=Control.MOUSE_FILTER_IGNORE;ui.add_child(stick)
	stick.light=not options.dark
	stick.workshop_paper=workshop!=null
	stick.position=layout.stick.position;stick.size=layout.stick.size
	for key in ["jump","attack","grenade","context"]:
		var item:=AionCampaignTouch.new();item.name="Campaign_"+key;item.action="shoot" if key=="attack" else key
		item.caption={"jump":old("control_jump"),"attack":old("control_shoot"),"grenade":t("grenade")}.get(key,"")
		item.font=ui.theme.default_font;item.palette=options.colors.duplicate();item.mouse_filter=Control.MOUSE_FILTER_IGNORE
		item.workshop_paper=workshop!=null
		if item.workshop_paper:
			item.palette.text=WorkshopArt.INK.to_html(false)
			item.palette.muted=WorkshopArt.CHALK.to_html(false)
		item.min_caption_size=min_face_size()
		if key=="grenade":item.palette.accent=AionCampaignWorld.COLORS[world.character]
		ui.add_child(item);item.position=layout[key].position;item.size=layout[key].size;actions[key]=item
	var hint:=label(t("boost"),14)
	var backing:=StyleBoxFlat.new();backing.bg_color=options.color("background");backing.bg_color.a=.82
	backing.content_margin_left=6.;backing.content_margin_right=6.;backing.content_margin_top=2.;backing.content_margin_bottom=2.
	hint.add_theme_stylebox_override("normal",backing)
	stick.add_child(hint)
	if touch_landscape():
		# Beside the stick, inside the control band: it never covers the field.
		hint.position=Vector2(stick.size.x+10.,stick.size.y-hint.get_combined_minimum_size().y-6.)
	else:
		# Portrait: under the stick (or beside it) so it stays in the touch band
		# and never covers the hero on a low floor.
		var hint_h:=hint.get_combined_minimum_size().y
		var below:=minf(stick.size.y+4.,view_h-stick.position.y-hint_h-2.)
		hint.position=Vector2(0,below)
	boost_hint=hint;CampaignFeel.apply_hint(self)

## Per-frame result hooks: the score count and rank stamp, and the end of a practice section.
func fit_menu(target: PanelContainer) -> void:
	if menu_kind in ["paused","map","equipment","settings","confirm_restart","style","briefing","practice","help","dead"] or (menu_kind=="practice_result" and practice_section!="arena"):
		await get_tree().process_frame
	if not is_instance_valid(target) or not target.is_inside_tree() or not target.is_visible_in_tree(): return
	if menu_kind in ["paused","map","equipment","settings","confirm_restart","style","briefing","practice","help","dead"] and target.get_combined_minimum_size().y>view_h-16.:
		var scroll:=ScrollContainer.new()
		scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
		scroll.follow_focus=true
		var frame:=VBoxContainer.new()
		frame.add_theme_constant_override("separation",6)
		target.add_child(frame)
		frame.add_child(scroll)
		var body_height:=view_h-16.-target.get_theme_stylebox("panel").get_minimum_size().y
		for child in column.get_children():
			if child is Control and child.get_meta("menu_pin",false):
				body_height-=child.get_combined_minimum_size().y+6.
				child.reparent(frame,false)
		scroll.custom_minimum_size.y=maxf(1.,body_height)
		column.reparent(scroll,false)
		column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	target.reset_size()
	var height: float=target.get_combined_minimum_size().y
	target.size.y=height
	target.position=Vector2(12.,12.) if menu_kind=="continue_offer" else Vector2(floorf((view_w-target.size.x)*.5),maxf(8.,floorf((view_h-height)*.5)))
	var preferred: StringName=target.get_meta("preferred_focus",&"")
	var selected:=-1
	for i in buttons.size():
		if not is_instance_valid(buttons[i]) or not buttons[i].is_visible_in_tree() or buttons[i].disabled:continue
		if selected<0:selected=i
		if buttons[i].name==preferred:
			selected=i
			break
	if selected>=0:
		focus_index=selected
		buttons[selected].grab_focus()

## Android back: pause live play, step back through menus, leave from end screens.
func go_back() -> void:
	if leaving_scene or presentation_stage!="":return
	if menu_kind!="":
		if not menu_back() and menu_kind in ["dead","complete"]:return_main()
	elif world.state=="playing":toggle_pause()
	else:pause_when_playing=true

func menu_back() -> bool:
	match menu_kind:
		"paused":close_menu();return true
		"workshop_map":close_menu();return true
		"confirm_restart":cancel_restart();return true
		"map","equipment":menu_kind="paused";build_ui();return true
		"settings":menu_kind=menu_previous;build_ui(&"CampaignSettings");return true
		"style":menu_kind="briefing";build_ui();return true
		"practice":CampaignPractice.stop(self);menu_kind="briefing";build_ui();return true
		"practice_result":CampaignPractice.choose_other(self);return true
		"help":finish_help();return true
		"briefing":return_main();return true
	return false

func result_tally() -> Dictionary: return CampaignMenus.result_tally(self)

func result_breakdown() -> String: return CampaignMenus.result_breakdown(self)

func report_lines() -> Array[String]: return CampaignMenus.report_lines(self)

func saved_can_resume() -> bool:
	var phase: String=str(saved.get("phase","playing"))
	return not saved.is_empty() and not bool(saved.get("completed",false)) and phase!="dead" and not (phase in ["continue_offer","continue_pick"] and float(saved.get("offer_remaining",0.))<=0.)

func page_continue_hero(direction: int) -> void:
	if world.state!="continue_offer" or world.continue_remaining<=0.:return
	world.continue_hero=world.HEROES[posmod(world.HEROES.find(world.continue_hero)+direction,world.HEROES.size())]
	if is_instance_valid(picker_preview) and is_instance_valid(picker_info):
		picker_preview.hero=world.continue_hero;picker_preview.clock=0.;picker_preview.queue_redraw()
		picker_info.text=old("name_"+world.continue_hero)
	save_checkpoint();metadata()

func confirm_continue() -> void:
	if not CampaignLives.confirm(world,world.continue_hero):return
	selected_hero=world.character
	menu_kind="";save_checkpoint();build_ui()

func finish_help() -> void:
	if help_return!="":menu_kind=help_return;help_return="";build_ui();return
	close_menu()

func build_presentation() -> void:
	presentation_skip=Button.new();presentation_skip.name="CampaignSkipPresentation";presentation_skip.text=old("story_skip");presentation_skip.add_theme_font_size_override("font_size",font_size(18));ui.add_child(presentation_skip)
	var skip_minimum:=presentation_skip.get_combined_minimum_size()
	var skip_width:=minf(maxf(176.,skip_minimum.x+16.),view_w-32.)
	var skip_height:=maxf(58.,skip_minimum.y+4.)
	presentation_skip.position=Vector2(view_w-skip_width-16.,view_h-skip_height-18.);presentation_skip.size=Vector2(skip_width,skip_height);presentation_skip.pressed.connect(skip_presentation)
	buttons.append(presentation_skip)

func start_presentation(stage: String) -> void:
	release_all();presentation_stage=stage;presentation_time=0.;menu_kind="";world.state="story"
	sound("boss_attack");build_ui()

func skip_presentation() -> void:
	if presentation_stage!="boss_reveal":return
	presentation_stage="";presentation_time=0.;release_all()
	world.boss.engaged=true;world.state="playing";save_checkpoint()
	build_ui()

func workshop_word(key: String) -> String:
	return CampaignWorkshop.word(language,key)

func workshop_exit_label() -> String:
	if workshop_return!=null:return workshop_word("return")
	return workshop_word("start" if workshop.lesson=="exit" else "go")

func begin_workshop() -> void:
	start_banner_left=0.
	release_all()
	workshop_bomb_aim_seen=false
	workshop_exit_blocked=false
	if touch_mode and active_input=="keyboard":active_input="touch"
	workshop=CampaignWorkshop.new(workshop_return==null)
	world=AionCampaignWorld.new()
	world.begin(selected_hero,true,"",workshop.quick)
	view.world=world
	menu_kind="";help_return="";fade=-1.;CampaignFeel.reset(self)
	if workshop_return==null:CampaignFeel.reset_hint(self)
	view.camera_x=0.;view.camera_y=0.;camera_pan_x=0.
	build_ui()

func open_workshop_replay() -> void:
	if workshop!=null or world.state!="paused":return
	workshop_return=world
	workshop_camera=Vector3(view.camera_x,view.camera_y,camera_pan_x)
	selected_hero=world.character
	begin_workshop()

func finish_workshop() -> void:
	if workshop==null:return
	if workshop_return!=null:
		release_all()
		workshop=null
		world=workshop_return;view.world=world;workshop_return=null;CampaignFeel.reset(self)
		view.camera_x=workshop_camera.x;view.camera_y=workshop_camera.y;camera_pan_x=workshop_camera.z
		menu_kind="paused"
		build_ui()
		return
	request_restart()

func request_restart(daily_key: String="") -> void:
	if saved_can_resume():
		restart_from="workshop_pause" if workshop!=null and menu_kind=="paused" else menu_kind
		restart_daily=daily_key
		menu_kind="confirm_restart"
		build_ui()
		return
	restart_daily=daily_key
	confirm_restart()

func cancel_restart() -> void:
	menu_kind="paused" if restart_from=="workshop_pause" else restart_from
	restart_from=""
	restart_daily=""
	# Crossing the exit again can reopen the prompt without moving the hero.
	workshop_exit_blocked=workshop!=null and world.player.x>=workshop.exit_x()
	build_ui()

func confirm_restart() -> void:
	var daily_key:=restart_daily
	restart_from=""
	restart_daily=""
	workshop=null
	begin_new(daily_key)

func open_workshop_map() -> void:
	if workshop==null:return
	release_all();world.state="paused";menu_kind="workshop_map"
	build_ui()

func workshop_button(key: String,node_name: String,callback: Callable) -> Button:
	var button:=Button.new()
	button.name=node_name;button.text=workshop_word(key)
	for state in ["normal","hover","pressed","hover_pressed"]:
		var paper:=options.frame(RunnerInterfaceOptions.Plate.PAPER,8)
		if state=="hover":paper.modulate_color=Color("fff5df")
		elif state!="normal":paper.modulate_color=Color("dfc398")
		button.add_theme_stylebox_override(state,paper)
	for color_name in ["font_color","font_focus_color","font_hover_color","font_pressed_color","font_hover_pressed_color"]:
		button.add_theme_color_override(color_name,WorkshopArt.INK)
	button.add_theme_font_size_override("font_size",font_size(16))
	button.pressed.connect(callback);ui.add_child(button);buttons.append(button)
	return button

func build_workshop_controls() -> void:
	workshop_title=headline("",24)
	workshop_title.add_theme_color_override("font_color",WorkshopArt.INK)
	workshop_title.add_theme_color_override("font_outline_color",WorkshopArt.IVORY)
	workshop_title.add_theme_constant_override("outline_size",3)
	ui.add_child(workshop_title)
	workshop_portrait=TextureRect.new()
	workshop_portrait.accessibility_name=workshop_word("elder")
	workshop_portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	workshop_portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	workshop_portrait.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	workshop_portrait.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(workshop_portrait)
	workshop_go=workshop_button("return" if workshop_return!=null else "go","WorkshopGo",finish_workshop)
	workshop_advanced=workshop_button("advanced","WorkshopAdvanced",func():
		if workshop.at_bench(world) and not workshop.advanced: workshop.start_advanced(world))
	workshop_map=workshop_button("map","WorkshopRouteBoard",open_workshop_map)

func workshop_input_hint() -> String:
	var action_name := "move"
	match workshop.hint_key(world):
		"jump","jump_tap","aion","frog_jump":action_name="jump"
		"crawl":action_name="down"
		"dash":action_name="boost"
		"aim","high","punch","rescue","moving_fire","last_round","empty":action_name="shoot"
		"bomb":action_name="grenade"
		"armadillo","frog","board","dismount":action_name="context"
		"rabbit":action_name="jump" if not workshop.charged else "boost"
	if active_input=="gamepad":
		if workshop.lesson=="jump":return "LS ↔ · "+pad.binding_name("jump")
		if workshop.lesson=="moving_fire":return "LS ↔ · "+pad.binding_name("shoot")
		match action_name:
			"move","down":return "LS" + (" ↓" if action_name=="down" else " ↔")
			"context":return str(pad.NAMES[interact_binding()])
			"grenade":return pad.binding_name("duck")
			"shoot":return "RS · "+pad.binding_name("shoot") if workshop.hint_key(world)=="high" else pad.binding_name("shoot")
			_:return pad.binding_name(action_name)
	if touch_mode and active_input=="touch":
		if workshop.lesson=="jump":return "← → · "+old("control_jump")
		if workshop.lesson=="moving_fire":return "← → · "+old("control_shoot")
		match action_name:
			"jump":return old("control_jump")
			"grenade":return t("grenade")
			"shoot":return "↑ · "+old("control_shoot") if workshop.hint_key(world)=="high" else old("control_shoot")
			"context":return t("board" if workshop.lesson=="board" else ("exit_vehicle" if workshop.lesson=="dismount" else ("skill_roll" if world.character=="armadillo" else ("skill_tongue" if world.frog_meal.is_empty() else "skill_spit"))))
			"boost":return t("boost")
			"down":return "↓"
			_:return "←  →"
	if workshop.lesson=="jump":return "A / D · Space"
	if workshop.lesson=="moving_fire":return "A / D + F"
	return str({"move":"A / D", "jump":"Space", "down":"S / ↓", "boost":"Shift", "shoot":"W / ↑ + F" if workshop.hint_key(world)=="high" else "F", "grenade":"G", "context":"E"}.get(action_name,""))

func layout_workshop_controls() -> void:
	if not is_instance_valid(workshop_go):return
	var first_lesson:=workshop.lesson=="jump"
	var header:=workshop_word("title") if first_lesson else workshop.progress_text(language)
	workshop_title.position=Vector2(12.,8.)
	workshop_title.size.x=pause_button.position.x-24.
	if workshop_title.text!=header:workshop_title.text=header
	# A wrapping Label can momentarily report the old minimum height when its
	# width changes. Lay out the button using the actual wrapped line count.
	var title_bottom:=workshop_title.position.y+workshop_title.get_line_count()*workshop_title.get_line_height()
	var y: float=maxf(title_bottom,pause_button.position.y+pause_button.size.y)+8.
	var hit_height:=maxf(50.,touch_target()) if touch_mode else 45.
	var exit_label:=workshop_exit_label()
	if workshop_go.text!=exit_label:workshop_go.text=exit_label
	for button in [workshop_go,workshop_advanced,workshop_map]:
		button.size=Vector2(button.get_combined_minimum_size().x+10.,maxf(hit_height,button.get_combined_minimum_size().y))
	workshop_go.position=Vector2(view_w-workshop_go.size.x-12.,y)
	var guide_y:=y+workshop_go.size.y+8.
	if first_lesson and subtitle.size.x+24.<=workshop_go.position.x:
		guide_y=title_bottom+8.
	workshop_portrait.position=Vector2(12.,guide_y)
	workshop_portrait.size=Vector2(64.,64.)
	workshop_portrait.visible=not first_lesson
	var cell:=WorkshopArt.elder_frame(world.time,world.time-workshop.lesson_started,motion_enabled and not options.reduced_motion,true)
	var portrait_art:=WorkshopArt.elder_portrait(cell)
	if workshop_portrait.texture!=portrait_art:workshop_portrait.texture=portrait_art
	subtitle.position=Vector2(12. if first_lesson else 82.,guide_y)
	workshop_advanced.visible=workshop.at_bench(world) and not workshop.advanced
	workshop_map.visible=workshop.at_bench(world)
	workshop_advanced.position=Vector2(12.,subtitle.position.y+subtitle.size.y+12.)
	workshop_map.position=Vector2(12.,workshop_advanced.position.y+(workshop_advanced.size.y+7. if workshop_advanced.visible else 0.))

func begin_new(daily_key: String="") -> void:
	run_live=true
	release_all()
	CampaignInput.clear_report_pointers(self)
	hud_goal_context=""
	var hero: String=CampaignProgress.daily_hero(daily_key) if daily_key!="" else selected_hero
	checkpoint_invalid=false;world.begin(hero,false,daily_key);world.state="playing";menu_kind="";style_news=[]
	start_banner_left=1.65
	CampaignStory.opening(world)
	presentation_stage="";presentation_time=0.
	help_step=0;help_return="";boss_announced=false
	view.camera_x=0.;view.camera_y=0.;camera_pan_x=0.;new_best=false
	CampaignFeel.reset(self);CampaignFeel.reset_hint(self)
	save_checkpoint();sound("mission_start");build_ui()

func resume_saved() -> void:
	if not saved_can_resume():return
	start_banner_left=0.
	if not world.restore(saved):checkpoint_invalid=true;world.begin(selected_hero);build_ui();return
	run_live=true
	hud_goal_context="";style_news=[]
	selected_hero=world.character
	menu_kind="continue_offer" if world.state=="continue_offer" else ""
	help_step=0;boss_announced=bool(world.boss.get("engaged",false))
	if world.state in CampaignLives.TRANSITIONS and world.recovery_view.has_area():
		view.camera_x=world.recovery_view.position.x
		view.camera_y=world.recovery_view.position.y+view.ground
	else:update_campaign_camera(0.,true)
	save_checkpoint();build_ui()
func close_menu() -> void:
	# A dead hero never comes back through Resume (help and briefing still close).
	if world.state in ["dead","continue_offer"]:return
	release_all();menu_kind="";world.paused_crouch=false;world.state="playing";build_ui()
func toggle_pause() -> void:
	if world.state=="playing":
		world.paused_crouch=world.crouching();world.state="paused"
		release_all();menu_kind="paused";save_checkpoint();build_ui()
	elif menu_kind=="paused":close_menu()
func return_main() -> void:
	if leaving_scene:return
	release_all()
	if run_live and menu_kind!="briefing" and (world.checkpoint_ready or world.completed):save_checkpoint()
	# Only a live run (or an open practice) is held back by a failed write;
	# a stopped practice world is never the saved mission.
	if not save_ok and (run_live or practice_section!=""):
		if menu_kind not in ["complete","practice_result","dead","continue_offer"]:menu_kind="paused"
		build_ui();return
	leaving_scene=true
	# The emitting Button must remain in-tree until its input event finishes.
	get_tree().call_deferred("change_scene_to_file","res://main.tscn")

func load_checkpoint() -> void: CampaignSave.load_checkpoint(self)

func save_checkpoint() -> void: CampaignSave.save_checkpoint(self)

func persist_profile() -> bool: return CampaignSave.persist_profile(self)

func restore_cosmetic() -> void:
	cosmetic=CampaignCosmetics.resolve(saved,saved.get("cosmetic",""))

func release_all() -> void: CampaignInput.release_all(self)

func set_action(key: String,source: String,down: bool,canceled: bool=false) -> void: CampaignInput.set_action(self,key,source,down,canceled)

func cancel_unspent_actions() -> void:
	# Losing the application is an interruption, unlike an explicit pause.
	# Released bombs remain physical projectiles; only the held throw ends.
	CampaignGrenade.cancel(world)
	MissionHeroAbilities.cancel(world)

func activate_context() -> bool:
	if menu_kind!="" or presentation_stage!="" or fade>=0. or world.state!="playing":return false
	update_arcade_aim()
	if workshop!=null and workshop.at_bench(world) and not workshop.advanced:
		workshop.start_advanced(world)
		return true
	var used: bool=world.interact()
	CampaignInput.discard_compact_actions(self)
	return used

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		application_active=false
		cancel_unspent_actions();release_all()
		forget_report_inputs()
		if is_instance_valid(ui):
			if world.state=="playing":toggle_pause()
			else:
				pause_when_playing=menu_kind==""
				if world.state in CampaignLives.TRANSITIONS:save_checkpoint()
	elif what==NOTIFICATION_WM_CLOSE_REQUEST:
		# The front screen turned auto-quit off; the campaign must quit itself.
		if is_instance_valid(ui) and menu_kind!="briefing" and (run_live or practice_section!=""):save_checkpoint()
		if quit_on_close:get_tree().quit()
	elif what==NOTIFICATION_WM_GO_BACK_REQUEST and is_instance_valid(ui):go_back()
	elif what==NOTIFICATION_APPLICATION_FOCUS_IN or what==NOTIFICATION_WM_WINDOW_FOCUS_IN:application_active=true

func forget_report_inputs() -> void:
	if menu_kind not in CampaignInput.REPORT_MENUS:return
	CampaignInput.clear_report_pointers(self)
	confirm_buttons_down.clear()

func on_pad_connection(id: int,_connected: bool) -> void:
	for source: Vector2i in confirm_buttons_down.keys():
		if source.x==id:confirm_buttons_down.erase(source)
	release_all()

func _input(event: InputEvent) -> void: CampaignInput.handle_input(self,event)

func _unhandled_input(event: InputEvent) -> void: CampaignInput.handle_unhandled_input(self,event)

func interact_binding() -> int: return CampaignInput.interact_binding(self)

func start_travel() -> void:
	release_all();fade=0.;fade_loaded=false

func travel_duration() -> float:
	return REDUCED_TRAVEL_DURATION if options.reduced_motion else TRAVEL_DURATION

func advance_travel(dt: float) -> void:
	if fade<0. or not application_active:return
	var duration:=travel_duration();var midpoint:=duration*.5
	fade+=clampf(dt,0.,.05)
	if fade>=midpoint and not fade_loaded:
		world.finish_travel();release_all();view.camera_x=0.;view.camera_y=0.;CampaignFeel.reset(self)
		fade_loaded=true;boss_announced=false;save_checkpoint()
	fade_panel.color.a=clampf(fade/midpoint if not fade_loaded else (duration-fade)/midpoint,0.,1.)
	if fade>=duration:
		release_all();fade=-1.;fade_panel.color.a=0.

func update_arcade_aim(dt: float=0.) -> void: CampaignInput.update_arcade_aim(self,dt)

func pointer_aim() -> Vector2: return CampaignInput.pointer_aim(self)

func camera_hud_edge() -> float:
	var bottom:=68.
	if is_instance_valid(hud_panel) and hud_panel.visible:bottom=maxf(bottom,hud_panel.strip_height)
	if is_instance_valid(subtitle) and subtitle.visible:bottom=maxf(bottom,subtitle.position.y+subtitle.size.y)
	return (bottom+12.)*view.scene_h/view_h

func update_campaign_camera(dt: float,snap: bool=false) -> void:
	if world.state in CampaignLives.TRANSITIONS or (world.state=="paused" and not snap):return
	if camera_section!=world.section:
		camera_section=world.section
		camera_direction=1.
		camera_landing=Vector2.INF
		camera_pan_x=0.
	var foot:=CampaignRoutes.foot(world)
	var floor:=world.floor_at(foot.x,foot.y)
	var has_floor:=CampaignGround.has_floor(floor)
	var hero_height:=136. if bool(world.mount.ridden) else 77.
	var hud_edge:=camera_hud_edge()
	var high_limit:=view.ground+foot.y-hero_height-hud_edge
	var jump_clearance:=clampf(view.scene_h*.22,110.,152.)
	var follow_y:=minf(floor if has_floor else view.camera_y,foot.y+jump_clearance)
	follow_y=CampaignRoutes.camera_y(world,follow_y)
	var right_limit:=maxf(0.,world.length()-view.scene_w)
	var anchor_x:=clampf(foot.x-view.scene_w*camera_anchor,0.,right_limit)
	var follow_x:=anchor_x

	# After releasing movement at the lip, keep showing the same landing. A
	# true airborne drop keeps its preview until touching the lower support.
	if absf(world.velocity.x)>18.:
		camera_direction=signf(world.velocity.x)
	var lead:=clampf(view.scene_w*.19,122.,178.)
	if has_floor and absf(foot.y-floor)<.2 and absf(world.velocity.y)<1.:
		camera_landing=CampaignGround.camera_drop_preview(world,foot,lead*camera_direction)
	elif absf(world.velocity.y)<1. or (camera_landing.is_finite() and (foot.y>camera_landing.y+2. or absf(foot.x-camera_landing.x)>lead+520.)):
		camera_landing=Vector2.INF
	if camera_landing.is_finite():
		var left:=minf(foot.x-105.,camera_landing.x-76.)
		var right:=maxf(foot.x+105.,camera_landing.x+76.)
		if right-left<=view.scene_w:
			follow_x=clampf(follow_x,right-view.scene_w,left)
		var read_down_to:=view.ground-18. if touch_mode else view.scene_h-42.
		follow_y=maxf(follow_y,view.ground+camera_landing.y-read_down_to)

	var arena_bounds:=Vector2(-INF,INF)
	if world.section=="arena" and (bool(world.boss.active) or world.completed):
		var boss_x:=float(world.boss.x)
		var left:=minf(foot.x-67.,boss_x-ARENA_CAMERA_BODY.x)
		var right:=maxf(foot.x+67.,boss_x+ARENA_CAMERA_BODY.x)
		if right-left+32.<=view.scene_w:
			arena_bounds=Vector2(right+16.-view.scene_w,left-16.)
			follow_x=clampf(follow_x,arena_bounds.x,arena_bounds.y)
			right_limit=maxf(right_limit,arena_bounds.x)
			var boss_top_limit:=view.ground+float(world.boss.y)-ARENA_CAMERA_BODY.y-hud_edge
			high_limit=minf(high_limit,boss_top_limit)

	var target_x:=clampf(follow_x,0.,right_limit)
	var target_y:=minf(follow_y,high_limit)
	if snap or options.reduced_motion or not motion_enabled:
		view.camera_x=target_x
		view.camera_y=target_y
	else:
		var elapsed:=clampf(dt,0.,.05)
		if world.entry_guard:
			view.camera_x=lerpf(view.camera_x,target_x,1.-exp(-elapsed*8.))
		else:
			# Ease framing changes while preserving direct horizontal follow on normal ground.
			view.camera_x=anchor_x+lerpf(camera_pan_x,target_x-anchor_x,1.-exp(-elapsed*18.))
		view.camera_y=lerpf(view.camera_y,target_y,1.-exp(-elapsed*11.))
		# Leave room for the hull silhouette even while a fast charge crosses.
		view.camera_x=clampf(view.camera_x,maxf(0.,arena_bounds.x-12.),minf(right_limit,arena_bounds.y+12.))
		view.camera_y=minf(view.camera_y,high_limit+4.)
	camera_pan_x=view.camera_x-anchor_x
	world.recovery_view=Rect2(view.camera_x,view.camera_y-view.ground,view.scene_w,view.ground+60.)

func _process(dt: float) -> void:
	if pause_when_playing and world.state=="playing" and menu_kind=="" and fade<0. and presentation_stage=="":
		pause_when_playing=false;toggle_pause()
	CampaignFeel.tick(self,dt);defeat_sound_wait=maxf(0.,defeat_sound_wait-dt)
	native_diagnostics.step(dt)
	world.pose_motion_enabled=motion_enabled and not options.reduced_motion
	if not is_instance_valid(view):return
	if presentation_stage!="" and application_active:
		presentation_time+=clampf(dt,0.,.05)
		if presentation_time>=1.65:skip_presentation()
	update_ambient()
	CampaignPractice.step(self,dt)
	pad_menu_wait=maxf(0.,pad_menu_wait-dt)
	CampaignInput.poll_pad(self)
	# Hit-stop holds whole world steps on real time. Inputs keep landing on the
	# world (presses latch, held keys stay held) and act on the next step.
	var steppable: bool=application_active and ((world.state=="playing" and menu_kind=="" and fade<0.) or world.state in ["victory","dying"])
	var frozen: bool=steppable and CampaignFeel.hold_frame(self,dt)
	var boss_phase_before:=int(world.boss.get("phase",0))
	var step_dt:=0.
	if world.state=="playing" and menu_kind=="" and fade<0. and application_active:
		if start_banner_left>0.:
			start_banner_left=maxf(0.,start_banner_left-dt)
			if is_instance_valid(start_banner):
				start_banner.modulate.a=1. if options.reduced_motion or not motion_enabled else smoothstep(0.,.25,start_banner_left)
				start_banner.visible=start_banner_left>0.
		if not frozen:update_arcade_aim(clampf(dt,0.,.05))
		CampaignInput.discard_compact_actions(self)
		var stick_sprint: bool=(stick_touch>=0 or mouse_stick) and absf(world.move_axis.x)>AionCampaignStick.SPRINT
		world.boost_held=stick_sprint or not held.get("boost",{}).is_empty()
		var simulation_dt: float=0. if frozen else clampf(dt,0.,.05)
		if simulation_dt>0.:
			step_dt=simulation_dt
			world.step(simulation_dt,dt)
			CampaignInput.update_grenade_aim(self,simulation_dt)
			var drag_canceled:=grenade_drag_started and grenade_drag.length()<16.
			if CampaignGrenade.aiming(world) and not drag_canceled:
				view.grenade_preview=CampaignGrenade.preview(world,view.grenade_preview)
				if workshop!=null and workshop.lesson=="bomb":workshop_bomb_aim_seen=true
			elif not view.grenade_preview.is_empty():view.grenade_preview.clear()
			if workshop!=null:
				workshop.step(world)
				var exit_x:=workshop.exit_x()
				if world.player.x<exit_x:workshop_exit_blocked=false
				if workshop.lesson=="exit" and not workshop_exit_blocked and world.player.x>=exit_x and world.grounded():
					finish_workshop()
					return
	if world.state=="travel" and fade<0. and application_active:
		if last_state!="travel":release_all()
		if world.advance_exit(dt):start_travel()
	if world.state=="respawn_pending" and application_active:
		release_all()
		var area:=Rect2(view.camera_x,view.camera_y-view.ground,view.scene_w,view.ground+60.)
		CampaignLives.start_entry(world,area)
		view.camera_x=world.recovery_view.position.x
	if world.state in ["victory","dying","respawn"] and application_active and not frozen:world.step(dt)
	if world.state=="continue_offer" and menu_kind=="continue_offer":
		var visible_play:=application_active
		if OS.has_feature("web"):visible_play=visible_play and not bool(JavaScriptBridge.eval("document.hidden || !document.hasFocus()"))
		if visible_play:
			var before:=ceili(world.continue_remaining)
			# The first frame after the tab returns carries the hidden time.
			world.step(clampf(dt,0.,.5))
			if before!=ceili(world.continue_remaining):
				save_checkpoint()
				if world.continue_remaining>0.:sound("continue_tick")
		CampaignMenus.update_continue_offer(self)
	advance_travel(dt)
	if fade<0. and world.section=="arena" and not boss_announced and world.state=="playing" and absf(world.player.x-float(world.boss.x))<reference_scene_w*.40:
		boss_announced=true;world.stop_inputs();start_presentation("boss_reveal")
	var opened_report:=false
	if world.completed and practice_section=="arena" and menu_kind=="":CampaignPractice.step(self,dt)
	if world.completed and world.state in ["victory","complete"] and menu_kind in ["","continue_offer"] and not CampaignPractice.active(self):
		# The collapse can play underneath an already usable report.
		CampaignInput.capture_report_inputs(self)
		release_all()
		menu_kind="complete"
		save_checkpoint();build_ui()
		opened_report=true
	elif (menu_kind=="" or (menu_kind=="continue_offer" and world.state=="dead")) and presentation_stage=="" and world.state in ["continue_offer","dead"]:
		menu_kind=world.state;release_all()
		build_ui()
	if workshop==null and menu_kind=="" and fade<0.:CampaignStory.step(world)
	var checkpoint_dirty:=false
	for event in world.pending_events:
		if event in ["checkpoint","rescue","rescue_gift","secret","story_clue","mechanism","life_changed","vehicle_impact","vehicle_wreck","shield_hit","boss_supply","turret_break"]:
			checkpoint_dirty=true
		CampaignAudio.dispatch(self,event)
	CampaignFeel.react(self,world.pending_events,boss_phase_before,step_dt)
	if checkpoint_dirty and menu_kind!="briefing" and not opened_report:save_checkpoint()
	world.pending_events.clear()
	CampaignFeel.update_hint(self,dt,step_dt)
	# Camera movement follows physics, never an atlas bounding box or ear tip.
	# A held world holds the camera too; shake is a separate draw offset.
	var old_camera:=Vector2(view.camera_x,view.camera_y)
	if not frozen:update_campaign_camera(dt)
	if world.state!="paused" or not old_camera.is_equal_approx(Vector2(view.camera_x,view.camera_y)):
		view.queue_redraw()
	update_hud()
	telemetry_clock+=dt
	if telemetry_clock>.1:telemetry_clock=0.;metadata()
	if world.state=="playing" and last_state!="playing" and menu_kind=="":CampaignInput.resync_keys(self)
	last_state=world.state

func boss_health_caption() -> String:
	var values: String="%s/%s" % [String.num(float(world.boss.hp),2),String.num(float(world.boss.max_hp),2)]
	if language=="tr":values=values.replace(".",",")
	return t("arena")+" "+values

func update_hud() -> void:
	if not is_instance_valid(hud_panel):return
	hud_panel.refresh()
	var objective: String
	if workshop!=null:
		objective=workshop_input_hint()
		if workshop.lesson=="jump":
			if workshop.hint_key(world)=="jump_tap":objective+=" · "+workshop_word("tap_jump")
			if workshop.quick:
				var coaching:=workshop.coaching(language,world)
				if not coaching.is_empty():objective+="\n"+coaching
		else:
			objective=workshop_word(workshop.hint_key(world))+"  ·  "+objective
			var coaching:=workshop.coaching(language,world)
			if workshop.lesson=="bomb" and not workshop_bomb_aim_seen:
				var key: String="grenade_pad_tip" if active_input=="gamepad" else ("grenade_drag_tip" if active_input=="touch" else "grenade_mouse_tip")
				coaching=t(key)
			if not coaching.is_empty():objective+="\n"+coaching
	else:
		objective=field_hud_message()
	var active_controls: bool=menu_kind=="" and fade<0. and world.state=="playing" and presentation_stage==""
	pause_button.visible=active_controls
	var interface_visible:=menu_kind=="" and presentation_stage==""
	hud_panel.visible=interface_visible and workshop==null
	boss_health.position.y=hud_panel.strip_height+6.
	if boss_health.position.x+boss_health.size.x>pause_button.position.x:
		boss_health.position.y=maxf(boss_health.position.y,pause_button.position.y+pause_button.size.y+6.)
	boss_health.visible=world.section=="arena" and bool(world.boss.active) and menu_kind=="" and presentation_stage==""
	boss_health.value=world.boss.hp
	if boss_health.visible:
		var integrity:=boss_health_caption()
		if boss_health.accessibility_name!=integrity:
			boss_health.accessibility_name=integrity;boss_health.tooltip_text=integrity
		var cue:=CampaignBossPressure.hud_cue(world)
		var boss_cue:= "" if cue.is_empty() else " · "+t(cue)
		objective=t("arena")+" · "+t("phase")+" "+str(world.boss.phase)+boss_cue
		if world.notice=="boss_supply_taken" and world.notice_time>0.:objective+="\n"+t(world.notice)
		elif CampaignBossPressure.supply_ready(world) and CampaignWeapons.sidearm_stock(world)<=CampaignBossPressure.SUPPLY_GUIDANCE and world.player.x>CampaignBossPressure.SUPPLY_X+160.:
			objective+="\n← "+t("boss_supply_ready")
	if not save_ok:objective=(objective+"\n" if not objective.is_empty() else "")+t("save_failed")
	subtitle.visible=interface_visible and not objective.is_empty()
	if subtitle.text!=objective or (workshop!=null and subtitle.size.x>view_w-94.):
		var objective_width:=0.
		var objective_font:=subtitle.get_theme_font("font")
		var objective_size:=subtitle.get_theme_font_size("font_size")
		for line in objective.split("\n"):
			objective_width=maxf(objective_width,objective_font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,objective_size).x)
		subtitle.size.x=minf(view_w-(94. if workshop!=null else 24.),ceilf(objective_width)+18.)
		subtitle.text=objective
		subtitle.size.y=0.
	subtitle.position.y=boss_health.position.y+(20. if boss_health.visible else 0.)
	if pause_button.visible and subtitle.position.x+subtitle.size.x>pause_button.position.x:
		subtitle.position.y=maxf(subtitle.position.y,pause_button.position.y+pause_button.size.y+6.)
	if workshop!=null and is_instance_valid(workshop_go):
		layout_workshop_controls()
	if is_instance_valid(stick):stick.visible=active_controls
	for key in actions:
		var item: AionCampaignTouch=actions[key]
		var prev_vis:=item.visible;var prev_p:=item.pressed;var prev_act:=item.action;var prev_cap:=item.caption;var prev_dis:=item.disabled;var prev_cd:=item.cooldown
		var prev_aim:=item.aiming
		var prev_hint:=item.lesson_highlight
		item.lesson_highlight=key=="jump" and workshop!=null and workshop.lesson=="jump"
		if key!="context":item.visible=active_controls
		item.pressed=not Dictionary(held.get(key,{})).is_empty()
		if key=="attack":
			var near:=not world.close_enemy().is_empty() and not bool(world.mount.ridden)
			var captive:=not CampaignRescue.cut_target(world).is_empty()
			var fists:=not CampaignWeapons.has_rounds(world)
			item.action="cut" if captive else ("melee" if near or fists else "shoot")
			item.caption=t("cut") if captive else (t("fists") if fists else (t("melee") if near else old("control_shoot")))
			item.cooldown=world.fire_time/.32;item.disabled=MissionHeroAbilities.compact(world)
		if key=="grenade":
			item.aiming=CampaignGrenade.aiming(world)
			var preparing:=bool(world.grenade_throw.get("held",false))
			item.pressed=preparing
			item.disabled=not CampaignGrenade.can_press(world)
			item.cooldown=world.grenade_time/.55
		if key=="jump":
			# The shell craft jumps like every other ride (its dive left in 0.26.2).
			item.caption=old("control_jump");item.action="jump"
			item.cooldown=1.-world.jump_meter() if world.waiting_to_charge or world.charging else 0.
			item.disabled=MissionHeroAbilities.compact(world)
		if key=="context":update_touch_context(item,active_controls)
		if item.visible and (item.visible!=prev_vis or item.pressed!=prev_p or item.action!=prev_act or item.caption!=prev_cap or item.disabled!=prev_dis or item.aiming!=prev_aim or item.lesson_highlight!=prev_hint or not is_equal_approx(item.cooldown,prev_cd)):
			item.queue_redraw()

func field_hud_message() -> String:
	var region:=CampaignFieldUI.region(self)
	var goal:=CampaignFieldUI.goal_key(world)
	var context:=world.section+"|"+region+"|"+goal
	if context!=hud_goal_context:
		hud_goal_context=context
		hud_goal_until=world.time+3.4
	var junction_entry:=CampaignRoutes.show_entry_marker(world)
	if not touch_mode and world.state=="playing" and not bool(world.mount.ridden):
		var story_action:=CampaignStory.context_action(world)
		if not story_action.is_empty():
			var input_label:=str(pad.NAMES[interact_binding()]) if active_input=="gamepad" else "E"
			return t(story_action)+" ("+input_label+")"
	if world.notice_time>0. and not world.notice.is_empty():
		if not (world.notice=="arc_checkpoint" and (junction_entry or not save_ok)):
			if not world.notice.begins_with("story_hero_") or world.time>=hud_goal_until:
				# A reward or checkpoint can temporarily take the same slot.
				if world.time<hud_goal_until:
					hud_goal_until=maxf(hud_goal_until,world.time+world.notice_time+2.5)
				return t(world.notice)
	if world.time<hud_goal_until or goal in ["guard_left","guard_right"]:
		return region if junction_entry and goal=="fork_goal" else region+" · "+CampaignFieldUI.text(self,goal)
	return ""

func update_touch_context(item: AionCampaignTouch,active_controls: bool) -> void:
	if not active_controls or not world.mount_transition.is_empty() or CampaignVehicles.stunned(world):
		item.hide();return
	var skill: Dictionary={}
	var route_action:=CampaignRoutes.context_action(world)
	if not route_action.is_empty():item.action=route_action
	elif bool(world.mount.ridden):item.action="exit_vehicle"
	elif CampaignVehicles.can_board(world):item.action="board"
	else:
		skill=MissionHeroAbilities.context(world)
		if not bool(skill.visible):
			item.hide();return
		item.action=str(skill.label_key)
	item.visible=true
	item.disabled=not skill.is_empty() and not bool(skill.ready)
	var status: String=str(skill.get("status_key",""))
	item.caption=t(status if item.disabled and status=="skill_land" else item.action)
	item.cooldown=float(skill.get("cooldown",0.))
	var accessible_name: String=t(item.action)
	if item.accessibility_name!=accessible_name:item.accessibility_name=accessible_name
	var description: String=t(status) if item.disabled else ""
	if item.disabled and float(skill.get("remaining",0.))>0.:description+=" %.1f s"%float(skill.remaining)
	if item.accessibility_description!=description:item.accessibility_description=description

func update_ambient() -> void: CampaignAudio.update_ambient(self)

func sound(event: String) -> void: CampaignAudio.sound(self,event)

func metadata() -> void: CampaignWebBridge.metadata(self)

func accessible_action(args: Array) -> void:
	if args.size()<2:return
	var item=instance_from_id(int(str(args[1])))
	if not is_instance_valid(item) or not item is Button or not item.is_inside_tree() or not ui.is_ancestor_of(item) or not item.is_visible_in_tree() or item.disabled:return
	if str(args[0])=="focus":item.grab_focus()
	elif str(args[0])=="activate":item.pressed.emit()
