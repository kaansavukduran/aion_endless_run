class_name CampaignWorkshop
extends RefCounted

const SECTION := "workshop"
const LENGTH := 4490.
const PLATFORM := Rect2(270., -72., 175., 18.)
const BEAM := Rect2(540., -126., 100., 70.)
const WORKBENCH := 3395.
const EXIT := 4290.
const QUICK_LENGTH := 1390.
const QUICK_EXIT := 1200.
const KEEPER := "workshop:keeper"
const STOPS := ["jump", "crawl", "dash", "aim", "high", "punch", "bomb", "rescue", "gift", "hero", "moving_fire"]
const QUICK_STOPS := ["jump", "aim", "bomb"]
const QUICK_POSITIONS := {
	"jump": Vector2(355., -72.), "aim": Vector2(632., -30.),
	"bomb": Vector2(1030., -30.), "exit": Vector2(QUICK_EXIT, -24.),
}
const ADVANCED_STOPS := ["board", "drive", "dismount", "equip", "last_round", "empty"]
const POSITIONS := {
	"jump": Vector2(355., -72.), "crawl": Vector2(600., -8.), "dash": Vector2(780., -4.),
	"aim": Vector2(1210., -30.), "high": Vector2(1440., -145.), "punch": Vector2(1650., -30.),
	"bomb": Vector2(1980., -30.), "rescue": Vector2(2200., -32.), "gift": Vector2(2200., 0.),
	"hero": Vector2(2670., -35.), "moving_fire": Vector2(3160., -30.),
	"exit": Vector2(EXIT, -24.), "board": Vector2(3490., -40.),
	"drive": Vector2(3700., 0.), "dismount": Vector2(3720., -38.), "equip": Vector2(3850., -28.),
	"last_round": Vector2(4010., -30.), "empty": Vector2(4140., -30.),
}
const COPY := {
	"title": ["Ölümsüz Dede’nin Atölyesi", "Immortal Elder’s Workshop"],
	"elder": ["Ölümsüz Dede", "Immortal Elder"],
	"go": ["Eğitimi atla", "Skip tutorial"], "return": ["Göreve dön", "Return to mission"],
	"start": ["Göreve başla", "Start mission"],
	"open": ["Atölyede dene", "Practice in the workshop"],
	"retry": ["Atölyeyi baştan al", "Restart practice"],
	"advanced": ["İleri talim", "Advanced practice"], "map": ["Rota levhası", "Route board"],
	"map_route": ["Fener Kıyısı → Kırık İskele → Fener Kavşağı → Bakır Röle", "Lantern Shore → Broken Quay → Lantern Junction → Copper Relay"],
	"map_here": ["Buradasın · Atölye", "You are here · Workshop"],
	"map_hint": ["Sahadaki bayraklar kontrol noktasını kaydeder. Harita izlediğin yolu gösterir.", "Flags save checkpoints in the field. The map shows the route you took."],
	"jump": ["Platforma zıpla", "Jump onto the platform"],
	"jump_tap": ["Zıplamaya kısa basıp bırak ve platforma çık", "Tap and release Jump to reach the platform"],
	"tap_jump": ["Kısa basıp bırak", "Tap and release"],
	"welcome": ["Önce şu tahtaya çık. Altın işaret sıradaki denemeyi gösterir.", "Start on that plank. The gold marker points to your next exercise."],
	"quick_welcome": ["Dede · Şu tahtaya çık, sonra hedefleri dene.", "Elder · Jump onto the plank, then try the targets."],
	"crawl": ["Kirişin altından eğilerek geç", "Crouch under the beam"],
	"dash": ["Çizgiyi deparla geç", "Sprint across the line"],
	"aim": ["Öndeki hedefe uzaktan ateş et", "Shoot the target ahead from a distance"],
	"high": ["Yukarı nişan al ve hedefi vur", "Aim high and hit the target"],
	"punch": ["Kuklaya yaklaş ve yumrukla vur", "Get close and punch the dummy"],
	"bomb": ["Çizgiden işaretli alana bomba at", "Throw a grenade from the line into the marked area"],
	"rescue": ["İpi kes veya ipi uzaktan vur", "Cut the rope or shoot it from a distance"],
	"gift": ["Bekçiye yaklaş, hediyesini al", "Approach the keeper and collect the gift"],
	"aion": ["Havada iki kez daha zıpla", "Jump twice more in midair"],
	"sheep": ["Yedek koyunla işaretli yere ilerle", "Lead your spare sheep to the marker"],
	"rabbit": ["Zıplamayı basılı tutup bırak, sonra alevli deparla hedefe vur", "Hold and release Jump, then hit the target with a flame sprint"],
	"armadillo": ["Kabuğa girip kuklaya çarp", "Roll into the dummy"],
	"frog_jump": ["Yüksek sıçramak için zıplamayı basılı tutup bırak", "Hold and release Jump for a higher leap"],
	"frog": ["Küçük kuklayı yut, aynı tuşla fırlat", "Swallow the small dummy, then press again to spit"],
	"moving_fire": ["Yürürken son hedefi vur", "Hit the final target while walking"],
	"exit": ["Çıkış fenerine ilerle", "Walk to the exit lantern"],
	"board": ["Skimmer’a bin", "Board the skimmer"],
	"drive": ["Skimmer’la ilerle", "Drive the skimmer forward"],
	"dismount": ["Araçtan in", "Dismount"],
	"equip": ["Yerdeki silahı al", "Pick up the weapon"],
	"last_round": ["Son mermini ateşle", "Fire your last round"],
	"empty": ["Cephanen bitti. Yaklaş ve yumruk at", "Out of ammo. Get close and punch"],
}
const COACHING := {
	"crawl": ["Başını kirişin altında tut ve karşı taraftan çık.", "Stay low until you clear the other side of the beam."],
	"dash": ["Biraz hızlan ve yerdeki çizgiyi geç.", "Build up some speed and cross the line on the floor."],
	"aim": ["Aranda boşluk bırak. Yaklaşırsan silah yerine yumruk kullanırsın.", "Leave some room. Get too close and you'll punch instead of firing."],
	"high": ["Asılı hedefin altına gel. Nişan yukarıdayken ateş et.", "Stand below the hanging target. Aim up as you fire."],
	"punch": ["Kuklanın kol mesafesine gir. Aynı ateş düğmesi bu kez yumruk atar.", "Get within arm's reach. Your Fire button now throws a punch."],
	"bomb": ["Altın çizgiden atarsan bomba hedefin yanına düşer.", "Throw from the gold line to land the grenade near the target."],
	"rescue": ["Yakından ateş düğmesine basarsan bıçakla ipi kesersin.", "Press Fire up close to cut the rope with your knife."],
	"gift": ["Bekçi çantasını açınca hediyenin üzerine yürü.", "When the keeper opens her bag, walk over the gift."],
	"aion": ["Her ek sıçrama için düğmeyi bırakıp yeniden bas.", "Release and press Jump again for each extra jump."],
	"sheep": ["Kurtardığın yedek koyun seni takip eder. Altın işarete birlikte ulaşın.", "Your rescued sheep follows you. Reach the gold marker together."],
	"rabbit": ["Önce sıçramayı şarj et. Yere inince kuklaya doğru depar at.", "Charge a jump first. After landing, sprint into the dummy."],
	"armadillo": ["Kabuğa kapanmadan önce kuklaya dön.", "Face the dummy before you tuck into your shell."],
	"frog_jump": ["Düğmeyi basılı tut ve çömelince bırak.", "Hold Jump and release after you crouch."],
	"frog": ["Küçük hedefin karşısında dilini kullan. Aynı düğme hedefi geri fırlatır.", "Use your tongue facing the small target. The same button spits it back out."],
	"moving_fire": ["Adımlarını kesmeden ateş et. Önündeki kukla hareketli atışı algılar.", "Keep your feet moving as you fire. This dummy registers a shot on the move."],
	"exit": ["Kıyıda bu fenerlerin hattı kesildi. Çıkıştan onları bulabilir veya tezgâhta talime devam edebilirsin.", "The lantern line went dark at the shore. Take the exit to help, or keep practising at the bench."],
	"advanced_exit": ["Hazırsın. Kıyıdaki ilk fenerin tellerine bak.", "You're ready. Look at the first lantern's wires on the shore."],
	"last_round": ["Bir mermin kaldı. Tükendiğinde yumruk atabilirsin.", "You have one round left. Once it's gone, you can still punch."],
	"exit_ahead": ["İşaretli alıştırmaya geri dön. İstersen Eğitimi atla düğmesini kullan.", "Return to the marked exercise or use Skip tutorial to leave now."],
}

