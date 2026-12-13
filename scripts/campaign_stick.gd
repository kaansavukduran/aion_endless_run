class_name AionCampaignStick
extends Control

var axis := Vector2.ZERO
var active := false
var light := false
var workshop_paper := false

func _init() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST

func _draw() -> void:
	var palette:=RunnerInterfaceOptions.LIGHT if light else RunnerInterfaceOptions.DARK
	var center:=size*.5
	var diameter:=minf(size.x,size.y)*.94
	var rim:=Color(palette.accent)
	var ink:=Color(palette.surface)
	var stroke:=maxf(1.,diameter*.014)
	if workshop_paper:
		# Compass marks are printed on the bench; the thumb moves inside the ring.
		var radius:=diameter*.47
		draw_circle(center,radius,WorkshopArt.INK)
		draw_circle(center,radius-3.,WorkshopArt.IVORY)
		draw_arc(center,radius*.83,0.,TAU,64,WorkshopArt.FRAME,1.5,true)
		for i in 8:
			var d:=Vector2.RIGHT.rotated(i*TAU/8.)
			draw_line(center+d*radius*.72,center+d*radius*.89,WorkshopArt.INK,2.)
	else:
		var radius:=diameter*.46
		draw_circle(center,radius,ink)
		draw_arc(center,radius,0.,TAU,72,rim.lerp(ink,.4),stroke,true)
		for i in 8:
			var d:=Vector2.RIGHT.rotated(i*TAU/8.)
			var lit:=active and axis.normalized().dot(d)>.92
			draw_line(center+d*radius*.79,center+d*radius*.94,rim if lit else Color(palette.border),stroke*1.5,true)
		if active and axis.length_squared()>.01:
			var aim:=axis.angle()
			draw_arc(center,radius,aim-.29,aim+.29,14,rim,stroke*2.5,true)
	var knob:=center+axis*diameter*.24
	var knob_size:=Vector2.ONE*diameter*.42
	var scale_value:=maxf(.01,get_global_transform_with_canvas().x.length())
	var pos:=((knob-knob_size*.5)*scale_value).round()/scale_value
	if workshop_paper:
		var thumb:=(pos+knob_size*.5).round()
		draw_circle(thumb,knob_size.x*.48,WorkshopArt.INK)
		draw_circle(thumb,knob_size.x*.48-3.,WorkshopArt.GOLD if active else WorkshopArt.FRAME)
		draw_arc(thumb,knob_size.x*.32,PI*1.14,PI*1.84,20,WorkshopArt.IVORY,2.,true)
	else:
		var thumb:=pos+knob_size*.5
		draw_circle(thumb,knob_size.x*.48,rim)
		draw_circle(thumb,knob_size.x*.48-stroke,Color("196e71" if active else "244951"))
		draw_arc(thumb,knob_size.x*.37,PI*1.18,PI*1.75,18,Color("90dbcb"),stroke,true)

func value(point: Vector2) -> Vector2:
	var delta := (point-position-size*.5)/(size.x*.37)
	return delta.limit_length(1.) if delta.length()>.18 else Vector2.ZERO
