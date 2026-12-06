## Source sheets decoded from the pack must equal the engine's own texture image.
extends SceneTree
var checks:=0
var failures:=0
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: "+label)
func _initialize() -> void:call_deferred("run")

func png_sources(directory: String) -> Array[String]:
	var paths: Array[String]=[]
	for name in DirAccess.get_files_at(directory):
		if name.ends_with(".png"):paths.append(directory.path_join(name))
	for name in DirAccess.get_directories_at(directory):
		paths.append_array(png_sources(directory.path_join(name)))
	return paths

func check_render_resolution() -> void:
	for logical in [Vector2i(1,9),Vector2i(32,32),Vector2i(125,67),Vector2i(168,114),Vector2i(256,256)]:
		var pixels:=Image.create_empty(logical.x,logical.y,false,Image.FORMAT_RGBA8)
		for x in logical.x:pixels.set_pixel(x,0,Color8(x % 255,140,30,255))
		pixels.set_pixelv(logical-Vector2i.ONE,Color.DEEP_PINK)
		var texture:=RunnerSourcePixels.render_texture(pixels)
		var physical:=texture.get_image().get_size()
		check(physical.x>=128 and physical.y>=128,"Physical sprite storage meets the 128 px minimum: "+str(logical))
		check(texture.get_size()==Vector2(logical),"World geometry sees the authored dimensions: "+str(logical))
		check(RunnerSourcePixels.logical_image(texture).get_data()==pixels.get_data(),"Logical pixels round-trip exactly: "+str(logical))
		check(texture.get_image().get_size()==physical,"Pixel inspection never changes physical render storage")
		if logical.x>=128 and logical.y>=128:
			check(physical==logical,"Conforming art keeps its exact source density")
	var cell: Array=ForgeItemBank.COLOR_PASS.data.pickups.repair.cell
	var region:=Rect2i(int(cell[0]),int(cell[1]),int(cell[2]),int(cell[3]))
	var path:=ForgeItemBank.PICKUP_SHEET.resource_path
	var cel:=RunnerSourcePixels.render_cell(path,region)
	check(cel.get_image().get_size()==Vector2i(128,128),"Atlas cuts are measured by cel instead of sheet size")
	check(cel==RunnerSourcePixels.render_cell(path,region),"Repeated draws reuse their populated cel")
	check(RunnerSourcePixels.logical_image(cel).get_data()==RunnerSourcePixels.sheet(path).get_region(region).get_data(),"The full supply cel preserves its original color, gutter and silhouette")

func check_release_texture() -> void:
	var texture_export = preload("res://addons/aion_runs_pack/lossless_texture_export.gd")
	var path := "res://assets/cohesion/heavy-machines-0.png"
	var config := ConfigFile.new()
	check(config.load(path + ".import") == OK, "Heavy-machine import available for lossless packaging")
	var original := FileAccess.get_file_as_bytes(config.get_value("remap", "path"))
	var method = ProjectSettings.get_setting(texture_export.METHOD)
	var effort = ProjectSettings.get_setting(texture_export.EFFORT)
	var optimized: PackedByteArray = texture_export.optimize_texture(original)
	check(not optimized.is_empty() and optimized.size() < original.size(), "Repeated poses occupy fewer release bytes")
	if not optimized.is_empty():
		var decoded := Image.new()
		check(decoded.load_webp_from_buffer(optimized.slice(56)) == OK, "Optimized payload decodes as regular WebP")
		check(decoded.get_data() == RunnerSourcePixels.decode(path).get_data(), "Packed pose colors and alpha are bit-exact")
		check(optimized.slice(0, 52) == original.slice(0, 52), "Native dimensions and import flags are untouched")
	check(ProjectSettings.get_setting(texture_export.METHOD) == method and ProjectSettings.get_setting(texture_export.EFFORT) == effort, "An export restores the editor's encoding settings")
	check(texture_export.optimize_texture(original.slice(0, 32)).is_empty(), "Unknown imports retain their original resources")

func run() -> void:
	var count:=0
	for path in png_sources("res://assets"):
		var name:=path.trim_prefix("res://assets/")
		var decoded:=RunnerSourcePixels.decode(path)
		check(decoded!=null,"Lossless pack bytes decode without a GPU texture: "+name)
		if decoded==null:continue
		var texture: Texture2D=load(path)
		var reference:=texture.get_image()
		if reference.is_compressed():reference.decompress()
		check(decoded.get_format()==Image.FORMAT_RGBA8,"Imported image preserves four 8-bit channels: "+name)
		check(decoded.get_width()>=128 and decoded.get_height()>=128,"Imported PNG has at least 128 px on both edges: "+name)
		check(decoded.get_size()==reference.get_size(),"Decoded size equals the imported texture: "+name)
		check(decoded.get_format()==reference.get_format(),"Decoded format equals the imported texture: "+name)
		var a:=decoded.duplicate();a.convert(Image.FORMAT_RGBA8)
		var b:=reference.duplicate();b.convert(Image.FORMAT_RGBA8)
		check(a.get_data()==b.get_data(),"Every decoded RGBA byte equals the engine texture image: "+name)
		count+=1
	check(count>=90,"All project sheets were compared")
	check(RunnerSourcePixels.decode("res://assets/missing-sheet.png")==null,"A missing import falls back instead of failing")
	var fallback:=RunnerSourcePixels.image("res://assets/icon.svg")
	check(fallback!=null and not fallback.is_empty(),"The project icon also yields its exact image")
	check(fallback!=null and fallback.get_format()==Image.FORMAT_RGBA8,"The vector icon rasterizes into RGBA8")
	var tile:=RunnerTerrainView.new().make_tile(0,0)
	check(tile.get_format()==Image.FORMAT_RGBA8,"Procedural terrain tiles retain four 8-bit channels")
	check_render_resolution()
	check_release_texture()
	print("RESULT: %d source pixel checks, %d failures"%[checks,failures]);quit(1 if failures else 0)
