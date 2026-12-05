extends Control
# ResourceLoader reports real project loading; setup after 100% is indeterminate.
const FRUIT=preload("res://assets/fragaria-strawberry.png")
# Pixelify Sans is the studio wordmark only; status copy uses the game's face.
const PIXEL=preload("res://assets/PixelifySans.ttf")
const TEXT=preload("res://assets/fonts/Jersey10-Regular.ttf")
const SCENE="res://main.tscn"
const PHRASES := {
	"en": ["Loading…", "Preparing…", "Could not load the game.", "Try again"],
	"tr": ["Yükleniyor…", "Hazırlanıyor…", "Oyun yüklenemedi.", "Yeniden dene"]
}
const SEGMENTS := 10
const STRAWBERRY := Color("ed394e")
const INACTIVE_SEGMENT := Color("65616f")
var progress := -1.0
var failed := false
var loading := false
var starting := false
var retry: Button
var lang := "en"
var activity_segment := 0
var reduced_motion := false

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color.BLACK)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if OS.has_feature("web"):
		# The web shell already showed verified pack loading. Avoid a second splash.
		get_tree().change_scene_to_file.call_deferred(SCENE)
		return
	var config := ConfigFile.new()
	config.load("user://save.cfg")
	lang = language_from(config, OS.get_locale())
	reduced_motion = bool(config.get_value("prefs", "reduced_motion", DisplayServer.accessibility_should_reduce_animation()))
	retry = Button.new()
	retry.text = PHRASES[lang][3]
	retry.accessibility_name = retry.text
	retry.add_theme_font_override("font",TEXT)
	var dark := RunnerInterfaceOptions.new()
	retry.add_theme_stylebox_override("normal",dark.style("surface"))
	retry.add_theme_stylebox_override("hover",dark.style("raised","accent"))
	retry.add_theme_stylebox_override("pressed",dark.style("pressed","accent"))
	var focus := dark.style("surface","accent")
	focus.bg_color = Color.TRANSPARENT
	retry.add_theme_stylebox_override("focus",focus)
	retry.pressed.connect(begin)
	add_child(retry)
	retry.hide()
	get_viewport().size_changed.connect(queue_redraw)
	begin.call_deferred()

## The game's own rule: a language chosen in Settings, else the device locale.
static func language_from(config: ConfigFile, locale: String) -> String:
	var saved_language := GameText.overridden_language(config)
	var chosen := GameText.language_for_locale(locale) if saved_language.is_empty() else saved_language
	return chosen if PHRASES.has(chosen) else "en"

func begin() -> void:
	failed = false
	progress = -1.0
	starting = false
	activity_segment = 0
	retry.hide()
	loading = ResourceLoader.load_threaded_request(SCENE) == OK
	set_process(loading)
	if not loading:
		show_failure()
	queue_redraw()

func _process(_dt: float) -> void:
	if not loading:
		return
	var previous_percent := display_percent()
	var previous_segment := activity_segment
	var detail := []
	var status := ResourceLoader.load_threaded_get_status(SCENE, detail)
	if status == ResourceLoader.THREAD_LOAD_LOADED:
		loading = false
		starting = true
		progress = 1.0
		set_process(false)
		queue_redraw()
		finish.call_deferred()
		return
	if status in [ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE]:
		show_failure()
		return
	if not detail.is_empty():
		progress = maxf(progress, clampf(float(detail[0]), 0.0, 1.0))
	if progress < 0.0 and not reduced_motion:
		activity_segment = posmod(floori(Time.get_ticks_msec() / 125.0), SEGMENTS)
	if previous_percent != display_percent() or previous_segment != activity_segment:
		queue_redraw()

func show_failure() -> void:
	loading = false
	starting = false
	failed = true
	set_process(false)
	retry.show()
	retry.grab_focus()
	queue_redraw()

func display_percent() -> int:
	return -1 if progress < 0.0 else floori(progress * 100.0)

func finish() -> void:
	# Give the final phase one actual render; never impose an artificial timer.
	await get_tree().process_frame
	var packed=ResourceLoader.load_threaded_get(SCENE)
	if packed is PackedScene and get_tree().change_scene_to_packed(packed)==OK:return
	show_failure()

func centered(value: String,at: Vector2,font_size: int,color: Color=Color.WHITE,face: Font=TEXT) -> void:
	var width:=face.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	draw_string(face,Vector2(at.x-width*.5,at.y).round(),value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)

func _draw() -> void:
	var raw:=size
	var safe:=Rect2(Vector2.ZERO,raw)
	if OS.has_feature("mobile"):safe=preload("res://scripts/interface_options.gd").native_safe_layout(raw)
	var logical:=Vector2(540,960) if raw.y>raw.x else Vector2(960,540)
	var scale_value:=minf(safe.size.x/logical.x,safe.size.y/logical.y)
	var origin: Vector2=safe.position+(safe.size-logical*scale_value)*.5
	var canvas := Transform2D(0.0, Vector2.ONE*scale_value, 0.0, origin)
	draw_rect(Rect2(Vector2.ZERO,raw),Color.BLACK)
	var x:=logical.x*.5
	var portrait:=logical.y>logical.x
	var y:=logical.y*.31 if portrait else logical.y*.25
	var fruit_size:=FRUIT.get_size()*minf(116.0/FRUIT.get_width(),130.0/FRUIT.get_height())
	draw_texture_rect(FRUIT,canvas*Rect2(Vector2(x,y)-fruit_size*.5,fruit_size),false)
	centered("Fragaria Interactive",canvas*Vector2(x,y+112),maxi(1,roundi(34*scale_value)),Color.WHITE,PIXEL)
	var bar_y:=logical.y*.63 if portrait else logical.y*.64
	var status_size := maxi(1,roundi(28*scale_value))
	centered(PHRASES[lang][2 if failed else (1 if starting else 0)], canvas*Vector2(x,bar_y-44), status_size)
	if not failed:
		var percent := display_percent()
		centered(str(percent)+"%" if percent >= 0 else "…", canvas*Vector2(x,bar_y-12), status_size, STRAWBERRY)
		var width := 360.0
		draw_rect(canvas*Rect2(x-width*.5-6,bar_y,width+12,38),Color("403a4e"))
		for i in SEGMENTS:
			var filled := i == activity_segment if percent < 0 else percent >= (i + 1) * 10
			draw_rect(canvas*Rect2(x-width*.5+i*36+2,bar_y+5,32,28), STRAWBERRY if filled else INACTIVE_SEGMENT)
	var version := "v"+str(ProjectSettings.get_setting("application/config/version"))
	draw_string(TEXT,(canvas*Vector2(20,logical.y-22)).round(),version,HORIZONTAL_ALIGNMENT_LEFT,-1,maxi(1,roundi(20*scale_value)),Color.WHITE)
	if failed and is_instance_valid(retry):
		retry.position=(canvas*Vector2(x-120,bar_y)).round()
		retry.size=Vector2(roundf(240*scale_value),maxf(44.,roundf(56*scale_value)))
		if retry.get_theme_font_size("font_size") != status_size:
			retry.add_theme_font_size_override("font_size",status_size)
