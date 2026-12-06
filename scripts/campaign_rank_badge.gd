class_name CampaignRankBadge
extends Control
## 0.75 result rank badge: a square pixel frame with the grade letter, drawn
## with theme colours and the interface font (no image asset). `reveal` runs
## 0..1; the letter stamps in with a short overshoot and a fading ring.
## Before the stamp an empty dashed frame keeps the layout still. Reduced
## motion sets reveal to 1 at once.

var grade := "C"
var font: Font
var palette: Dictionary = {}
var reveal := 1.

func ink(key: String) -> Color:
	return Color(str(palette.get(key,"ffffff")))

func grade_ink() -> Color:
	match grade:
		"S":return ink("accent")
		"A":return ink("success")
		"B":return ink("text")
	return ink("muted")

## Capital height as a share of the font size, measured from the glyph of
## "H" in the primary face (the same for every grade letter's top and base).
func cap_ratio() -> float:
	if font==null:return .7
	var rids: Array[RID]=font.get_rids()
	if rids.is_empty():return .7
	var server:=TextServerManager.get_primary_interface()
	var probe:=Vector2i(64,0)
	var glyph:=server.font_get_glyph_index(rids[0],64,"H".unicode_at(0),0)
	var height:=server.font_get_glyph_size(rids[0],probe,glyph).y
	var ratio:=height/64.
	return ratio if ratio>.3 and ratio<1. else .7

func set_reveal(value: float) -> void:
	value=clampf(value,0.,1.)
	if is_equal_approx(value,reveal):return
	reveal=value
	queue_redraw()

func _draw() -> void:
	var side: float=minf(size.x,size.y)
	if side<=4.:return
	var centre:=size*.5
	var frame:=maxf(2.,roundf(side*.045))
	var colour:=grade_ink()
	if reveal<=0.:
		# Waiting frame: a quiet dashed outline in the border colour.
		var dim:=ink("border");dim.a=.55
		var box:=Rect2(centre-Vector2.ONE*side*.5,Vector2.ONE*side).grow(-frame)
		var dash:=side*.12
		for edge in 4:
			var from: Vector2=[box.position,Vector2(box.end.x,box.position.y),box.end,Vector2(box.position.x,box.end.y)][edge]
			var to: Vector2=[Vector2(box.end.x,box.position.y),box.end,Vector2(box.position.x,box.end.y),box.position][edge]
			var length:=from.distance_to(to)
			var step:=0.
			while step<length:
				draw_line(from.lerp(to,step/length),from.lerp(to,minf(1.,(step+dash*.6)/length)),dim,frame*.5)
				step+=dash
		return
	# Stamp: 1.45x scale settling to 1 with a small overshoot and tilt.
	var t:=clampf(reveal,0.,1.)
	var settle:=1.+.45*pow(1.-t,3.)-.06*sin(t*PI)*(1.-t)
	var tilt:=deg_to_rad(-7.)*(1.-t)+deg_to_rad(-4.)
	draw_set_transform(centre,tilt,Vector2.ONE*settle)
	var half:=side*.5-frame
	var outer:=Rect2(-Vector2.ONE*half,Vector2.ONE*half*2.)
	var fill:=ink("raised");fill.a=minf(1.,t*2.)
	draw_rect(outer,fill)
	var edge:=colour;edge.a=minf(1.,t*2.)
	draw_rect(outer,edge,false,frame)
	draw_rect(outer.grow(-frame*2.2),edge,false,maxf(1.,frame*.5))
	if font!=null:
		# The letter's ink fills about 60% of the frame and sits on its centre.
		var size_px:=roundi(side*.6/cap_ratio())
		var width:=font.get_string_size(grade,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x
		var origin:=Vector2(-width*.5,size_px*cap_ratio()*.5)
		var shade:=ink("background");shade.a=edge.a
		draw_string(font,origin+Vector2(frame*.6,frame*.6),grade,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px,shade)
		draw_string(font,origin,grade,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px,edge)
	draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
	# Impact ring fades out over the last part of the stamp.
	if t<1.:
		var ring:=colour;ring.a=.6*(1.-t)
		draw_arc(centre,side*(.45+.25*t),0.,TAU,48,ring,frame*.6)
