class_name RunnerSourcePixels
extends RefCounted
# Sprite banks copy registered silhouette runs out of whole source sheets.
# Texture2D.get_image() on the Web/mobile GL Compatibility renderer uploads the
# sheet to the GPU and then reads it back with glReadPixels (a synchronous GPU
# stall). The lossless import already stores the exact pixels inside the .ctex,
# so decode those bytes directly. Any other storage falls back to get_image().

const DATA_FORMAT_PNG := 1
const DATA_FORMAT_WEBP := 2
const MIN_SPRITE_EDGE := 128
const SOURCE_GRIDS = preload("res://assets/SOURCE-PIXEL-GRIDS.json")

## Keep animation, UVs and attachment points in the authored coordinate space.
## Each logical pixel is represented by a whole texel block on the render
## texture, even when the two axes require different integer factors.
static func render_texture(pixels: Image) -> ImageTexture:
	var logical := pixels.get_size()
	var raster := Vector2i(
		logical.x * maxi(1, ceili(float(MIN_SPRITE_EDGE) / logical.x)),
		logical.y * maxi(1, ceili(float(MIN_SPRITE_EDGE) / logical.y)))
	if raster == logical: return ImageTexture.create_from_image(pixels)
	var expanded := pixels.duplicate()
	expanded.resize(raster.x, raster.y, Image.INTERPOLATE_NEAREST)
	var texture := ImageTexture.create_from_image(expanded)
	texture.set_size_override(logical)
	return texture

## Compositors that cut muzzle, weapon or vehicle parts still work in the
## authored pixel coordinates, independently of the render texture storage.
static func logical_image(texture: Texture2D) -> Image:
	var pixels := texture.get_image()
	var logical := Vector2i(texture.get_size())
	if pixels.get_size() != logical:
		pixels=pixels.duplicate()
		pixels.resize(logical.x, logical.y, Image.INTERPOLATE_NEAREST)
	return pixels

const RENDER_CELL_LIMIT := 160
static var render_cells: Dictionary = {}

## Used for small fixed cells in atlases that are otherwise drawn directly.
## Draw cropped pieces (like a shortened beam end) from their complete cel.
static func render_cell(path: String, region: Rect2i) -> ImageTexture:
	var key := "%s:%s" % [path, region]
	if not render_cells.has(key):
		if render_cells.size() >= RENDER_CELL_LIMIT:
			render_cells.erase(render_cells.keys()[0])
		render_cells[key] = render_texture(sheet(path).get_region(region))
	return render_cells[key]

static func image(path: String) -> Image:
	if not RunnerDeferredArt.note_read(path):
		return Image.create_empty(1,1,false,Image.FORMAT_RGBA8)
	var pixels := decode(path)
	if pixels == null:
		var texture: Texture2D = load(path)
		pixels=texture.get_image()
	var grid: Array=SOURCE_GRIDS.data.get(path.trim_prefix("res://assets/"),[])
	if not grid.is_empty() and pixels.get_size()!=Vector2i(int(grid[0]),int(grid[1])):
		pixels.resize(int(grid[0]),int(grid[1]),Image.INTERPOLATE_NEAREST)
	return pixels

static func decode(path: String) -> Image:
	var import_file := ConfigFile.new()
	if import_file.load(path + ".import") != OK: return null
	var remap := str(import_file.get_value("remap", "path", ""))
	if not remap.ends_with(".ctex"): return null
	var file := FileAccess.open(remap, FileAccess.READ)
	if file == null: return null
	if file.get_buffer(4).get_string_from_ascii() != "GST2" or file.get_32() > 1: return null
	file.seek(36)
	var data_format := file.get_32()
	file.get_16(); file.get_16()
	var mipmaps := file.get_32()
	var format := file.get_32()
	if mipmaps != 0 or data_format not in [DATA_FORMAT_PNG, DATA_FORMAT_WEBP]: return null
	var size := file.get_32()
	var bytes := file.get_buffer(size)
	if bytes.size() != size: return null
	var result := Image.new()
	var error := result.load_webp_from_buffer(bytes) if data_format == DATA_FORMAT_WEBP else result.load_png_from_buffer(bytes)
	if error != OK or result.is_empty() or result.is_compressed(): return null
	if result.get_format() != format: result.convert(format)
	return result