var lesson := "jump"
var marker := Vector2(355., -72.)
var crawled := false
var charged := false
var swallowed := false
var advanced := false
var advanced_finished := false
var lesson_started := 0.
var quick: bool

func _init(short_course: bool=true) -> void:
	quick=short_course

func exit_x() -> float:
	return QUICK_EXIT if quick else EXIT

static func word(language: String, key: String) -> String:
	return str(COPY[key][1 if language == "en" else 0])

func coaching(language: String, world) -> String:
	var key := "advanced_exit" if lesson == "exit" and advanced_finished else hint_key(world)
	if world.player.x >= exit_x() and lesson != "exit": key = "exit_ahead"
	if quick:
		if key in ["jump", "jump_tap"]: return word(language, "quick_welcome")
		return COACHING.exit_ahead[1 if language == "en" else 0] if key=="exit_ahead" else ""
	if key in ["jump", "jump_tap"]: return word(language, "welcome")
	return str(COACHING[key][1 if language == "en" else 0]) if COACHING.has(key) else ""

func progress_text(language: String) -> String:
	var steps := ADVANCED_STOPS if advanced else (QUICK_STOPS if quick else STOPS)
	var index: int = steps.find(lesson)
	var title := word(language, "advanced" if advanced else "title")
	return "%s  ·  %d/%d" % [title, steps.size() if index < 0 else index+1, steps.size()]

