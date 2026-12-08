class_name RunnerTerrainView
extends RefCounted

## Authored pixel materials, cached once per tile. No gameplay RNG, height offsets,
## texture stretching. Arcade floor heights come from the shared terrain query.
## One source pixel = two world pixels.
const TILE_SIZE := Vector2i(1024, 96)
const PIXEL := 2
const VARIANTS := 1
enum GroundMaterial { SHORE = 6, QUAY, SERVICE, GARDEN, CANAL, ROOTS, RELAY, ARENA }
const CAMPAIGN_MATERIALS := {
	"shore":GroundMaterial.SHORE,"quay":GroundMaterial.QUAY,"fork_one":GroundMaterial.QUAY,
	"causeway":GroundMaterial.SERVICE,"canopy":GroundMaterial.GARDEN,"terrace":GroundMaterial.GARDEN,
	"fork_two":GroundMaterial.GARDEN,"water":GroundMaterial.CANAL,"roots":GroundMaterial.ROOTS,
	"relay":GroundMaterial.RELAY,"arena":GroundMaterial.ARENA,
}
const PALETTES := [
	["e1b185", "c49472", "926750", "745042", "654539", "4c3535", "392b32", "ab7b59", "775347"],
	["e6f5f4", "b9d5df", "6f9cab", "497080", "3b596d", "2d4358", "243448", "6b8797", "3c5e75"],
	["a3b972", "788f55", "4e6750", "43594b", "35473f", "2d3c36", "25302f", "66725d", "3e5149"],
	["c2b3aa", "938b89", "635f6d", "514956", "443c49", "37303d", "2d2735", "81747e", "4d4353"],
	["adc77d", "7c995d", "536a46", "5b5141", "4b4238", "3a3432", "292a2d", "786e55", "4c4b3f"],
	["d6a084", "9c7166", "634c54", "57414b", "473540", "392e3a", "2c2733", "83646b", "4a3b49"],
	["a7b987", "788b65", "515f52", "494d44", "3b413f", "313638", "272a2d", "718177", "596963"],
	["d2ae80", "977c58", "675344", "53483c", "443c36", "373235", "2a2b2e", "9b7f60", "6f5d4b"],
	["a5ad9a", "7d877a", "586c68", "444b50", "3a4146", "323840", "292e34", "c0946b", "65574e"],
	["b3c386", "85915e", "566a52", "51483d", "423d35", "343234", "29292d", "958160", "645345"],
	["a0bcb0", "698f8c", "467274", "3d5359", "35484e", "2c3d43", "253438", "6b9291", "46676b"],
	["acaa8b", "79765d", "5e5353", "4e4248", "403640", "352e38", "2a2830", "83685f", "654c56"],
	["cab08e", "8f807b", "655967", "514955", "423b49", "36323d", "282930", "936e58", "6a5559"],
	["b1a088", "8b7b64", "63574d", "494144", "3b373e", "333039", "29282e", "92715c", "624e52"],
]
var textures: Dictionary = {}
var banks: Dictionary = {}

const FIELD_ROWS := ["shore","quay","service","garden","canal","roots","relay","arena"]
const FIELD_SPAN := 704.
const FIELD_DEPTH := 128.
## Width of one cached floor chunk in world units; a multiple of the 4-unit strip.
const RUN_CHUNK := 256.
var _run_cache := {}
var _run_key: Array = []
var field_surfaces: Dictionary={}

## A junction may show the main floor, wet channel and drained tunnel together.
## Each material contains two original illustrations joined along painted seams.
func field_piece(kind: int, bank: bool) -> AtlasTexture:
	if not field_surfaces.has(kind):
		var filename: String="res://assets/cohesion/ground-%s.png"%FIELD_ROWS[kind-GroundMaterial.SHORE]
		var sheet: Texture2D=load(filename)
		var surfaces: Array[AtlasTexture]=[]
		for region: Rect2 in [Rect2(0,0,1408,256),Rect2(0,256,1408,128)]:
			var slot:=AtlasTexture.new()
			slot.atlas=sheet
			slot.region=region
			slot.filter_clip=true
			surfaces.append(slot)
		if field_surfaces.size()>=3:field_surfaces.erase(field_surfaces.keys()[0])
		field_surfaces[kind]=surfaces
	return field_surfaces[kind][1 if bank else 0]

