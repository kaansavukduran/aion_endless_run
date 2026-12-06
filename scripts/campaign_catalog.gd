class_name CampaignCatalog
extends RefCounted
const DATA=preload("res://assets/CAMPAIGN-EXPANSION-PROVENANCE.json")
const COLOR_PASS=preload("res://assets/CAMPAIGN-COLOR-PASS.json")
const PAINT_BUDGET := 48 * 1024 * 1024
const KEEPERS_WALK=preload("res://assets/KEEPERS-WALK-PROVENANCE.json")
const ROW_SHEETS=preload("res://scripts/campaign_row_sheets.gd")
# Share isolated poses across retries and scene switches.
static var cache: Dictionary={}
static var painted: Dictionary={}
static var painted_bytes:=0
static var keeper_gifts: Texture2D
const KEEPER_GIFT_CELL := Vector2i(176,184)

## The exact same feet, face and pose-5 satchel origin register every gesture.
func gift_pose(row: int, beat: int) -> Dictionary:
	var key: String="keeper-gift:%s:%s" % [row, beat]
	if cache.has(key):return cache[key]
	if keeper_gifts==null:keeper_gifts=load("res://assets/cohesion/keeper-gifts.png")
	var spec: Dictionary=DATA.data.atlases["rescue-npcs"]
	var f: Dictionary=spec.frames[row][5]
	var b: Array=f.bounds
	var pixels:=Vector2i(int(b[2])-int(b[0])+4,int(b[3])-int(b[1])+4)
	var scale_factor: float=spec.scales[row]
	var slot:=AtlasTexture.new()
	slot.atlas=keeper_gifts
	slot.region=Rect2(Vector2i(beat,row)*KEEPER_GIFT_CELL,pixels)
	slot.filter_clip=true
	var start:=Vector2(b[0]-2,b[1]-2)-Vector2(f.origin[0],f.origin[1])
	cache[key]={"texture":slot,"offset":start*scale_factor,"size":Vector2(pixels)*scale_factor,
		"source_key":"keeper-gift","source_row":row,"source_frame":beat}
	return cache[key]


static func painted_pose(key: String,row: int,frame: int) -> Dictionary:
	var bank: Dictionary=COLOR_PASS.data.atlases[key]
	var span:=int(bank.rows_per_atlas)
	var index:=floori(float(row)/span)
	var family: Dictionary=bank.families[index]
	var path:=str(family.path)
	var texture: Texture2D
	var cells: Dictionary
	if painted.has(path):
		var resident: Dictionary=painted[path]
		texture=resident.texture
		cells=resident.cells
		painted.erase(path)
	else:
		var cost:=int(family.bytes)
		while not painted.is_empty() and painted_bytes+cost>PAINT_BUDGET:
			var oldest: String=painted.keys()[0]
			painted_bytes-=int(painted[oldest].bytes)
			painted.erase(oldest)
		texture=ResourceLoader.load("res://"+path,"Texture2D",ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
		painted_bytes+=cost
		cells={}
	painted[path]={"texture":texture,"cells":cells,"bytes":int(family.bytes)}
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

func pose(key: String,row: int,frame: int) -> Dictionary:
	if row>=0 and COLOR_PASS.data.atlases.has(key):return painted_pose(key,row,frame)
	var a: Dictionary=DATA.data.atlases[key]
	var walking:=key=="rescue-npcs" and frame>=6
	if walking:a=KEEPERS_WALK.data
	var source_frame: int=posmod(frame-6,6) if walking else clampi(frame,0,a.frames[row].size()-1)
	var id:=key+":"+str(row)+":"+str(frame)
	if cache.has(id):return cache[id]
	# A first freed keeper needs one exact six-cel row, not all eight identities.
	var source_row: Dictionary=ROW_SHEETS.entry("keepers-walk",row) if walking else {}
	var source_origin:=Vector2i(int(source_row.source_crop[0]),int(source_row.source_crop[1])) if walking else Vector2i.ZERO
	var sheet_image: Image=RunnerSourcePixels.sheet("res://"+str(source_row.path if walking else a.path))
	var f: Dictionary=a.frames[row][source_frame];var b: Array=f.bounds
	var result:=Image.create_empty(int(b[2])-int(b[0])+4,int(b[3])-int(b[1])+4,false,Image.FORMAT_RGBA8)
	for run in RunnerSourcePixels.runs(f):result.blit_rect(sheet_image,Rect2i(int(f.rect[0])+int(run[1])-source_origin.x,int(f.rect[1])+int(run[0])-source_origin.y,int(run[2]),1),Vector2i(int(run[1])-int(b[0])+2,int(run[0])-int(b[1])+2))
	var scale: float=a.scales[row]
	cache[id]={"texture":RunnerSourcePixels.render_texture(result),"offset":Vector2(float(b[0])-float(f.origin[0])-2.,float(b[1])-float(f.origin[1])-2.)*scale,"size":result.get_size()*scale,"source_key":key,"source_row":row,"source_frame":frame}
	return cache[id]
