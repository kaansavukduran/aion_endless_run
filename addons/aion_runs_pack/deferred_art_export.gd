@tool
extends EditorExportPlugin
# Web exports move the endless-run sheets (RunnerDeferredArt.PATHS) out of the
# main pack into index.legacy.pck next to it; the page fetches that pack only
# when the endless run first opens. The imported bytes are copied unchanged.
# Other platforms keep one pack. Source files are never modified.

const OUTPUT_SUFFIX := ".legacy.pck"

var packer: PCKPacker
var mission: PCKPacker
var output := ""
var staging := ""
var features := PackedStringArray()
var added := 0

func _get_name() -> String:
	return "AionDeferredArt"

func _export_begin(export_features: PackedStringArray, _is_debug: bool, path: String, _flags: int) -> void:
	packer=null;mission=null;added=0;features=export_features
	if path.is_relative_path():path=ProjectSettings.globalize_path("res://").path_join(path)
	output=path.get_basename()+OUTPUT_SUFFIX
	if FileAccess.file_exists(output):DirAccess.remove_absolute(output)
	if not "web" in export_features:return
	staging=OS.get_cache_dir().path_join("aion-deferred-art-%d"%Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(staging)
	mission=PCKPacker.new()
	if mission.pck_start(path.get_basename()+".mission.pck")!=OK:
		push_error("Cannot write mission art pack");mission=null
	packer=PCKPacker.new()
	if packer.pck_start(output)!=OK:
		push_error("Deferred art pack could not be started: "+output);packer=null

func _export_file(path: String, _type: String, _features: PackedStringArray) -> void:
	var target:=mission if MissionArtPack.contains(path) else packer
	if target==null or (target==packer and not RunnerDeferredArt.deferred(path)):return
	var config:=ConfigFile.new()
	if config.load(path+".import")!=OK:
		push_error("Deferred art has no import file: "+path);return
	# Same remap file the exporter writes: only this platform's imports remain.
	for key in config.get_section_keys("remap"):
		if key=="path" or (key.begins_with("path.") and key.get_slice(".",1) in features):
			var imported:=str(config.get_value("remap",key))
			if target.add_file(imported,imported)!=OK:push_error("Deferred art import missing: "+imported);return
		elif key.begins_with("path."):config.erase_section_key("remap",key)
	for section in ["deps","params"]:
		if config.has_section(section):config.erase_section(section)
	var remap:=staging.path_join(path.get_file()+".import")
	if config.save(remap)!=OK or target.add_file(path+".import",remap)!=OK:
		push_error("Deferred art remap could not be packed: "+path);return
	if target==packer:added+=1
	skip()

func _export_end() -> void:
	if packer!=null:
		if added!=RunnerDeferredArt.PATHS.size():push_error("Deferred art pack holds %d of %d sheets"%[added,RunnerDeferredArt.PATHS.size()])
		if packer.flush()!=OK:push_error("Deferred art pack could not be written: "+output)
		packer=null
	if mission!=null:
		if mission.flush()!=OK:push_error("Could not finish mission art pack")
		mission=null
	if not staging.is_empty():
		for name in DirAccess.get_files_at(staging):DirAccess.remove_absolute(staging.path_join(name))
		DirAccess.remove_absolute(staging);staging=""