func campaign_material(section: String, fallback: int) -> int:
	return CAMPAIGN_MATERIALS.get(section,fallback)

## Parsed palettes, shared by every caller; treat the returned array as read-only.
static var _palettes := {}

func palette(kind: int) -> Array[Color]:
	var index := posmod(kind, PALETTES.size())
	var cached = _palettes.get(index)
	if cached != null: return cached
	var colors: Array[Color] = []
	for hex in PALETTES[index]: colors.append(Color(hex))
	_palettes[index] = colors
	return colors

func patch(image: Image, x: int, y: int, width: int, height: int, color: Color) -> void:
	# Wrap details too, so stones/roots that cross a tile edge are not cut off.
	for offset in [-TILE_SIZE.x, 0, TILE_SIZE.x]:
		var area := Rect2i(x + offset, y, width, height).intersection(Rect2i(Vector2i.ZERO, TILE_SIZE))
		if area.has_area(): image.fill_rect(area, color)

func stroke(image: Image, from: Vector2i, to: Vector2i, color: Color) -> void:
	var delta := to - from
	var steps: int = maxi(absi(delta.x), absi(delta.y))
	for i in steps + 1:
		var point := Vector2(from).lerp(Vector2(to), float(i) / maxi(1, steps)).round()
		patch(image, int(point.x), int(point.y), 1, 1, color)

func stone(image: Image, x: int, y: int, width: int, height: int, colors: Array[Color], light: bool = true) -> void:
	# Bright upper-left edges, dark recessed joints and a separate lower plane.
	var seam := colors[5].darkened(.08)
	var face := colors[8]
	var illuminated := colors[7].lerp(colors[2],.35)
	patch(image,x+2,y+1,width-2,height,seam)
	patch(image,x+2,y,width-4,1,illuminated if light else face)
	patch(image,x+1,y+1,width-2,1,colors[7])
	patch(image,x,y+2,width-1,height-3,face)
	patch(image,x+1,y+2,width >> 1,height-3,colors[7])
	patch(image,x+2,y+height-2,width-4,1,seam)
	if width>9:
		patch(image,x+width-3,y+2,1,height-3,colors[4])
		patch(image,x+3,y+3,3,1,illuminated if light else face)

func path_edge(image: Image, kind: int, variant: int, c: Array[Color]) -> void:
	var leafy := kind in [2,4,GroundMaterial.GARDEN]
	for cluster in 43:
		var x := cluster*24+posmod(cluster*17+variant*13,19)
		var width := 5+posmod(cluster*11,12)
		var canopy := c[0].lerp(c[1],.39)
		patch(image,x,1,width,1,canopy)
		patch(image,x+1,2,width-2,1,c[1].lerp(c[0],.17))
		patch(image,x+2,4,width-4,1,c[2].darkened(.08))
		if leafy:
			patch(image,x+3,3,3,1,c[0])
			patch(image,x+width-3,5,2,2,c[1])
			patch(image,x+width-2,7,1,1,c[2])
		elif cluster%3==0:
			patch(image,x+width-4,1,3,1,c[2])
			patch(image,x+width-2,2,2,1,c[2])

