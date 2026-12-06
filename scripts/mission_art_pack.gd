class_name MissionArtPack
extends RefCounted

const SENTINEL := "res://assets/m1-panorama-water-portrait.png"
static var state := "idle"
static var progress := -1.

static func contains(path: String) -> bool:
	if not path.ends_with(".png"):return false
	if path.begins_with("res://assets/cohesion/"):
		for family in ["heavy-machines-","mini-bosses-","water-enemies-","garden-enemies-","root-enemies-","ground-"]:
			if path.get_file().begins_with(family):return true
	return path.begins_with("res://assets/m1-panorama-") and not path.get_file().begins_with("m1-panorama-shore")

static func available() -> bool:
	return FileAccess.file_exists(SENTINEL+".import")

static func request() -> void:
	if available():state="ready";progress=1.;return
	if state=="downloading":return
	progress=-1.
	var started=JavaScriptBridge.eval("Boolean(window.AION_BOOT && window.AION_BOOT.loadExtra('mission'))") if OS.has_feature("web") else false
	state="downloading" if started else "failed"

static func poll() -> String:
	if state!="downloading":return state
	var info=JSON.parse_string(str(JavaScriptBridge.eval("JSON.stringify(window.AION_BOOT.extra('mission'))")))
	if not info is Dictionary:state="failed";return state
	var total:=float(info.get("total",0))
	progress=clampf(float(info.get("loaded",0))/total,0.,1.) if total>0. else -1.
	if info.phase=="ready":
		state="ready" if ProjectSettings.load_resource_pack(str(info.path),false) and available() else "failed"
	elif info.phase=="failed":state="failed"
	return state
