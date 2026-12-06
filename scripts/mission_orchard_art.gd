class_name MissionOrchardArt
extends RefCounted

const REGISTER = preload("res://assets/M1-ORCHARD.json")
const SCALE := .06764374295
static var orchard: Texture2D
static var fruit: Dictionary = {}

static func pose(index: int) -> Dictionary:
	if fruit.has(index):return fruit[index]
	if orchard==null:orchard=load("res://assets/m1-orchard.png")
	var data: Dictionary=REGISTER.data[index]
	var rect: Array=data.rect
	var region:=AtlasTexture.new()
	region.atlas=orchard
	region.region=Rect2(rect[0],rect[1],rect[2],rect[3])
	region.filter_clip=true
	fruit[index]={"texture":region,"scale":SCALE,"size":region.get_size()*SCALE,
		"offset":-Vector2(data.origin[0],data.origin[1]),"height":rect[3]*SCALE,
		"source_key":"m1-orchard","source_row":index/4,"source_frame":index%4}
	return fruit[index]