func campaign_detail(image: Image, kind: int, c: Array[Color]) -> void:
	match kind:
		GroundMaterial.SHORE, GroundMaterial.CANAL:
			# Uneven, staggered cobbles and a narrow wet reflection on their lip.
			for i in 37:
				var x := i*28+posmod(i*13,11)
				var y := 5+posmod(i*7,5)
				stone(image,x,y,17+i%5,8+i%3,c)
				stone(image,x-11,17+i%3,10+i%4,6,c,false)
				if i%4==0:
					patch(image,x+3,y+1,6,1,c[1].lightened(.08))
					patch(image,x+1,y+2,3,1,c[2].lightened(.16))
		GroundMaterial.QUAY, GroundMaterial.SERVICE:
			# Plank end grain at the quay; staggered brick patch repairs on the road.
			var seam_spacing := 49 if kind==GroundMaterial.QUAY else 30
			for i in ceili(float(TILE_SIZE.x)/seam_spacing):
				var x := i*seam_spacing+posmod(i*17,7)
				patch(image,x,2,2,9,c[5])
				patch(image,x+2,2,1,7,c[7])
				patch(image,x+6,3,3,2,c[2])
				patch(image,x+6,3,1,1,c[0])
				patch(image,x+11,7,seam_spacing/2,1,c[7])
				if kind==GroundMaterial.SERVICE:
					stone(image,x-12,13+i%4,21,7,c)
		GroundMaterial.RELAY, GroundMaterial.ARENA:
			# Machined load-bearing plates, with recessed rebates between panels.
			for i in 16:
				var x := i*64
				var inset := 9+i%3*2
				patch(image,x+1,1,3,19,c[5])
				patch(image,x+7,12,50,2,c[5])
				patch(image,x+9,11,46,1,c[7])
				patch(image,x+inset,4,4,3,c[8])
				patch(image,x+inset,4,2,1,c[0])
				patch(image,x+54,4,3,2,c[5])
				if kind==GroundMaterial.ARENA and i%3==2:
					stroke(image,Vector2i(x+32,8),Vector2i(x+38,19),c[5])
					stroke(image,Vector2i(x+38,19),Vector2i(x+50,21),c[7])
		GroundMaterial.GARDEN, GroundMaterial.ROOTS:
			# Individual roots branch below the topsoil instead of repeating a stripe.
			for i in 16:
				var x := i*64+posmod(i*19,23)
				var bend := 4+i%5*2
				stroke(image,Vector2i(x+5,5),Vector2i(x,16),c[5])
				stroke(image,Vector2i(x,16),Vector2i(x+bend,27),c[5])
				stroke(image,Vector2i(x+1,16),Vector2i(x+bend,26),c[7])
				stroke(image,Vector2i(x+bend,26),Vector2i(x+bend+6,37),c[5])
				if i%3==0:
					stroke(image,Vector2i(x+bend-1,25),Vector2i(x+bend+11,20),c[8])
					patch(image,x+19,27,3,2,c[7])

