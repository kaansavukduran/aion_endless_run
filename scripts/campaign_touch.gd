class_name AionCampaignTouch
extends RunnerTouchButton

var workshop_paper := false
var lesson_highlight := false

# The workshop controls are clipped paper slips pinned to the wooden bench.
# Match the clipped corners used by RunnerTouchButton's input mask.
func draw_plate() -> void:
	if not workshop_paper:
		super.draw_plate()
		return
	var edge:=size*.16
	var face:=PackedVector2Array([Vector2(edge.x,0),Vector2(size.x-edge.x,0),
		Vector2(size.x,edge.y),Vector2(size.x,size.y-edge.y),Vector2(size.x-edge.x,size.y),
		Vector2(edge.x,size.y),Vector2(0,size.y-edge.y),Vector2(0,edge.y)])
	draw_colored_polygon(face,WorkshopArt.INK)
	for i in face.size():face[i]=(face[i]-size*.5)*.94+size*.5
	draw_colored_polygon(face,Color("c7a77c") if pressed else WorkshopArt.IVORY)
	draw_circle((size*Vector2(.5,.315)).round(),size.y*.235,WorkshopArt.INK)
	var y:=roundf(size.y*.88)
	draw_line(Vector2(size.x*.22,y),Vector2(size.x*.78,y),WorkshopArt.GOLD if lesson_highlight else WorkshopArt.FRAME,2.)
	if lesson_highlight:draw_line(Vector2(size.x*.30,y+3.),Vector2(size.x*.67,y+3.),WorkshopArt.GOLD,2.)

func _draw() -> void:
	super._draw()
	if not lesson_highlight or workshop_paper:return
	var unit:=pixel_unit()
	var center:=floorf(size.x*.5/unit)*unit
	draw_rect(Rect2(center-6.*unit,size.y-6.*unit,12.*unit,unit),Color(palette.accent))
	draw_rect(Rect2(center-4.*unit,size.y-4.*unit,8.*unit,unit),Color(palette.accent))