## Shared, bounded cache of decoded RGBA8 source sheets. Banks copy frame runs
## out of a sheet only when a frame is first needed, so they no longer keep
## their own full-sheet copies: one decode per sheet, bounded by decoded bytes
## (SHEET_BUDGET, the old 12 full sheets) and a count ceiling (SHEET_LIMIT).
## Small row strips (~0.6 MB) no longer cost a full 6 MB sheet's slot. The
## least recently used sheet is released and decoded again later.
## Sheets are read-only for every caller.
const SHEET_BUDGET := 72*1024*1024
const SHEET_LIMIT := 32
static var sheets: Dictionary = {}
static var recent: Array[String] = []
static var section_paths: Dictionary = {}
static var current_section := ""
static var decodes := 0

static func sheet(path: String) -> Image:
	if sheets.has(path):
		recent.erase(path);recent.append(path)
	elif not RunnerDeferredArt.note_read(path):
		# Never cache the placeholder: the real sheet is used once mounted.
		return Image.create_empty(1,1,false,Image.FORMAT_RGBA8)
	else:
		var decoded := image(path)
		if decoded.is_compressed():decoded.decompress()
		decoded.convert(Image.FORMAT_RGBA8)
		sheets[path]=decoded;recent.append(path);decodes+=1
		while recent.size()>1 and (recent.size()>SHEET_LIMIT or resident_bytes()>SHEET_BUDGET):sheets.erase(recent.pop_front())
	if current_section!="":
		if not section_paths.has(current_section):section_paths[current_section]={}
		section_paths[current_section][path]=true
	return sheets[path]

const SECTION_SHEETS := "res://assets/SECTION-SHEETS.json"
static var known_sections: Dictionary = {}

## Hero art is drawn every frame, so it stays resident without warm-up.
static func hero_sheet(path: String) -> bool:
	var file: String=path.get_file()
	return path.begins_with("res://assets/costumes/") or file.begins_with("m1-redraw-") or file.begins_with("m1-body-") or file.begins_with("m1-actions-") or file in ["polish-aion.png","polish-sheep.png"]

## Called while a section loads behind the travel fade: decode the world sheets
## the section is known to draw (generated list) plus any it used earlier in
## this session, so the first appearance of an enemy or prop does not hitch.
static func enter_section(id: String) -> void:
	current_section=id
	# Hero paint has already been composited into the prewarmed pose textures.
	# Release those temporary decoding buffers before reserving scenery memory.
	for path in recent.duplicate():
		if path.begins_with("res://assets/costumes/"):
			sheets.erase(path)
			recent.erase(path)
	if known_sections.is_empty() and ResourceLoader.exists(SECTION_SHEETS):
		var data=load(SECTION_SHEETS).data
		if data is Dictionary and data.get("sections") is Dictionary:known_sections=data.sections
	# Sheets seen here earlier in the session come first and the generated list
	# last, so when the budget is short the generated list is what stays warm.
	# Hero sheets are excluded: the hero keeps them resident by drawing them.
	var known: Array=[]
	for path in known_sections.get(id,[]):
		if ResourceLoader.exists(str(path)):known.append(str(path))
	var warm: Array=[]
	for path in section_paths.get(id,{}):
		if not path in known and not hero_sheet(path):warm.append(path)
	warm.append_array(known)
	# Resident hero sheets are touched first so the warm-up evicts world sheets
	# from earlier sections instead, and their size is reserved in the budget.
	var bytes:=0
	for path in recent.duplicate():
		if hero_sheet(path):recent.erase(path);recent.append(path);bytes+=sheet_bytes(path)
	# Warm only what fits: the last entries within the byte budget.
	var keep: Array=[]
	for i in range(warm.size()-1,-1,-1):
		bytes+=sheet_bytes(str(warm[i]))
		if keep.size()>=SHEET_LIMIT or (bytes>SHEET_BUDGET and not keep.is_empty()):break
		keep.push_front(warm[i])
	for path in keep:sheet(path)

## Decoded RGBA8 size from the source dimensions, without decoding.
static func sheet_bytes(path: String) -> int:
	if sheets.has(path):return (sheets[path] as Image).get_data_size()
	var grid: Array=SOURCE_GRIDS.data.get(path.trim_prefix("res://assets/"),[])
	if not grid.is_empty():return int(grid[0])*int(grid[1])*4
	var import_file := ConfigFile.new()
	if import_file.load(path + ".import") == OK:
		var file := FileAccess.open(str(import_file.get_value("remap", "path", "")), FileAccess.READ)
		if file != null and file.get_buffer(4).get_string_from_ascii() == "GST2":
			file.get_32()
			return file.get_32()*file.get_32()*4
	return 6*1024*1024