func make_tile(kind: int, variant: int) -> Image:
	var c := palette(kind)
	var image := Image.create(TILE_SIZE.x, TILE_SIZE.y, false, Image.FORMAT_RGBA8)
	image.fill(c[6])
	image.fill_rect(Rect2i(0, 0, TILE_SIZE.x, 48), c[5])
	image.fill_rect(Rect2i(0, 0, TILE_SIZE.x, 25), c[3])
	image.fill_rect(Rect2i(0, 0, TILE_SIZE.x, 9), c[2])
	image.fill_rect(Rect2i(0, 0, TILE_SIZE.x, 4), c[1])
	image.fill_rect(Rect2i(0, 0, TILE_SIZE.x, 1), c[0])
	# Broken shelves interlock instead of forming long horizontal stripes.
	for i in 46:
		var x: int = i * 23 + variant * 13
		var shelf: int = 14 + posmod(i * 7 + variant * 11, 15)
		patch(image, x, 9, 18 + i % 6, shelf - 8, c[4] if i % 3 == 0 else c[3])
		patch(image, x + 3, shelf, 18, 2 + i % 3, c[4])
		var lower: int = 34 + posmod(i * 11, 14)
		patch(image, x - 4, lower + 1, 18, 3 + i % 4, c[4].lerp(c[5], .45))
		patch(image, x - 1, lower, 11, 2, c[4].lerp(c[5], .45))
		patch(image, x + 3, 47 + i % 3 * 4, 15, 4 + i % 4, c[5])
	# Sparse embedded stones form deliberate clusters, not uniformly sprinkled noise.
	for group in 19:
		var x: int = group * 57 + variant * 31
		var y: int = 17 + posmod(group * 11 + variant * 7, 18)
		stone(image, x, y, 11 + group % 3 * 3, 5 + group % 3, c)
		stone(image, x + 18, y + 6, 5, 3, c, false)
		patch(image,x+8,y+11,3,2,c[4])
		var talus := 49+posmod(group*19+variant*11,23)
		stone(image,x-8,talus,8+group%4,4,c,false)
		patch(image,x-3,talus+7,3,1,c[8].lerp(c[5],.45))
		patch(image,x+15,talus+4,4,2,c[5])
	for i in 55:
		var x: int = i * 19 + variant * 17
		patch(image, x, 3 + i % 3, 5 + i % 5, 1, c[0] if kind == 1 else c[1])
		patch(image, x + 3, 7 + i % 4, 3, 2, c[2])
	match kind:
		0: # Packed sand, sediment ledges and buried sandstone.
			for i in 26:
				var x: int = i * 41 + variant * 19
				var y: int = 12 + i % 3 * 6
				stroke(image, Vector2i(x, y), Vector2i(x + 22, y + 3), c[7])
				stroke(image, Vector2i(x + 4, y + 5), Vector2i(x + 16, y + 7), c[4])
		1: # Snow lip with hanging ice facets over cold slate.
			for i in 37:
				var x: int = i * 29 + variant * 11
				patch(image, x, 2, 16, 3 + i % 3, c[0])
				patch(image, x + 4, 5, 7, 4 + i % 6, c[1])
				patch(image, x + 5, 5, 2, 3 + i % 5, c[0])
				stroke(image, Vector2i(x + 10, 14), Vector2i(x + 20, 23), c[7])
		2, 4: # Moss over damp earth, with continuous branching roots.
			for i in 14:
				var x: int = i * 79 + posmod(i * 37, 31)
				patch(image, x, 3, 13, 3 + i % 3, c[1])
				patch(image, x + 2, 6, 7, 2 + i % 5, c[2])
				var root_color := c[7].darkened(.18)
				var bend: int = 2 + i % 3 * 2
				var end: int = 25 + i % 4 * 3
				stroke(image, Vector2i(x + 4, 9), Vector2i(x + 2, 15), c[5])
				stroke(image, Vector2i(x + 2, 15), Vector2i(x + bend + 3, 22), c[5])
				stroke(image, Vector2i(x + bend + 3, 22), Vector2i(x + bend + 1, end), c[5])
				stroke(image, Vector2i(x + 3, 9), Vector2i(x + 1, 15), root_color)
				stroke(image, Vector2i(x + 1, 15), Vector2i(x + bend + 2, 22), root_color)
				stroke(image, Vector2i(x + bend + 2, 22), Vector2i(x + bend, end - 1), root_color)
				if i % 2 == 0: stroke(image, Vector2i(x + bend + 1, 20), Vector2i(x + 14, 24), root_color)
		3: # Small, worn stone pavers; staggered masonry below the walking edge.
			for row in 3:
				for i in 33:
					var x: int = i * 33 + row % 2 * 16 + variant * 7
					var y: int = 3 + row * 8
					patch(image, x, y, 29, 6, c[7] if row == 0 else c[8])
					patch(image, x + 2, y, 23, 1, c[1] if row == 0 else c[7])
					patch(image, x + 26, y + 2, 3, 4, c[4])
		5: # Basalt plates with a few warm mineral seams, never a hazard glow.
			for i in 23:
				var x: int = i * 47 + variant * 29
				stroke(image, Vector2i(x, 9), Vector2i(x + 7, 19), c[5])
				stroke(image, Vector2i(x + 7, 19), Vector2i(x + 20, 24), c[5])
				stroke(image, Vector2i(x + 2, 12), Vector2i(x + 6, 18), Color("b17c67"))
				patch(image, x + 8, 20, 4, 1, Color("c58d6a"))
	if kind>=GroundMaterial.SHORE:campaign_detail(image,kind,c)
	path_edge(image,kind,variant,c)
	return image

func tile(kind: int, variant: int) -> Texture2D:
	if kind>=GroundMaterial.SHORE:return field_piece(kind,false)
	var key := Vector2i(kind, posmod(variant, VARIANTS))
	if not textures.has(key): textures[key] = RunnerSourcePixels.render_texture(make_tile(key.x, key.y))
	return textures[key]

func bank_tile(kind: int) -> Texture2D:
	if kind>=GroundMaterial.SHORE:return field_piece(kind,true)
	if banks.has(kind):return banks[kind]
	var image:=make_tile(kind,0).get_region(Rect2i(0,8,TILE_SIZE.x,TILE_SIZE.y-8))
	var pixels:=image.get_data()
	# Fade the distant bank into the panorama instead of inventing a second
	# horizontal ledge. The traversable edge still belongs only to the foreground.
	for y in 16:
		var opacity:=roundi(255.*smoothstep(0.,15.,float(y)))
		for x in TILE_SIZE.x:pixels[(y*TILE_SIZE.x+x)*4+3]=opacity
	var texture:=RunnerSourcePixels.render_texture(Image.create_from_data(image.get_width(),image.get_height(),false,Image.FORMAT_RGBA8,pixels))
	banks[kind]=texture
	return texture

