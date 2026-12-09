class_name ForgeItemBank
extends RefCounted
const DATA=preload("res://assets/FORGE-ITEMS-PROVENANCE.json")
const SUPPLY_CELLS := {"heal":0,"repair":1,"shield":2}
const SUPPLY_LABELS := {"heal":"bomb_single","repair":"bomb_pair","shield":"power_cell"}
const COLOR_PASS=preload("res://assets/CAMPAIGN-COLOR-PASS.json")
const PICKUP_SHEET=preload("res://assets/cohesion/pickups.png")
static var cache: Dictionary={}

func pose(kind: String) -> Dictionary:
	if cache.has(kind):return cache[kind]
	if kind in ["rocket","pistol_ammo"]:
		cache[kind]=CampaignRocketArt.pickup(kind)
		return cache[kind]
	assert(COLOR_PASS.data.pickups.has(kind),"Unknown actual item: "+kind)
	var pose_data: Dictionary=COLOR_PASS.data.pickups[kind]
	var cell: Array=pose_data.cell
	var size:=Vector2(pose_data.display[0],pose_data.display[1])
	var pixels: Vector2i=Vector2i((size*2.).round())
	var origin:=Vector2i(int(cell[0]),int(cell[1]))+(Vector2i(128,128)-pixels)/2
	var source:=RunnerSourcePixels.sheet(PICKUP_SHEET.resource_path)
	var texture:=RunnerSourcePixels.render_texture(source.get_region(Rect2i(origin,pixels)))
	var source_key: String="campaign-field-supplies" if SUPPLY_CELLS.has(kind) else "forge-items"
	cache[kind]={"texture":texture,"offset":-size*.5,"size":size,"source_key":source_key,"kind":kind}
	return cache[kind]

# Held weapons still use calibrated masks and sockets on the original grid.
func held_weapon_pixels(kind: String) -> Image:
	var f: Dictionary=DATA.data.frames[kind]
	var b: Array=f.bounds
	var source:=RunnerSourcePixels.sheet("res://assets/forge-items.png")
	var isolated:=Image.create_empty(int(b[2]-b[0])+4,int(b[3]-b[1])+4,false,Image.FORMAT_RGBA8)
	for run in RunnerSourcePixels.runs(f):
		var region:=Rect2i(int(f.rect[0]+run[1]),int(f.rect[1]+run[0]),int(run[2]),1)
		isolated.blit_rect(source,region,Vector2i(int(run[1]-b[0])+2,int(run[0]-b[1])+2))
	return isolated
