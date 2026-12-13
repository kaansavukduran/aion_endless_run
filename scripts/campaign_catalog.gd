class_name CampaignCatalog
extends RefCounted
const DATA=preload("res://assets/CAMPAIGN-EXPANSION-PROVENANCE.json")
const COLOR_PASS=preload("res://assets/CAMPAIGN-COLOR-PASS.json")
const PAINT_BUDGET := 48 * 1024 * 1024
const KEEPER_GAITS = preload("res://assets/KEEPER-GAITS.json")
const WALK_START := 6
const GAIT_LENGTH := 12
static var keeper_strips: Dictionary = {}
# Share isolated poses across retries and scene switches.
static var cache: Dictionary={}
static var painted: Dictionary={}
static var painted_bytes:=0
const INTERACTIONS = preload("res://assets/KEEPER-INTERACTIONS.json")

func interaction_pose(row: int, index: int) -> Dictionary:
	var variant: Dictionary = INTERACTIONS.data[row]
	var key := Vector2i(row, 0)
	if not keeper_strips.has(key):
		keeper_strips[key] = {"atlas": load("res://" + str(variant.path)), "poses": {}}
	var resident: Dictionary = keeper_strips[key]
	var poses: Dictionary = resident.poses
	if not poses.has(index):
		var frame: Dictionary = variant.poses[index]
		var rect: Array = frame.rect
		var slot := AtlasTexture.new()
		slot.atlas = resident.atlas
		slot.region = Rect2(rect[0], rect[1], rect[2], rect[3])
		slot.filter_clip = true
		poses[index] = {"texture": slot, "offset": Vector2(frame.offset[0], frame.offset[1]),
			"size": slot.region.size * float(variant.scale), "source_row": row,
			"source_key": "keeper-gift" if index >= WALK_START else "rescue-npcs",
			"source_frame": index - WALK_START if index >= WALK_START else index}
	return poses[index]

func gift_pose(row: int, beat: int) -> Dictionary:
	return interaction_pose(row, WALK_START + beat)


static func painted_pose(key: String,row: int,frame: int) -> Dictionary:
	var bank: Dictionary=COLOR_PASS.data.atlases[key]
	var span:=int(bank.rows_per_atlas)
	var index:=floori(float(row)/span)
	var family: Dictionary=bank.families[index]
	var path:=str(family.path)
	var frame_id:=Engine.get_process_frames()
	var texture: Texture2D
	var cells: Dictionary
	if painted.has(path):
		var resident: Dictionary=painted[path]
		texture=resident.texture
		cells=resident.cells
		painted.erase(path)
	else:
		texture=ResourceLoader.load("res://"+path,"Texture2D") as Texture2D
		painted_bytes+=int(family.bytes)
		cells={}
	painted[path]={"texture":texture,"cells":cells,"bytes":int(family.bytes),"last_draw":frame_id}
	# Draw commands retain RIDs, not resources. Keep every atlas submitted this
	# frame alive until it is rendered, even if the visible set exceeds the LRU.
	if painted_bytes>PAINT_BUDGET:
		for oldest in painted.keys():
			if painted_bytes<=PAINT_BUDGET or painted[oldest].last_draw>=frame_id-1:break
			painted_bytes-=int(painted[oldest].bytes)
			painted.erase(oldest)
	var strip: Array=family.cells[row%span]
	var source_frame:=clampi(frame,0,strip.size()-1)
	var id:=Vector2i(row%span,source_frame)
	if cells.has(id):return cells[id]
	var r: Array=strip[source_frame]
	var slot:=AtlasTexture.new()
	slot.atlas=texture
	slot.region=Rect2(r[0],r[1],r[2],r[3])
	slot.filter_clip=true
	var offset: Array=family.offset
	var display: Array=family.display
	cells[id]={"texture":slot,"offset":Vector2(offset[0],offset[1]),"size":Vector2(display[0],display[1]),
		"source_key":key,"source_row":row,"source_frame":source_frame}
	return cells[id]