func strips(width: float, scroll: float) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var span: int = TILE_SIZE.x * PIXEL
	var travel: float = floor(scroll / PIXEL) * PIXEL
	var start: int = floori(travel / span)
	var offset: float = fposmod(travel, span)
	for n in range(-1, ceili(width / span) + 1):
		result.append({"x": float(n * span) - offset, "width": span, "variant": posmod(start + n, VARIANTS)})
	return result

func draw_layer(host, kind: int, scroll: float, night: float, opacity: float) -> void:
	var colors := palette(kind)
	var tint := Color.WHITE.lerp(Color("7e86a4"), night * .32)
	var depth: float = maxf(0, host.scene_h - host.ground)
	var height: float = minf(depth, TILE_SIZE.y * PIXEL)
	var fill := colors[6] * tint
	fill.a = opacity
	# A translucent biome is composited once, not over its own translucent fill.
	# The texture already supplies every pixel above this quiet deep-ground area.
	if depth > height: host.draw_rect(Rect2(0, host.ground + height, host.scene_w, depth - height), fill)
	tint.a = opacity
	for strip in strips(host.scene_w, scroll):
		host.draw_texture_rect_region(tile(kind, strip.variant), Rect2(strip.x, host.ground, strip.width, height), Rect2(0, 0, TILE_SIZE.x, height / PIXEL), tint, false)

func draw(host, kind: int, previous: int, blend: float, scroll: float, night: float) -> void:
	if blend < 1.0: draw_layer(host, previous, scroll, night, 1.0)
	draw_layer(host, kind, scroll, night, blend)

# Native pixel columns share the world's actual support query. Column edges
# are world-anchored, so moving the camera never changes a hillside's shape.
# Split at real pit lips and leave their interior empty; no crest line bridges
# a missing floor. Material texels retain their original 2-world-pixel scale.
func campaign_surface_strips(world,scroll: float,width: float) -> Array[Dictionary]:
	var result: Array[Dictionary]=[]
	var cell:=float(PIXEL*2)
	var x:=floorf(scroll/cell)*cell
	var end:=scroll+width
	while x<end:
		var next:=minf((floorf(x/cell)+1.)*cell,end)
		for pit: Vector2 in world.pits:
			for lip in [pit.x,pit.y]:
				if lip>x+.001 and lip<next:next=lip
		var support: float=world.floor_at((x+next)*.5)
		if CampaignGround.has_floor(support):
			result.append({"x":x-scroll,"width":next-x,"world_x":x,
				"y":roundf(support/PIXEL)*PIXEL,"support":support})
		x=next
	return result

func campaign_draw_runs(strips_in: Array[Dictionary]) -> Array[Dictionary]:
	var runs: Array[Dictionary]=[]
	for strip in strips_in:
		if not runs.is_empty():
			var last: Dictionary=runs.back()
			if strip.y==last.y and is_equal_approx(strip.world_x,float(last.world_x)+float(last.width)):
				last.width=float(last.width)+float(strip.width)
				continue
		runs.append({"world_x":strip.world_x,"width":strip.width,"y":strip.y})
	return runs

func draw_campaign_span(host,kind: int,scroll: float,start: float,end: float,y: float,tint: Color=Color.WHITE) -> void:
	var depth:=maxf(0.,float(host.scene_h)-y)
	var visible:=minf(depth,FIELD_DEPTH)
	if visible<=0. or start>=end:return
	if depth>visible:host.draw_rect(Rect2(start-scroll,y+visible,end-start,depth-visible),palette(kind)[6]*tint)
	var texture:=tile(kind,0)
	while start+.0001<end:
		var source_x:=fposmod(start,FIELD_SPAN)
		var width:=minf(end-start,FIELD_SPAN-source_x)
		host.draw_texture_rect_region(texture,Rect2(start-scroll,y,width,visible),
			Rect2(source_x*2.,0.,width*2.,visible*2.),tint,false)
		start+=width