static func resident_bytes() -> int:
	var total:=0
	for decoded in sheets.values():total+=decoded.get_data_size()
	return total

## Silhouette runs. In the source tree every frame stores its runs as a JSON
## list of [y, x, length] triples (the registered, reviewable form). Exported
## builds store them packed: the export plugin (addons/aion_runs_pack) moves
## every list into one little-endian uint16 blob per JSON file and leaves a
## short "FILE.json:offset:count" reference, so startup parses ~9x less JSON.
## Banks call runs() at the moment a frame is first cut, in either form.
const RUNS_DIR := "res://assets/"
const RUNS_SUFFIX := ".runs"
const RUNS_COMPRESSED_SUFFIX := ".runs.zst"
static var run_blobs: Dictionary = {}

## The web download carries compressed silhouette coordinates. Decode each table
## once, before cutting its first pose. Storing each coordinate in its own
## column improves compression while still allowing direct 16-bit reads.
static func columnar_run_table(raw: PackedByteArray) -> PackedByteArray:
	var columns := PackedByteArray()
	columns.resize(raw.size())
	@warning_ignore("integer_division")
	var span := raw.size() / 3
	var index := 0
	for pos in range(0, raw.size(), 6):
		columns.encode_u16(index, raw.decode_u16(pos))
		columns.encode_u16(span + index, raw.decode_u16(pos + 2))
		columns.encode_u16(2 * span + index, raw.decode_u16(pos + 4))
		index += 2
	return columns


static func compress_run_table(raw: PackedByteArray) -> PackedByteArray:
	var data := PackedByteArray()
	data.resize(4)
	data.encode_u32(0, raw.size())
	data.append_array(columnar_run_table(raw).compress(FileAccess.COMPRESSION_ZSTD))
	return data

static func expand_run_table(data: PackedByteArray) -> PackedByteArray:
	if data.size() <= 4:return PackedByteArray()
	return data.slice(4).decompress(data.decode_u32(0), FileAccess.COMPRESSION_ZSTD)

static func load_run_table(file: String) -> PackedByteArray:
	var compressed := RUNS_DIR + file + RUNS_COMPRESSED_SUFFIX
	if FileAccess.file_exists(compressed):
		return expand_run_table(FileAccess.get_file_as_bytes(compressed))
	return columnar_run_table(FileAccess.get_file_as_bytes(RUNS_DIR + file + RUNS_SUFFIX))

static func runs(frame: Dictionary) -> Array:
	var value=frame.runs
	if value is Array:return value
	var parts: PackedStringArray=str(value).split(":")
	var file: String=parts[0]
	if not run_blobs.has(file):run_blobs[file]=load_run_table(file)
	var blob: PackedByteArray=run_blobs[file]
	var at:=int(parts[1])
	var count:=int(parts[2])
	if at<0 or count<0 or at+count*6>blob.size():return []
	var result: Array=[];result.resize(count)
	@warning_ignore("integer_division")
	var span := blob.size() / 3
	@warning_ignore("integer_division")
	var index := at / 3
	for i in count:
		result[i]=[blob.decode_u16(index),blob.decode_u16(span+index),blob.decode_u16(2*span+index)]
		index+=2
	return result

## Export-time packing shared by the export plugin and the exactness test.
## Works on the source text: each "runs" list is cut out and replaced by its
## reference, every other byte of the file is kept exactly as registered.
## Returns {"text": shipped JSON text, "blob": PackedByteArray}.
static func pack_runs(text: String, file: String) -> Dictionary:
	var blob:=PackedByteArray();var parts:=PackedStringArray();var from:=0
	while true:
		var key:=text.find("\"runs\"",from)
		if key<0:break
		var open:=key+6
		while open<text.length() and text[open] in [" ",":","\n","\r","\t"]:open+=1
		if open>=text.length() or text[open]!="[":
			parts.append(text.substr(from,open-from));from=open;continue
		var depth:=0;var close:=open
		while close<text.length():
			var c:=text[close]
			if c=="[":depth+=1
			elif c=="]":
				depth-=1
				if depth==0:break
			close+=1
		var list=JSON.parse_string(text.substr(open,close-open+1))
		var at:=blob.size();blob.resize(at+list.size()*6)
		for i in list.size():
			for j in 3:blob.encode_u16(at+i*6+j*2,int(list[i][j]))
		parts.append(text.substr(from,open-from));parts.append("\"%s:%d:%d\""%[file,at,list.size()])
		from=close+1
	parts.append(text.substr(from))
	return {"text":"".join(parts),"blob":blob}
