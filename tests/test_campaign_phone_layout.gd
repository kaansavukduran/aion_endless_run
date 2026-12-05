extends SceneTree
## Phone readability and framing for Mission 1: real rendered text sizes,
## touch target sizes, look-ahead, the type system and the localized loader.

const MIN_TEXT_PX := 14.
const MIN_TARGET_PX := 44.
const TURKISH := "çğıİöşüÇĞÖŞÜ"

var checks := 0
var failures := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: " + message)

func _initialize() -> void:
	call_deferred("run")

## CSS pixels per UI unit, measured from the engine's own transforms rather
## than the game's cached value (headless has no DPI scale).
func css_unit(game: AionCampaignGame) -> float:
	return root.get_final_transform().x.x * game.screen_transform.x.x

func scene_at(game: AionCampaignGame, section: String, x: float) -> void:
	game.world.load_section(section)
	game.world.player = Vector2(x, game.world.floor_at(x))
	game.world.velocity = Vector2.ZERO
	game.world.state = "playing"
	game.menu_kind = ""
	game.fade = -1.
	game.presentation_stage = ""
	game.build_ui()
	game.update_hud()
	game.update_campaign_camera(0., true)

func check_phone(game: AionCampaignGame, shape: Vector2i, ahead_before: float) -> void:
	var tag := str(shape)
	var unit := css_unit(game)
	check(absf(game.display_unit - unit) < .01, "Game measures the same CSS scale as the engine %s (%s vs %s)" % [tag, game.display_unit, unit])
	scene_at(game, "shore", 1600.)
	await process_frame
	var hud: CampaignHUD = game.hud_panel
	check(hud.point_size * unit >= MIN_TEXT_PX, "HUD primary text renders at %.1f px on %s" % [hud.point_size * unit, tag])
	check(hud.smallest_size * unit >= MIN_TEXT_PX, "Every HUD value renders at >= 14 px (%.1f) on %s" % [hud.smallest_size * unit, tag])
	var kinds: Array = []
	for row in hud.rows:
		for field in row:
			kinds.append(field.kind)
			check(int(field.font_size) * unit >= MIN_TEXT_PX, "HUD %s renders at %.1f px on %s" % [field.kind, int(field.font_size) * unit, tag])
	for kind in ["life", "weapon", "grenade", "reserve", "score", "rescues"]:
		check(kind in kinds, "HUD keeps %s visible mid-fight on %s" % [kind, tag])
	check(hud.get_rect().end.x <= game.view_w + .5, "HUD strip stays inside the screen on %s" % tag)
	var subtitle_size: int = game.subtitle.get_theme_font_size("font_size")
	check(subtitle_size * unit >= MIN_TEXT_PX, "Objective line renders at %.1f px on %s" % [subtitle_size * unit, tag])
	check(game.subtitle.position.y >= hud.strip_height, "Objective sits below the HUD strip on %s" % tag)
	var hint: Label = game.stick.get_child(0)
	check(hint.get_theme_font_size("font_size") * unit >= MIN_TEXT_PX, "Stick hint renders at %.1f px on %s" % [hint.get_theme_font_size("font_size") * unit, tag])
	# The world view is zoomed, so world captions grow with it.
	var zoom: float = game.view.transform.x.x / game.screen_transform.x.x
	for size in [14, 16, 17, 24]:
		check(game.font_size(size) * zoom * unit >= MIN_TEXT_PX, "World caption %d renders at >= 14 px on %s" % [size, tag])
	# Touch targets and the field they must not cover.
	var ground := game.ground_line()
	check(ground > game.view_h * .7, "The ground line sits low on short landscape screens (%.0f of %.0f) %s" % [ground, game.view_h, tag])
	var band_before := 220.
	check(game.view_h - ground < band_before - 30., "The dead ground band shrank from %.0f to %.0f UI units on %s" % [band_before, game.view_h - ground, tag])
	for key in game.actions:
		var item: Control = game.actions[key]
		check(item.size.x * unit >= MIN_TARGET_PX and item.size.y * unit >= MIN_TARGET_PX, "Touch %s is %.0f px on %s" % [key, item.size.x * unit, tag])
		check(item.position.y >= ground - .5, "Touch %s stays under the ground line on %s" % [key, tag])
		check(Rect2(0, 0, game.view_w, game.view_h).encloses(item.get_rect()), "Touch %s is on screen on %s" % [key, tag])
		var caption: int = maxi(roundi(item.size.x * .21), item.min_caption_size)
		check(caption * unit >= MIN_TEXT_PX, "Touch %s caption renders at %.1f px on %s" % [key, caption * unit, tag])
		for other in game.actions:
			if other != key:
				check(not item.get_rect().intersects(game.actions[other].get_rect()), "Touch %s and %s do not overlap on %s" % [key, other, tag])
	check(game.stick.size.x * unit >= MIN_TARGET_PX and game.stick.position.y >= ground - .5, "Stick is large and under the ground line on %s" % tag)
	check(hint.get_global_rect().position.y >= ground - .5, "Stick hint stays in the control band on %s" % tag)
	check(game.pause_button.size.x * unit >= MIN_TARGET_PX and game.pause_button.size.y * unit >= MIN_TARGET_PX, "Pause is a 44 px target on %s" % tag)
	# Look-ahead is never reduced.
	var ahead := game.view.camera_x + game.view.scene_w - game.world.player.x
	check(ahead >= ahead_before - .5, "Look-ahead %.1f >= %.1f world units on %s" % [ahead, ahead_before, tag])
	check(game.view.transform.x.x / game.screen_transform.x.x > 1.05, "The world draws larger on %s" % tag)
	check(is_equal_approx(game.view.ground, 428.), "Everything above the ground keeps its world height on %s" % tag)
	# Badges and notices clear the anchored interface.
	var strip_scene: float = hud.strip_height * game.view.scene_h / game.view_h
	check(game.world_hud_bottom() >= strip_scene - .1, "Chain badge clearance includes the HUD strip on %s" % tag)
	var objective: Rect2 = game.subtitle.get_rect()
	var to_scene: float = game.view.scene_h / game.view_h
	check(game.world_hud_bottom(objective.position.x * to_scene, objective.end.x * to_scene) >= objective.end.y * to_scene - .1, "Chain badge clearance includes the objective it overlaps on %s" % tag)
	# Pause menu buttons are reachable targets with readable labels.
	game.menu_kind = "paused"
	game.world.state = "paused"
	game.build_ui()
	await process_frame
	await process_frame
	for button in game.buttons:
		check(button.size.y * unit >= MIN_TARGET_PX, "Pause action %s is %.0f px tall on %s" % [button.text, button.size.y * unit, tag])
		check(button.get_theme_font_size("font_size") * unit >= MIN_TEXT_PX, "Pause action %s label renders >= 14 px on %s" % [button.text, tag])
	game.menu_kind = ""