func draw_campaign_floor(host,kind: int,world,scroll: float) -> void:
	kind=campaign_material(world.section,kind)
	var profile: Array=CampaignGround.PROFILES.get(world.section,[])
	if profile.is_empty() or scroll>profile.back().x or scroll+host.scene_w<profile.front().x:
		draw_campaign_span(host,kind,scroll,scroll,scroll+host.scene_w,host.ground)
		return
	var tint:=Color.WHITE.lerp(Color("7e86a4"),.016)
	var first:=floori(scroll/RUN_CHUNK)
	for chunk in range(first,floori((scroll+host.scene_w)/RUN_CHUNK)+1):
		for run: Dictionary in campaign_chunk_runs(world,chunk):
			var start: float=run.world_x
			draw_campaign_span(host,kind,scroll,start,start+float(run.width),float(host.ground)+float(run.y),tint)

## Floor runs of one world-aligned chunk. A section's floor is a fixed function
## of x (its profile and pits), so the runs are built once per chunk instead of
## from about 300 height samples every frame. A fork floor follows its pump and
## hatch state and is never cached.
func campaign_chunk_runs(world,chunk: int) -> Array[Dictionary]:
	var left:=chunk*RUN_CHUNK
	if CampaignRoutes.is_fork(str(world.section)):return campaign_draw_runs(campaign_surface_strips(world,left,RUN_CHUNK))
	# Same world instance, section and pit list (compared by value, so an
	# in-place edit of the pits still invalidates) keeps the cached chunks.
	if _run_key.size()!=3 or _run_key[0]!=world.get_instance_id() or _run_key[1]!=world.section or _run_key[2]!=world.pits:
		_run_key=[world.get_instance_id(),world.section,world.pits.duplicate()]
		_run_cache.clear()
	if not _run_cache.has(chunk):_run_cache[chunk]=campaign_draw_runs(campaign_surface_strips(world,left,RUN_CHUNK))
	return _run_cache[chunk]

func draw_campaign_bank(host,kind: int,world,scroll: float) -> void:
	kind=campaign_material(world.section,kind)
	var profile: Array=CampaignGround.PROFILES.get(world.section,[])
	if profile.is_empty() or scroll>profile.back().x or scroll+host.scene_w<profile.front().x:return
	var depth:=0.
	for point in profile:depth=maxf(depth,point.y)
	if depth<=0.:return
	var colors:=palette(kind)
	var shade:=Color.WHITE.lerp(Color("526367"),.51)
	var back:=bank_tile(kind)
	var pattern_height:=minf(depth+3.,back.get_height()*.5)
	if depth+3.>pattern_height:host.draw_rect(Rect2(0.,host.ground-3.+pattern_height,host.scene_w,depth+3.-pattern_height),colors[6]*shade)
	var offset:=fposmod(roundf(scroll*.72),FIELD_SPAN)
	var x:=-offset
	while x<host.scene_w:
		host.draw_texture_rect_region(back,Rect2(x,host.ground-3.,FIELD_SPAN,pattern_height),
			Rect2(0.,0.,FIELD_SPAN*2.,pattern_height*2.),shade,false)
		x+=FIELD_SPAN

func draw_campaign_pit(host,pit: Vector2,world) -> void:
	var kind:=campaign_material(world.section,world.biome())
	var colors:=palette(kind)
	var left: Vector2=host.at(Vector2(pit.x,world.floor_at(pit.x)))
	var right: Vector2=host.at(Vector2(pit.y,world.floor_at(pit.y)))
	var horizon: float=host.scene_h
	if right.x<=left.x or minf(left.y,right.y)>=horizon:return
	var bottom:=maxf(horizon,maxf(left.y,right.y)+1.)
	var points:=PackedVector2Array([left,right,Vector2(right.x,bottom),Vector2(left.x,bottom)])
	var shade:=colors[6].darkened(.54)
	var lip:=colors[4].darkened(.39)
	host.draw_polygon(points,PackedColorArray([lip,lip,shade,shade]))
	var edge_width:=minf(18.,(right.x-left.x)*.5)
	var cliff:=MissionJunctionArt.RetainingMaterial.SLATE
	if kind in [GroundMaterial.GARDEN,GroundMaterial.ROOTS]:
		cliff=MissionJunctionArt.RetainingMaterial.ROOTS
	elif kind in [GroundMaterial.SERVICE,GroundMaterial.RELAY,GroundMaterial.ARENA]:
		cliff=MissionJunctionArt.RetainingMaterial.SERVICE
	for edge in [left,right-Vector2(edge_width,0.)]:
		var depth:=minf(126.,horizon-float(edge.y))
		MissionJunctionArt.draw_retaining_edge(host,edge,Vector2(edge_width,depth),cliff)
