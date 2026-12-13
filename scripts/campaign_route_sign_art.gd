class_name CampaignRouteSignArt
extends RefCounted

const ATLAS_PATH := "res://assets/m1-route-signs.png"
const CELL := Vector2(192.,128.)
const HALF_SIZE := .5
const SOLE := Vector2(96.,112.)
const STORY_ROWS := {"route_water":0,"route_terrace":1,"route_roots":2,"route_root_secret":3}
const LABEL_PANEL := Rect2(400.,12.,328.,62.)
const APPROACH_PANEL := Rect2(0.,652.,576.,68.)
const POST := Rect2(416.,130.,15.,124.)

static var _atlas: Texture2D

static func texture() -> Texture2D:
	if _atlas==null:_atlas=load(ATLAS_PATH)
	return _atlas

static func plate(view: CanvasItem,foot: Vector2,kind: String,read: bool) -> void:
	var source:=Rect2(Vector2(int(read),int(STORY_ROWS[kind]))*CELL,CELL)
	view.draw_texture_rect_region(texture(),Rect2((foot-SOLE*HALF_SIZE).round(),CELL*HALF_SIZE),source)

static func small(view: CanvasItem,foot: Vector2,climbing: bool) -> void:
	var source:=Rect2(Vector2(CELL.x*3. if climbing else 0.,512.),CELL)
	const SCALE := .40625
	var bounds:=Rect2((foot-SOLE*SCALE).round(),(CELL*SCALE).round())
	view.draw_texture_rect_region(texture(),Rect2(bounds.position+Vector2(0,2),bounds.size),source,Color("1d182488"))
	view.draw_texture_rect_region(texture(),bounds,source)

static func label(view: CanvasItem,top: Vector2,direction: Vector2,ink: Color,wide: bool=false) -> void:
	var source:=APPROACH_PANEL if wide else LABEL_PANEL
	view.draw_texture_rect_region(texture(),Rect2(top,source.size*HALF_SIZE),source)
	var column:=0 if is_zero_approx(direction.y) else (1 if direction.y<0. else 2)
	var arrow:=Rect2(459.+column*96.,147.,42.,32.)
	var center:=Vector2(19.,17.) if wide else Vector2(19.,15.)
	view.draw_texture_rect_region(texture(),Rect2((top+center-arrow.size*.25).round(),arrow.size*.5),arrow,ink)

static func post(view: CanvasItem,top: Vector2,height: float) -> void:
	if height<=0.:return
	view.draw_texture_rect_region(texture(),Rect2(top,Vector2(POST.size.x*HALF_SIZE,roundf(height))),POST)