func check_desktop(game: AionCampaignGame) -> void:
	scene_at(game, "shore", 1600.)
	check(is_equal_approx(game.view.scene_w, 1152.) and is_equal_approx(game.view.scene_h, 648.), "Desktop 1280x720 keeps its unzoomed scene")
	check(is_equal_approx(game.view.ground, 556.), "Desktop ground line is unchanged")
	check(is_equal_approx(game.camera_anchor, AionCampaignGame.CAMERA_ANCHOR), "Desktop camera anchor is unchanged")
	var ahead := game.view.camera_x + game.view.scene_w - game.world.player.x
	check(absf(ahead - 1152. * .66) < .5, "Desktop look-ahead is unchanged (%.1f)" % ahead)

func check_fonts() -> void:
	var game_face: Font = load("res://assets/fonts/Jersey10-Regular.ttf")
	var reading_face: Font = load("res://assets/Lexend.ttf")
	for c in TURKISH:
		check(game_face.has_char(c.unicode_at(0)), "Jersey 10 draws Turkish %s" % c)
		check(reading_face.has_char(c.unicode_at(0)), "Lexend draws Turkish %s" % c)
	# Every letter of the shipped Turkish and English campaign copy is drawn by
	# both faces; symbols may come from the bundled Noto fallbacks.
	var fallbacks: Array = RunnerInterfaceOptions.fallback_fonts()
	var seen := {}
	var sources: Array = [preload("res://assets/locales/campaign_ui.json").data, preload("res://assets/locales/campaign.json").data]
	var strings: Array = []
	for source in sources:
		for language in ["tr", "en"]:
			if source.has(language):
				for key in source[language]:
					strings.append(str(source[language][key]))
	for language in ["tr", "en"]:
		for key in ["life", "reserve", "score", "keepers", "grenade", "boost", "pause", "font_pixel", "font_readable"]:
			strings.append(GameText.get_text(language, key))
			strings.append(AionCampaignText.word(language, key))
	var missing_letters := []
	var missing_any := []
	for value in strings:
		for c in value:
			if seen.has(c) or c in [" ", "\n", "\t"]:
				continue
			seen[c] = true
			var code: int = str(c).unicode_at(0)
			var letter: bool = str(c).to_upper() != str(c).to_lower() or c == "ı"
			if letter and not (game_face.has_char(code) and reading_face.has_char(code)):
				missing_letters.append(c)
			var drawn: bool = game_face.has_char(code)
			for face in fallbacks:
				drawn = drawn or (face != null and face.has_char(code))
			if not drawn:
				missing_any.append(c)
	check(missing_letters.is_empty(), "Both faces cover every TR/EN letter (missing %s)" % [missing_letters])
	check(missing_any.is_empty(), "The font chain covers every TR/EN character (missing %s)" % [missing_any])
	# Font modes: the new look is the default, old device-font saves migrate once.
	var options := RunnerInterfaceOptions.new()
	var cfg := ConfigFile.new()
	options.load_from(cfg)
	check(options.font_mode == "pixel", "New saves start on the game face")
	cfg.set_value("prefs", "font_mode", "system")
	options.load_from(cfg)
	check(options.font_mode == "pixel", "A pre-0.72 device-font save moves to the game face")
	cfg.set_value("prefs", "font_mode", "pixel")
	options.load_from(cfg)
	check(options.font_mode == "pixel", "An explicit pixel choice is kept")
	options.font_mode = "readable"
	options.save_to(cfg)
	check(int(cfg.get_value("prefs", "font_mode_revision", 0)) == RunnerInterfaceOptions.FONT_REVISION, "Saving records the font revision")
	var restored := RunnerInterfaceOptions.new()
	restored.load_from(cfg)
	check(restored.font_mode == "readable", "The readable option survives a reload after migration")
	var pixel_theme := options.theme(game_face)
	check(pixel_theme.default_font is FontFile and pixel_theme.default_font.data == reading_face.data, "Readable mode sets the interface in Lexend")
	options.font_mode = "pixel"
	pixel_theme = options.theme(game_face)
	check(pixel_theme.default_font.data == game_face.data and options.paragraph_font.data == reading_face.data, "Pixel mode pairs Jersey 10 with Lexend paragraphs")
	check(not pixel_theme.default_font.fallbacks.is_empty(), "The game face keeps the Noto and CJK fallbacks")

