class_name AionCampaignStick
extends Control

const CENTER := .18
const SPRINT := .85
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

	# Twin chevrons on the knob signal full stride in either direction.
	if active and absf(axis.x)>SPRINT:
		var origin:=pos+knob_size*.5
		var dx:=Vector2(signf(axis.x),0.)*knob_size.x
		var dy:=Vector2.DOWN*knob_size.y
		var mark:=WorkshopArt.IVORY if workshop_paper else Color("fff5db")
		for offset in [-.18,.02]:
			var base: Vector2=origin+dx*offset
			draw_polyline(PackedVector2Array([base-dy*.16,base+dx*.14,base+dy*.16]),mark,maxf(2.,knob_size.x*.066),true)

func value(point: Vector2) -> Vector2:
	var delta := (point-position-size*.5)/maxf(1.,minf(size.x,size.y)*.37)
	var reach:=delta.length()
	if reach<=CENTER:return Vector2.ZERO
	# Ease into walking just outside the dead zone, preserving full-speed reach.
	var gain:=smoothstep(CENTER,.38,reach)
	var direction:=delta.normalized()
	# A nearly vertical thumb should aim up or crouch without inching sideways.
	if absf(direction.x)<.10:direction=Vector2(0.,signf(direction.y))
	return direction*minf(1.,reach)*gain
