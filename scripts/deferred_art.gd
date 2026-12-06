class_name RunnerDeferredArt
extends RefCounted
## Art drawn only by the endless run. Web builds export these sheets into a
## second pack (addons/aion_runs_pack/deferred_art_export.gd) that the page
## downloads the first time the endless run opens, so the first download holds
## only what the front menu, hero roster and Mission 1 draw. Desktop and
## Android builds keep one pack, where available() is always true.
## Source files are never changed; the exported bytes are the same imports.

const PACK := "legacy"
## Where the web shell writes the verified pack in the engine's file system.
const WEB_PACK_PATH := "/aion-legacy.pck"
## Native fallback: a split pack placed beside the executable is mounted too.
const NATIVE_PACK_FILE := "aion-legacy.pck"
const PATHS: PackedStringArray = [
	"res://assets/adventure-combat.png",
	"res://assets/adventure-enemies.png",
	"res://assets/adventure-items.png",
	"res://assets/agility-owl.png",
	"res://assets/agility-wolf.png",
	"res://assets/aion-runner.png",
	"res://assets/boss-story-reactions.png",
	"res://assets/canonical-aion.png",
	"res://assets/canonical-owl.png",
	"res://assets/canonical-rolls.png",
	"res://assets/canonical-sheep.png",
	"res://assets/canonical-wolf.png",
	"res://assets/companion-actions.png",
	"res://assets/emre-encounters.png",
	"res://assets/emre-movement.png",
	"res://assets/encounter-bosses.png",
	"res://assets/encounter-defeats.png",
	"res://assets/encounter-weapons.png",
	"res://assets/eren-animations.png",
	"res://assets/evolution-barriers.png",
	"res://assets/evolution-celebrants.png",
	"res://assets/evolution-rolls.png",
	"res://assets/evolution-strikes.png",
	"res://assets/forge-eightway.png",
	"res://assets/forge-embark.png",
	"res://assets/forge-mouth-aim.png",
	"res://assets/forge-mouth-carry.png",
	"res://assets/frontier-boss.png",
	"res://assets/frontier-heroes.png",
	"res://assets/frontier-parkour.png",
	"res://assets/low-somersaults.png",
	"res://assets/motion-aion.png",
	"res://assets/motion-elements.png",
	"res://assets/motion-girls.png",
	"res://assets/motion-owl.png",
	"res://assets/motion-powers.png",
	"res://assets/motion-rolls.png",
	"res://assets/motion-sheep.png",
	"res://assets/motion-terrain.png",
	"res://assets/motion-wolf.png",
	"res://assets/motion-world.png",
	"res://assets/orchard-fruits.png",
	"res://assets/owl-runner.png",
	"res://assets/owl.png",
	"res://assets/pirate-walk.png",
	"res://assets/pixel-owl.png",
	"res://assets/pixel-wolf.png",
	"res://assets/polish-abilities.png",
	"res://assets/polish-rolls.png",
	"res://assets/runner-panorama-desert.png",
	"res://assets/runner-panorama-snow.png",
	"res://assets/runner-panorama-swamp.png",
	"res://assets/runner-panorama-city.png",
	"res://assets/runner-panorama-forest.png",
	"res://assets/runner-panorama-volcano.png",
	"res://assets/runner-creature-defeats.png",
	"res://assets/runner-biome-ledges.png",
	"res://assets/runner-field-details.png",
	"res://assets/sheep-runner.png",
	"res://assets/sheep.png",
	"res://assets/shoulder-somersaults.png",
	"res://assets/wolf-runner.png",
	"res://assets/wolf.png",
]

static var _lookup: Dictionary = {}
static var _available := false
## "idle", "downloading", "ready" or "failed"; progress is 0..1 or -1.
static var state := "idle"
static var progress := -1.0
## Tests: behave as a split build whose pack has not arrived, and record every
## deferred sheet something tried to read before it did.
static var simulate_missing := false
static var early_reads: Dictionary = {}

static func deferred(path: String) -> bool:
	if _lookup.is_empty():
		for item in PATHS:_lookup[item]=true
	return _lookup.has(path)

static func available() -> bool:
	if simulate_missing:return false
	if not _available:
		_available=true
		for path in PATHS:
			if not FileAccess.file_exists(path+".import"):_available=false;break
	return _available

## A deferred sheet read while the pack is absent is a classification bug: it
## is recorded, and a split build draws nothing instead of stopping the script.
static func note_read(path: String) -> bool:
	if not deferred(path) or available():return true
	early_reads[path]=true
	if simulate_missing:return true
	push_error("Deferred art read before its pack was mounted: "+path)
	return false

static func request() -> void:
	if available():state="ready";progress=1.;return
	if state=="downloading":return
	progress=-1.
	if OS.has_feature("web"):
		var started=JavaScriptBridge.eval("Boolean(window.AION_BOOT&&window.AION_BOOT.loadExtra&&window.AION_BOOT.loadExtra('%s'))"%PACK)
		state="downloading" if bool(started) else "failed"
	else:
		state="ready" if mount(native_pack_path()) else "failed"

static func poll() -> String:
	if state!="downloading" or not OS.has_feature("web"):return state
	var raw=JavaScriptBridge.eval("JSON.stringify(window.AION_BOOT&&window.AION_BOOT.extra?window.AION_BOOT.extra('%s'):{phase:'failed'})"%PACK)
	var status=JSON.parse_string(str(raw))
	if not status is Dictionary:state="failed";return state
	var total:=float(status.get("total",0))
	progress=clampf(float(status.get("loaded",0))/total,0.,1.) if total>0. else -1.
	match str(status.get("phase","")):
		"ready":state="ready" if mount(str(status.get("path",WEB_PACK_PATH))) else "failed"
		"failed":state="failed"
	return state

static func mount(path: String) -> bool:
	if path.is_empty() or not FileAccess.file_exists(path):return false
	if not ProjectSettings.load_resource_pack(path,false):return false
	_available=false
	return available()

static func native_pack_path() -> String:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--aion-deferred-pack="):return argument.trim_prefix("--aion-deferred-pack=")
	return OS.get_executable_path().get_base_dir().path_join(NATIVE_PACK_FILE)