func check_loading() -> void:
	var loader: GDScript = load("res://scripts/brand_loading.gd")
	var phrases: Dictionary = loader.PHRASES
	check(phrases.tr[0] == "Yükleniyor…" and phrases.en[0] == "Loading…", "Loader copy exists in Turkish and English")
	var cfg := ConfigFile.new()
	check(loader.language_from(cfg, "tr_TR") == "tr", "A Turkish device sees Yükleniyor…")
	check(loader.language_from(cfg, "en_US") == "en", "An English device sees Loading…")
	check(loader.language_from(cfg, "de_DE") == "en", "Other locales fall back to English copy")
	cfg.set_value("prefs", "language", "tr")
	cfg.set_value("prefs", "language_override", true)
	cfg.set_value("prefs", "language_mode_revision", 2)
	check(loader.language_from(cfg, "en_US") == "tr", "A Turkish choice in Settings wins over the device locale")
	check(loader.TEXT == preload("res://assets/fonts/Jersey10-Regular.ttf"), "Loader status copy uses the game face")

func run() -> void:
	check_fonts()
	check_loading()
	var game := AionCampaignGame.new()
	game.language = "tr"
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.audio_enabled = false
	game.world.prewarm_art = false
	game.world.begin("aion")
	# Reference look-ahead of the unzoomed 0.71 framing: (1 - 0.34) * scene width.
	for shape in [Vector2i(844, 390), Vector2i(667, 375), Vector2i(740, 360)]:
		root.size = shape
		await process_frame
		game.touch_mode = true
		game.resize()
		await process_frame
		await check_phone(game, shape, .66 * game.view_w)
	root.size = Vector2i(1280, 720)
	await process_frame
	game.touch_mode = false
	game.resize()
	await process_frame
	check_desktop(game)
	game.queue_free()
	await process_frame
	print("RESULT: %d phone layout checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
