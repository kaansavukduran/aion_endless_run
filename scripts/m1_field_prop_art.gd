class_name M1FieldPropArt
extends RefCounted

const ATLAS=preload("res://assets/cohesion/field-props.png")
const DENSITY := 3.
const CELL := Vector2(128,96)
const BASE := Vector2(64,88)

static func draw(view: CanvasItem, foot: Vector2, column: int, row: int=0) -> void:
	var destination:=Rect2((foot-BASE).round(),CELL)
	var source:=Rect2(Vector2(column,row)*CELL*DENSITY,CELL*DENSITY)
	view.draw_texture_rect_region(ATLAS,destination,source,Color.WHITE,false,true)

static func ammo_foot(world, pickup: Vector2) -> Vector2:
	var support: float=world.crossing_floor(pickup.x,pickup.y,pickup.y+44.,0.,false)
	return Vector2(pickup.x,support if support>=pickup.y and support<=pickup.y+44. else pickup.y+17.)

static func roof_piece(view: CanvasItem, position: Vector2, start: float, width: float) -> void:
	var offset:=Vector2(2.*CELL.x+4.+start,54.)
	var size:=Vector2(width,34.)
	view.draw_texture_rect_region(ATLAS,Rect2(position.round(),size),Rect2(offset*DENSITY,size*DENSITY),Color.WHITE,false,true)

static func roof(view: CanvasItem, position: Vector2, width: int) -> void:
	if width<=120:
		roof_piece(view,position,(120.-width)*.5,width)
		return
	const CAP := 38
	const MIDDLE := 44
	roof_piece(view,position,0.,CAP)
	for x in range(CAP,width-CAP,MIDDLE):
		roof_piece(view,position+Vector2(x,0),CAP,mini(MIDDLE,width-x-CAP))
	roof_piece(view,position+Vector2(width-CAP,0),120.-CAP,CAP)