static func set_up(world) -> void:
	world.section = SECTION
	world.player = Vector2(140., 0.)
	world.stop_inputs()
	world.platforms.append(PLATFORM)
	if not world.workshop_quick:world.platforms.append(Rect2(BEAM.position, Vector2(BEAM.size.x, 18.)))
	world.boss = CampaignBossPressure.initial_state(world.length() + 400.)
	world.mount = {"available":false, "ridden":false, "x":0., "hp":CampaignVehicles.MAX_HP}
	world.checkpoint_ready = false
	world.state = "playing"

static func target(world, id: String, x: float, y: float, style: String) -> void:
	world.spawn_enemy("gnome", x, y, world.enemies.size())
	var enemy: Dictionary = world.enemies.back()
	enemy.id = "workshop:" + id
	enemy.practice = true
	enemy.practice_style = style

static func defeated(world, id: String) -> bool:
	return world.awarded.has("workshop:" + id)

func set_lesson(world, next: String) -> void:
	lesson = next
	marker = QUICK_POSITIONS[next] if quick else POSITIONS[next]
	lesson_started = world.time
	match next:
		"aim", "high": target(world, next, marker.x, marker.y + 30., "")
		"punch", "empty": target(world, next, marker.x, 0., "melee")
		"moving_fire": target(world, next, marker.x, 0., "moving_shot")
		"bomb": target(world, next, marker.x, 0., "practice_grenade")
		"rescue":
			world.npcs.append({"id":KEEPER, "x":marker.x, "home_x":marker.x, "y":0., "freed":false, "variant":0, "role":"keeper", "gift":"grenade", "free_age":0., "phase":"bound", "thank_age":0., "facing":-1, "roam_clock":0., "secret":""})
		"hero":
			match world.character:
				"rabbit", "eren": target(world, "hero", marker.x, 0., "flame_dash")
				"armadillo": target(world, "hero", marker.x, 0., "roll")
				"frog": target(world, "hero", marker.x, 0., "swallow")
		"board":
			world.mount = {"available":true, "ridden":false, "type":"skimmer", "x":marker.x, "floor_y":0., "hp":CampaignVehicles.MAX_HP}
		"equip": world.pickups.append({"id":"workshop:weapon", "kind":"scatter", "x":marker.x, "y":marker.y})
		"last_round":
			world.ammunition = 1
			world.pistol_reserve = 0
			world.bullets.clear()

