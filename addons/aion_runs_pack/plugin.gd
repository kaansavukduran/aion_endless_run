@tool
extends EditorPlugin

var exporter: EditorExportPlugin
var deferred_art: EditorExportPlugin

func _enter_tree() -> void:
	exporter=preload("res://addons/aion_runs_pack/export_plugin.gd").new()
	add_export_plugin(exporter)
	deferred_art=preload("res://addons/aion_runs_pack/deferred_art_export.gd").new()
	add_export_plugin(deferred_art)

func _exit_tree() -> void:
	remove_export_plugin(exporter);exporter=null
	remove_export_plugin(deferred_art);deferred_art=null
