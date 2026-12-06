@tool
extends EditorPlugin

var exporter: EditorExportPlugin
var deferred_art: EditorExportPlugin
var web_textures: EditorExportPlugin

func _enter_tree() -> void:
	exporter=preload("res://addons/aion_runs_pack/export_plugin.gd").new()
	add_export_plugin(exporter)
	deferred_art=preload("res://addons/aion_runs_pack/deferred_art_export.gd").new()
	add_export_plugin(deferred_art)
	web_textures = preload("res://addons/aion_runs_pack/lossless_texture_export.gd").new()
	add_export_plugin(web_textures)

func _exit_tree() -> void:
	remove_export_plugin(exporter);exporter=null
	remove_export_plugin(deferred_art);deferred_art=null
	remove_export_plugin(web_textures)
	web_textures = null
