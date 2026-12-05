class_name CampaignLockArt
extends RefCounted

## Ground anchors coincide with the frame's bottom edge. Authored 2×
## cells share the same origin through warning, motion and rest.
const SHEET=preload("res://assets/m1-locks-and-traps.png")
const GATES=preload("res://assets/cohesion/gates.png")
const ROOT_HATCH=preload("res://assets/m1-root-hatch.png")
const HAZARDS=preload("res://assets/m1-hazard-materials.png")
const TRAPS := ["electric","vines","claw","sluice","gust","crystal"]
const HAZARD_CELL := Vector2(128,144)

static func opening_frame(age: float,animated: bool) -> int:
	return clampi(1+int(age*13.),1,5) if animated else 5

static func gate(v,p: Vector2,section: String,frame: int,growth:=1.) -> void:
	var material:=1 if section in ["water","quay","relay"] else (2 if section in ["roots","arena"] else 0)
	var dimensions:=Vector2(128,192)*growth
	var area:=Rect2((p-Vector2(dimensions.x*.5,dimensions.y)).round(),dimensions)
	v.draw_texture_rect_region(GATES,area,Rect2(256*frame,384*material,256,384),Color.WHITE,false,true)

static func root_hatch(v,p: Vector2,width: float,post_height: float,opened: bool) -> void:
	if opened:
		# Broken hardware stays to the left of the opening's collision edge.
		var damaged:=RunnerSourcePixels.render_cell(ROOT_HATCH.resource_path,Rect2i(64,0,44,29))
		v.draw_texture_rect(damaged,Rect2(p+Vector2(-44.,-2.),Vector2(88.,58.)),false)
		return
	var lip:=p+Vector2(0.,-4.)
	var ledge:=RunnerSourcePixels.render_cell(ROOT_HATCH.resource_path,Rect2i(0,0,64,14))
	for x in range(0,ceili(width),128):
		var tile_width:=minf(128.,width-x)
		v.draw_texture_rect_region(ledge,Rect2(lip+Vector2(x,0.),Vector2(tile_width,28.)),Rect2(0.,0.,tile_width*.5,14.))
	var post:=p+Vector2(width-24.,-post_height)
	MissionJunctionArt.draw_retaining_edge(v,post,Vector2(32.,post_height),MissionJunctionArt.RetainingMaterial.SERVICE)

static func hazard_frame(phase: float,animated: bool) -> int:
	var frame:=0
	if phase>=2.6 and phase<3.5:frame=1
	elif phase>=3.5 and phase<4.1:
		frame=3
		if animated:
			if phase<3.56:frame=2
			elif phase>4.02:frame=4
	return frame

static func trap(v,p: Vector2,kind: String,phase: float,animated: bool) -> void:
	var row:=TRAPS.find(kind)
	if row<0:return
	var frame:=hazard_frame(phase,animated)
	var position:=(p-Vector2(HAZARD_CELL.x*.5,HAZARD_CELL.y)).round()
	var source:=Rect2(Vector2(frame,row)*HAZARD_CELL*2.,HAZARD_CELL*2.)
	v.draw_texture_rect_region(HAZARDS,Rect2(position,HAZARD_CELL),source,Color.WHITE,false,true)
	if frame==1:
		for side in [-1.,1.]:
			var edge:=p+Vector2(side*50.,-3.)
			v.draw_line(edge-Vector2(0.,7.),edge,Color("e9b47c"),2.)
			v.draw_line(edge,edge-Vector2(side*10.,0.),Color("e9b47c"),2.)
