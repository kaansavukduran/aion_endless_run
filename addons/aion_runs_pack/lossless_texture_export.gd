@tool
extends EditorExportPlugin
## Large illustrated pose sheets reuse many identical pixels. Use WebP's
## thorough lossless pass for release delivery; keep normal editor imports fast.
## The pack still contains stock Godot .ctex resources at their original paths.

const METHOD := "rendering/textures/webp_compression/compression_method"
const EFFORT := "rendering/textures/webp_compression/lossless_compression_factor"
const TEXTURE_HEADER := 56
const SHEETS := [
	"res://assets/m1-root-engine-body.png",
	"res://assets/m1-redraw-aion-low-canonical.png",
]
const FAMILIES := [
	"res://assets/cohesion/mini-bosses-",
	"res://assets/cohesion/heavy-machines-",
	"res://assets/cohesion/ground-",
]

func _get_name() -> String:
	return "AionWebLosslessSheets"

func _export_file(path: String, _type: String, features: PackedStringArray) -> void:
	if not "web" in features or not path.ends_with(".png") or not selected(path):return
	var config := ConfigFile.new()
	if config.load(path + ".import") != OK: return
	if int(config.get_value("params", "compress/mode", -1)) != 0: return
	var imported := str(config.get_value("remap", "path", ""))
	if not imported.ends_with(".ctex"): return
	var optimized := optimize_texture(FileAccess.get_file_as_bytes(imported))
	if optimized.is_empty(): return
	config.erase_section("deps")
	config.erase_section("params")
	add_file(imported, optimized, false)
	add_file(path + ".import", config.encode_to_text().to_utf8_buffer(), false)
	skip()

func selected(path: String) -> bool:
	if path in SHEETS: return true
	for prefix in FAMILIES:
		if path.begins_with(prefix): return true
	return false

static func optimize_texture(source: PackedByteArray) -> PackedByteArray:
	# GST2 v1, a single embedded WebP, no mip chain or trailing data.
	if source.size() < TEXTURE_HEADER or source.slice(0, 4).get_string_from_ascii() != "GST2":
		return PackedByteArray()
	if source.decode_u32(4) > 1 or source.decode_u32(36) != 2 or source.decode_u32(44) != 0:
		return PackedByteArray()
	if source.decode_u32(52) != source.size() - TEXTURE_HEADER: return PackedByteArray()
	var pixels := Image.new()
	if pixels.load_webp_from_buffer(source.slice(TEXTURE_HEADER)) != OK: return PackedByteArray()
	var old_method = ProjectSettings.get_setting(METHOD)
	var old_effort = ProjectSettings.get_setting(EFFORT)
	ProjectSettings.set_setting(METHOD, 6)
	ProjectSettings.set_setting(EFFORT, 100.0)
	var webp := pixels.save_webp_to_buffer(false)
	ProjectSettings.set_setting(METHOD, old_method)
	ProjectSettings.set_setting(EFFORT, old_effort)
	if webp.is_empty() or webp.size() >= source.size() - TEXTURE_HEADER: return PackedByteArray()
	var result := source.slice(0, TEXTURE_HEADER)
	result.encode_u32(52, webp.size())
	result.append_array(webp)
	return result
