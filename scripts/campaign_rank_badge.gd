class_name CampaignRankBadge
extends Control
## Final mission grade in the current interface palette.

var grade := "C"
var font: Font
var palette: Dictionary = {}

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

func _draw() -> void:
	var side: float=minf(size.x,size.y)
	if side<=4.:return
	var centre:=size*.5
	var frame:=maxf(2.,roundf(side*.045))
	var colour:=grade_ink()
	draw_set_transform(centre,deg_to_rad(-4.),Vector2.ONE)
	var half:=side*.5-frame
	var outer:=Rect2(-Vector2.ONE*half,Vector2.ONE*half*2.)
	var fill:=ink("raised")
	draw_rect(outer,fill)
	var edge:=colour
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
