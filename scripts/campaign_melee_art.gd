class_name CampaignMeleeArt
extends RefCounted

const PATH := "res://assets/m1-melee-hands.png"
const CELL := Vector2i(46,22)
const GRIP := Vector2(6.,10.)
const HERO_ROWS := ["aion","sheep","rabbit","eren","armadillo","frog"]
const CONTACT_FRAME := 3
static var sheet: Texture2D

static func frame(seconds_left: float,animated: bool) -> int:
	return clampi(floori((.28-seconds_left)*6./.28+.00001),0,5) if animated else CONTACT_FRAME

static func source(hero: String,frame_index: int) -> Rect2i:
	return Rect2i(Vector2i(frame_index,HERO_ROWS.find(hero))*CELL,CELL)

## Caller supplies the exact aim transform and registered body grip.
static func draw(view: CanvasItem,hero: String,seconds_left: float,animated: bool) -> void:
	if sheet==null:sheet=load(PATH)
	view.draw_texture_rect_region(sheet,Rect2(-GRIP,Vector2(CELL)),Rect2(source(hero,frame(seconds_left,animated))))
