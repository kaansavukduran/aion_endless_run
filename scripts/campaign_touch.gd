class_name AionCampaignTouch
extends RunnerTouchButton

var lesson_highlight := false

func _draw() -> void:
	super._draw()
	if not lesson_highlight:return
	var unit:=pixel_unit()
	var center:=floorf(size.x*.5/unit)*unit
	draw_rect(Rect2(center-6.*unit,size.y-6.*unit,12.*unit,unit),Color(palette.accent))
	draw_rect(Rect2(center-4.*unit,size.y-4.*unit,8.*unit,unit),Color(palette.accent))