## A slice borrows its identity's GPU texture. No CPU crop or pixel transfer
## occurs when movement advances; inactive sections release their gait strips.
static func keep_gait_rows(variants: Dictionary) -> void:
	for key: Vector2i in keeper_strips.keys():
		if not variants.has(key.x):
			keeper_strips.erase(key)

static func keeper_gait_pose(row: int, frame: int) -> Dictionary:
	var local_frame := clampi(frame - WALK_START, 0, GAIT_LENGTH - 1)
	var key := Vector2i(row, WALK_START)
	var variant: Dictionary = KEEPER_GAITS.data.variants[row]
	var clip: Dictionary = variant.walk
	if not keeper_strips.has(key):
		var atlas := load("res://" + str(clip.path)) as Texture2D
		keeper_strips[key] = {"atlas": atlas, "poses": {}}
	var resident: Dictionary = keeper_strips[key]
	var poses: Dictionary = resident.poses
	if poses.has(local_frame):
		return poses[local_frame]

	var b: Array = clip.frames[local_frame].bounds
	var crop := Rect2i(int(b[0]), int(b[1]), int(b[2])-int(b[0]), int(b[3])-int(b[1])).grow(2)
	var cell := int(KEEPER_GAITS.data.cell)
	var columns := int(KEEPER_GAITS.data.columns)
	var origin: Array = KEEPER_GAITS.data.origin
	var pivot := Vector2i(int(origin[0]), int(origin[1])) - crop.position
	var tile := Vector2i(local_frame % columns, floori(float(local_frame) / columns)) * cell
	var slot := AtlasTexture.new()
	slot.atlas = resident.atlas
	slot.region = Rect2(tile + crop.position, crop.size)
	slot.filter_clip = true
	var scale_factor := float(variant.scale)
	poses[local_frame] = {"texture": slot, "offset": -Vector2(pivot) * scale_factor,
		"size": Vector2(crop.size) * scale_factor, "source_key": "rescue-npcs",
		"source_row": row, "source_frame": WALK_START + local_frame, "gait": "walk",
		"gait_frame": local_frame, "body_anchor": pivot, "source_cell": Rect2i(tile, Vector2i(cell,cell)),
		"foot_lift": int(origin[1]) - int(b[3])}
	return poses[local_frame]

func pose(key: String,row: int,frame: int) -> Dictionary:
	if row>=0 and COLOR_PASS.data.atlases.has(key):return painted_pose(key,row,frame)
	if key=="rescue-npcs":
		return keeper_gait_pose(row,frame) if frame>=WALK_START else interaction_pose(row,frame)
	var a: Dictionary=DATA.data.atlases[key]
	var source_frame: int=clampi(frame,0,a.frames[row].size()-1)
	var id:=key+":"+str(row)+":"+str(frame)
	if cache.has(id):return cache[id]
	var sheet_image: Image=RunnerSourcePixels.sheet("res://"+str(a.path))
	var f: Dictionary=a.frames[row][source_frame];var b: Array=f.bounds
	var result:=Image.create_empty(int(b[2])-int(b[0])+4,int(b[3])-int(b[1])+4,false,Image.FORMAT_RGBA8)
	for run in RunnerSourcePixels.runs(f):result.blit_rect(sheet_image,Rect2i(int(f.rect[0])+int(run[1]),int(f.rect[1])+int(run[0]),int(run[2]),1),Vector2i(int(run[1])-int(b[0])+2,int(run[0])-int(b[1])+2))
	var scale: float=a.scales[row]
	cache[id]={"texture":RunnerSourcePixels.render_texture(result),"offset":Vector2(float(b[0])-float(f.origin[0])-2.,float(b[1])-float(f.origin[1])-2.)*scale,"size":result.get_size()*scale,"source_key":key,"source_row":row,"source_frame":frame}
	return cache[id]
