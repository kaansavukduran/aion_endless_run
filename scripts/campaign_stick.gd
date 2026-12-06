class_name AionCampaignStick
extends Control

const ART := preload("res://assets/interface/lantern-controls.png")
var axis := Vector2.ZERO
var active := false
var light := false

func _init() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST

func _draw() -> void:
	var row:=128 if light else 0
	var center:=size*.5
	var diameter:=minf(size.x,size.y)*.94
	var base:=Rect2(center-Vector2.ONE*diameter*.5,Vector2.ONE*diameter)
	draw_texture_rect_region(ART,base,Rect2(384,row,128,128))
	if active and absf(axis.x)>.85:
		var direction:=signf(axis.x)
		var tip:=center+Vector2(direction*diameter*.43,0.)
		var wing:=Vector2(direction*diameter*.048,diameter*.045)
		draw_colored_polygon(PackedVector2Array([tip,tip-wing,tip-Vector2(wing.x,-wing.y)]),Color("ffdb93"))
	var knob:=center+axis*diameter*.24
	var knob_size:=Vector2.ONE*diameter*.42
	var scale_value:=maxf(.01,get_global_transform_with_canvas().x.length())
	var pos:=((knob-knob_size*.5)*scale_value).round()/scale_value
	draw_texture_rect_region(ART,Rect2(pos,knob_size),Rect2(640 if active else 512,row,128,128))

func value(point: Vector2) -> Vector2:
	var delta := (point-position-size*.5)/(size.x*.37)
	return delta.limit_length(1.) if delta.length()>.18 else Vector2.ZERO
