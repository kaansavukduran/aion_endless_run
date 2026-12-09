class_name RunnerTouchButton
extends Control

const RESTING_METAL := Color("8e99a6")
const PLATES := preload("res://assets/interface/lantern-controls.png")
const GLYPHS := preload("res://assets/interface/lantern-actions.png")
# Rows carry 24px, 32px and high-density 72px drawings, with their own stride.
const ACTIONS := [&"jump", &"shoot", &"grenade", &"melee", &"duck", &"boost", &"lightning", &"cut",
	&"board", &"exit_vehicle", &"skill_roll", &"skill_spit", &"skill_tongue", &"dive", &"repair", &"cage", &"aim", &"attack"]
const CONTEXT := {"arc_arm_cage":"cage", "arc_splice_lantern":"repair", "arc_isolate_signal":"repair",
	"arc_run_pump":"repair", "arc_inspect_pump":"repair"}
var action := "jump"
var caption := ""
var elemental := false
var pressed := false
var disabled := false
var aiming := false
var cooldown := 0.0
var palette := {"pressed":"5b3d50","surface":"27212e","accent":"ffcf8c","border":"ad8d9f","text":"f5ebd9","muted":"cfbec4"}
var font: Font
var min_caption_size := 0
var plate_pixels := 0
var plate_cache := {}
static var source_plates: Image

func _init() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST

func device_scale() -> float:
	return maxf(.01,get_global_transform_with_canvas().get_scale().x)

func pixel_unit() -> float:
	return 1./device_scale()

func _has_point(point: Vector2) -> bool:
	if not Rect2(Vector2.ZERO,size).has_point(point):return false
	var pixels:=maxi(2,roundi(size.x*device_scale()))
	var pixel:=Vector2i((point/size*pixels).floor())
	var edge:=Vector2i(mini(pixel.x,pixels-1-pixel.x),mini(pixel.y,pixels-1-pixel.y))
	var half:=ceili(pixels*.5)
	var sample:=Vector2i(((Vector2(edge)+Vector2(.5,.5))*64./half).floor())
	return sample.x+sample.y>=21

func hit(point: Vector2) -> bool:
	return visible and _has_point(point-get_global_rect().position)

# A grenade in its owner's hand rejects a second press, but still looks held.
func visibly_disabled() -> bool:
	return disabled and not (action=="grenade" and pressed)

func plate_region() -> Rect2:
	var state := 2 if visibly_disabled() else (1 if pressed else 0)
	var row := 128 if Color(palette.surface).get_luminance()>.5 else 0
	return Rect2(128*state,row,128,128)

# Resize opposite bevels from their respective outside edge. This keeps a
# nearest-neighbour half-texel tie from clipping one side on narrow phones.
func plate_image(side: int) -> Image:
	if source_plates==null:source_plates=RunnerSourcePixels.image(PLATES.resource_path)
	var region:=Rect2i(plate_region())
	var result:=Image.create_empty(side,side,false,Image.FORMAT_RGBA8)
	var half:=ceili(side*.5)
	for y in 2:
		for x in 2:
			var quarter:=source_plates.get_region(Rect2i(region.position+Vector2i(x,y)*64,Vector2i(64,64)))
			if x==1:quarter.flip_x()
			if y==1:quarter.flip_y()
			quarter.resize(half,half,Image.INTERPOLATE_NEAREST)
			if x==1:quarter.flip_x()
			if y==1:quarter.flip_y()
			result.blit_rect(quarter,Rect2i(0,0,half,half),Vector2i(x,y)*(side-half))
	return result

func glyph_region(side: int) -> Rect2:
	var id: StringName=CONTEXT.get(action,action)
	if action=="shoot" and elemental:id=&"lightning"
	if action=="grenade" and aiming:id=&"aim"
	var column:=ACTIONS.find(id)
	if column<0:column=ACTIONS.find(&"repair")
	var row:=0 if side==24 else (24 if side==32 else 56)
	return Rect2(column*side,row,side,side)

func draw_plate() -> void:
	var pixels:=maxi(2,roundi(size.x*device_scale()))
	if pixels!=plate_pixels:
		plate_pixels=pixels
		plate_cache.clear()
	var region:=plate_region()
	if not plate_cache.has(region):
		plate_cache[region]=ImageTexture.create_from_image(plate_image(pixels))
	var rim:=RESTING_METAL if region.position==Vector2.ZERO else Color.WHITE
	draw_texture_rect(plate_cache[region],Rect2(Vector2.ZERO,size),false,rim)

func _draw() -> void:
	if size.x<1. or size.y<1.:return
	draw_plate()
	var scale_value:=device_scale()
	var dip:=Vector2.DOWN*roundf(size.y*.018*scale_value)/scale_value if pressed else Vector2.ZERO
	var side:=maxf(1.,roundf(size.x*.48*scale_value))
	var source:=24 if side<31. else (32 if side<52. else 72)
	var icon_size:=Vector2.ONE*side/scale_value
	var origin:=(Vector2((size.x-icon_size.x)*.5,size.y*.075)*scale_value).round()/scale_value+dip
	var tint:=Color("bbb0ac") if visibly_disabled() else Color.WHITE
	draw_texture_rect_region(GLYPHS,Rect2(origin,icon_size),glyph_region(source),tint)
	if font:
		var font_size:=maxi(1,maxi(roundi(size.x*.21),min_caption_size))
		while font_size>maxi(16,min_caption_size) and font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>size.x*.84:
			font_size-=1
		var width:=font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
		var at:=(Vector2((size.x-width)*.5,size.y*.79)*scale_value).round()/scale_value+dip
		draw_string(font,at,caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,Color(palette.muted if visibly_disabled() else palette.text))
	if cooldown>0. or pressed:
		var track:=Rect2((size*Vector2(.29,.86)*scale_value).round()/scale_value,
			Vector2(roundf(size.x*.42*scale_value),maxf(2.,roundf(size.y*.024*scale_value)))/scale_value)
		draw_rect(track,Color(palette.border))
		track.size.x=roundf(track.size.x*(1.-clampf(cooldown,0.,1.))*scale_value)/scale_value
		draw_rect(track,Color(palette.accent))