func start_advanced(world) -> void:
	advanced = true
	set_lesson(world, "board")

func at_bench(world) -> bool:
	return not quick and lesson == "exit" and absf(world.player.x - WORKBENCH) < 175.

func step(world) -> void:
	if lesson not in ["last_round", "empty"] and not CampaignWeapons.has_rounds(world):
		world.ammunition = 8
	if lesson == "bomb" and world.grenades == 0 and world.bombs.is_empty() and world.grenade_throw.is_empty():
		world.grenades = 3
	var x: float = world.player.x
	match lesson:
		"jump":
			var over_plank: bool=x>=PLATFORM.position.x and x<=PLATFORM.end.x and world.player.y<=PLATFORM.position.y+.1
			if over_plank and (quick or world.grounded()):
				set_lesson(world, "aim" if quick else "crawl")
		"crawl":
			if BEAM.has_point(Vector2(x, -65.)) and world.crouching(): crawled = true
			if crawled and x >= BEAM.end.x + 12.: set_lesson(world, "dash")
		"dash":
			if x >= 730. and world.velocity.x > 315.: set_lesson(world, "aim")
		"aim", "high", "punch", "bomb":
			if defeated(world, lesson):
				var next: String=STOPS[STOPS.find(lesson) + 1] if not quick else ("bomb" if lesson=="aim" else "exit")
				set_lesson(world, next)
		"rescue":
			if world.rescued.has(KEEPER): set_lesson(world, "gift")
		"gift":
			for item in world.pickups:
				if str(item.get("rescue_id", "")) == KEEPER: marker = Vector2(item.x, item.y)
			if world.taken.has(KEEPER + ":supply"): set_lesson(world, "hero")
		"hero":
			if hero_practised(world): set_lesson(world, "moving_fire")
		"moving_fire":
			if defeated(world, lesson): set_lesson(world, "exit")
		"board":
			if world.mount.ridden and world.mount_transition.is_empty(): set_lesson(world, "drive")
		"drive":
			if world.mount.ridden and x >= marker.x: set_lesson(world, "dismount")
		"dismount":
			if not world.mount.ridden and world.mount_transition.is_empty(): set_lesson(world, "equip")
		"equip":
			if world.taken.has("workshop:weapon"): set_lesson(world, "last_round")
		"last_round":
			if not CampaignWeapons.has_rounds(world): set_lesson(world, "empty")
		"empty":
			if defeated(world, lesson):
				advanced_finished = true
				set_lesson(world, "exit")

func hero_practised(world) -> bool:
	if absf(world.player.x - POSITIONS.hero.x) > 420.: return false
	if world.player.y < -235. and world.jumps == 1: charged = true
	match world.character:
		"aion": return world.jumps >= 3
		"sheep": return world.flock == 2 and world.player.x >= marker.x
		"rabbit", "eren":
			if not defeated(world, "hero"): return false
			return charged
		"armadillo": return defeated(world, "hero")
		"frog":
			if not world.frog_meal.is_empty(): swallowed = true
			return charged and swallowed and world.frog_meal.is_empty()
	return false

func hint_key(world) -> String:
	if lesson == "jump" and world.character in world.CHARGE_HEROES: return "jump_tap"
	if lesson == "hero":
		if world.character == "eren": return "rabbit"
		if world.character == "frog" and not charged: return "frog_jump"
		return world.character
	return lesson
