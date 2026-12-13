class_name WorkshopArt
extends RefCounted

static var paper: Texture2D
static var elder: Texture2D
static var drawings: Texture2D
static var bench_edge: Texture2D
static var paper_path := ""
# Coordinates are the visible marks in the six native graphite spot drawings.
const PLANK := Rect2(34,241,447,81)
const BULLSEYE := Rect2(622,83,289,356)
const BEACON := Rect2(1117,31,340,456)
const BENCH := Rect2(48,575,444,377)
const DUMMY := Rect2(628,549,284,410)
const BROKEN := Rect2(1062,748,412,147)
const IVORY := Color("f7e5c5")
const ELDER_CELL := 256
const ELDER_FLOOR := 250
const ELDER_ANCHOR := Vector2(56, 0)
const CHALK := Color("433a32")
const FRAME := Color("766452")
const GOLD := Color("994719")
const INK := Color("3a302a")
const PANELS := [
	[352., "jump"], [586., "crawl"], [826., "dash"], [1184., "aim"],
	[1451., "high"], [1746., "bomb"], [2197., "rescue"], [2670., "hero"],
	[3104., "moving_fire"], [3395., "bench"], [3880., "map"],
]
const QUICK_PANELS := [[352., "jump"], [632., "aim"], [855., "bomb"]]

static func background(view) -> void:
	var viewport:=Vector2(view.scene_w,view.scene_h)
	var portrait:=viewport.y>viewport.x
	var path:="res://assets/workshop-paper-portrait.png" if portrait else "res://assets/workshop-paper.png"
	if path!=paper_path:
		paper_path=path
		paper=load(path)
	var moving: bool=view.host.motion_enabled and not view.host.options.reduced_motion
	var distance:=maxf(0.,view.world.length()-viewport.x)
	var page:=CampaignEnvironmentView.panorama_rect(paper.get_size(),viewport,.52,view.camera_x,distance,moving)
	# Keep the top of the notebook page and its sketched instruments in frame.
	page.position.y=0.
	view.draw_texture_rect(paper,page,false)

static func illustration(view, source: Rect2, destination: Rect2, tint: Color=Color.WHITE) -> void:
	if drawings==null:drawings=load("res://assets/workshop-drawings.png")
	destination.position=destination.position.round()
	view.draw_texture_rect_region(drawings,destination,source,tint,false,true)

static func draw(view, workshop) -> void:
	var diagram_height := clampf(float(view.scene_h) * .32, 274., 485.)
	if workshop.lesson!="jump":
		for panel in QUICK_PANELS if workshop.quick else PANELS:
			var x: float = panel[0]
			if visible_x(view, x, 150.):
				var key: String = panel[1]
				var active: bool = key == workshop.lesson or (key == "rescue" and workshop.lesson == "gift")
				panel_art(view, view.at(Vector2(x, -diagram_height)), key, active)
	draw_floor(view)
	for platform: Rect2 in view.world.platforms:
		if not visible_x(view, platform.get_center().x, platform.size.x * .5 + 4.): continue
		if view.world.disabled_platforms.has(platform.position.x): continue
		var full := CampaignWorkshop.BEAM if platform.position == CampaignWorkshop.BEAM.position else platform
		draw_platform(view, Rect2(view.at(full.position), full.size), full.size.y > 30.)
	if visible_x(view, ELDER_ANCHOR.x, 80.): draw_elder(view, ELDER_ANCHOR, workshop, workshop.lesson == "jump")
	var exit_x: float=workshop.exit_x()
	if not workshop.quick and visible_x(view, CampaignWorkshop.WORKBENCH, 100.): draw_bench(view)
	if visible_x(view, exit_x, 100.): draw_beacon(view, exit_x, workshop.lesson == "exit")
	var marker: Vector2 = workshop.marker
	if marker.is_finite():
		if workshop.lesson == "bomb" and visible_x(view, marker.x - 375., 60.):
			draw_throw_strip(view, view.at(Vector2(marker.x - 375., 0.)))
		if visible_x(view, marker.x, 60.):
			if workshop.lesson=="jump":draw_jump_target(view,marker)
			else:draw_marker(view, view.at(marker + Vector2(0, -62.)), true)

static func draw_jump_target(view, marker: Vector2) -> void:
	var top: Vector2=view.at(CampaignWorkshop.PLATFORM.position)
	view.draw_line(top,top+Vector2(CampaignWorkshop.PLATFORM.size.x,0.),GOLD,3.)
	var point: Vector2=view.at(marker+Vector2(0.,-29.))
	draw_marker(view,point,true)
	if view.font==null:return
	var caption: String=view.host.workshop_word("jump")
	var font_size: int=view.host.font_size(34 if view.host.portrait else 23)
	var width: float=view.font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	var height: float=view.font.get_height(font_size)
	var x:=clampf(point.x-width*.5,14.,maxf(14.,float(view.scene_w)-width-14.))
	var origin:=Vector2(x,point.y-height-18.).round()
	var note:=Rect2(origin-Vector2(7.,3.),Vector2(width+14.,height+6.))
	view.draw_rect(note,Color("f5e3c2",.95))
	view.draw_line(Vector2(note.position.x+4.,note.end.y-1.),Vector2(note.end.x-4.,note.end.y-2.),GOLD,2.)
	view.draw_string(view.font,origin+Vector2(0,view.font.get_ascent(font_size)),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,INK)

static func visible_x(view, x: float, margin: float) -> bool:
	return x >= float(view.camera_x) - margin and x < float(view.camera_x) + float(view.scene_w) + margin

static func draw_floor(view) -> void:
	if bench_edge==null:bench_edge=load("res://assets/workshop-bench-edge.png")
	var floor_y:=roundf(view.at(Vector2.ZERO).y)
	var width:=float(view.scene_w)
	var bottom:=float(view.scene_h)
	if floor_y>=bottom:return
	const SPAN:=984.
	var height:=roundf(SPAN*bench_edge.get_height()/bench_edge.get_width())
	view.draw_rect(Rect2(0,floor_y,width,bottom-floor_y),Color("564438"))
	var first:=floori(float(view.camera_x)/SPAN)
	for i in range(first,ceili((float(view.camera_x)+width)/SPAN)):
		var x:=roundf(i*SPAN-view.camera_x)
		var flipped:=posmod(i,2)==1
		view.draw_set_transform(Vector2(x+SPAN if flipped else x,floor_y),0.,Vector2(-1. if flipped else 1.,1.))
		view.draw_texture_rect(bench_edge,Rect2(0.,0.,SPAN,height),false)
		view.draw_set_transform(Vector2.ZERO)

static func draw_platform(view, rect: Rect2, beam: bool) -> void:
	if beam:
		# The crawl opening follows the true underside of the overhead beam.
		for x in [rect.position.x+5.,rect.end.x-6.]:
			view.draw_line(Vector2(x,rect.position.y),Vector2(x,rect.end.y-8.),FRAME,3.)
		illustration(view,PLANK,Rect2(rect.position.x,rect.end.y-13.,rect.size.x,13.))
	else:
		var foot_y: float=view.at(Vector2.ZERO).y
		var left:=rect.position.x+18.
		var right:=rect.end.x-18.
		if foot_y>rect.end.y+12.:
			timber(view,Vector2(left+8.,rect.end.y-3.),Vector2(left-2.,foot_y),7.)
			timber(view,Vector2(right-8.,rect.end.y-3.),Vector2(right+2.,foot_y),7.)
			timber(view,Vector2(left+2.,foot_y-14.),Vector2(left+35.,rect.end.y-2.),5.)
			timber(view,Vector2(right-2.,foot_y-14.),Vector2(right-35.,rect.end.y-2.),5.)
		illustration(view,PLANK,rect)
		var edge:=rect.position.round()
		view.draw_line(edge,edge+Vector2.RIGHT*rect.size.x,INK,3.)
		view.draw_line(edge+Vector2(3,3),edge+Vector2(rect.size.x-3.,3),IVORY,1.)
		for i in range(6,int(rect.size.x)-4,8):
			view.draw_line(edge+Vector2(i,rect.size.y-1.),edge+Vector2(i-3,rect.size.y+2.),FRAME,1.)

static func timber(view, start: Vector2, finish: Vector2, width: float) -> void:
	var direction:=finish-start
	view.draw_set_transform(start.round(),direction.angle())
	illustration(view,PLANK,Rect2(0.,-width*.5,direction.length(),width),Color(.83,.78,.73))
	view.draw_set_transform(Vector2.ZERO)

static func elder_texture() -> Texture2D:
	if elder==null: elder=load("res://assets/workshop-elder.png")
	return elder

static func elder_frame(clock: float, elapsed: float, animate: bool, greeting: bool) -> int:
	if not animate: return 0
	if greeting and elapsed < 1.8: return 2 if elapsed < .7 else 3
	return 1 if fposmod(clock, 4.7) > 4.55 else 0

static func elder_portrait(frame: int) -> Texture2D:
	var region:=Rect2i(frame*ELDER_CELL+34,8,184,158)
	return RunnerSourcePixels.render_cell(elder_texture().resource_path,region)

static func draw_elder(view, anchor: Vector2, workshop, greeting: bool) -> void:
	var ground: Vector2 = view.at(anchor)
	var clock: float = view.world.time
	var cell := elder_frame(clock, clock-workshop.lesson_started, view.host.motion_enabled and not view.host.options.reduced_motion, greeting)
	var size:=132.
	var body := Rect2(-size*.5,-size*ELDER_FLOOR/ELDER_CELL,size,size)
	view.draw_rect(Rect2(ground + Vector2(-45, -4), Vector2(86, 2)), Color("69523e", .48))
	view.draw_rect(Rect2(ground + Vector2(-34, -6), Vector2(68, 2)), Color("69523e", .48))
	view.draw_set_transform(ground)
	view.draw_texture_rect_region(elder_texture(), body, Rect2(cell * ELDER_CELL, 0, ELDER_CELL, ELDER_CELL),Color.WHITE,false,true)
	view.draw_set_transform(Vector2.ZERO)

static func draw_marker(view, p: Vector2, accent: bool) -> void:
	var ink := GOLD if accent else CHALK
	view.draw_circle(p + Vector2(0, -10), 2., ink)
	stroke(view, p, [Vector2(-7, -3), Vector2(0, 4), Vector2(7, -3)], ink, 2.)
	stroke(view, p, [Vector2(-5, 5), Vector2(0, 10), Vector2(5, 5)], FRAME, 1.)

static func draw_throw_strip(view, p: Vector2) -> void:
	view.draw_rect(Rect2(p + Vector2(-30, -9), Vector2(60, 8)), Color("ac6e38", .26))
	stroke(view, p, [Vector2(-30, -12), Vector2(-30, -2), Vector2(30, -2), Vector2(30, -12)], GOLD, 2.)
	for x in [-17, -2, 13]:
		stroke(view, p, [Vector2(x, -4), Vector2(x + 7, -10)], FRAME)
	arrow(view, p + Vector2(-13, -21), p + Vector2(19, -21), GOLD)

static func target(view, enemy: Dictionary) -> void:
	var center: Vector2 = view.at(Vector2(float(enemy.x), float(enemy.y) - 30.))
	var style: String = str(enemy.get("practice_style", ""))
	var broken: bool = bool(enemy.defeated)
	if broken:
		illustration(view,BROKEN,Rect2(center+Vector2(-28.,10.),Vector2(56.,20.)))
		return
	if style in ["melee", "roll", "flame_dash"]:
		illustration(view,DUMMY,Rect2(center+Vector2(-22.,-33.),Vector2(44.,63.)))
	else:
		if float(enemy.y)<-30.:
			view.draw_line(center+Vector2(0.,-18.),center+Vector2(0.,-59.),FRAME,1.)
		else:
			stroke(view,center,[Vector2(-14.,29.),Vector2(0.,13.),Vector2(14.,29.)],FRAME,3.)
		illustration(view,BULLSEYE,Rect2(center+Vector2(-20.,-28.),Vector2(40.,49.)))
	if style == "practice_grenade":
		var ground := center + Vector2(0, 30)
		for x in range(-72, 73, 12):
			stroke(view, ground, [Vector2(x, -4), Vector2(x + 5, -7)], GOLD)
		stroke(view, ground, [Vector2(-74, -15), Vector2(-74, -3), Vector2(-58, -3)], GOLD, 2.)
		stroke(view, ground, [Vector2(74, -15), Vector2(74, -3), Vector2(58, -3)], GOLD, 2.)

static func draw_bench(view) -> void:
	var p: Vector2 = view.at(Vector2(CampaignWorkshop.WORKBENCH, 0))
	illustration(view,BENCH,Rect2(p+Vector2(-66.,-112.),Vector2(132.,112.)))

static func draw_beacon(view, exit_x: float, active: bool) -> void:
	var p: Vector2=view.at(Vector2(exit_x,0))
	illustration(view,BEACON,Rect2(p+Vector2(-48.,-129.),Vector2(96.,129.)))
	if active:
		var lantern:=p+Vector2(0.,-78.)
		view.draw_circle(lantern,12.,Color("ebaf55",.26))
		view.draw_circle(lantern,5.,Color("ffe2a4",.72))
		arrow(view,p+Vector2(-12.,-29.),p+Vector2(16.,-29.),GOLD)

static func panel_art(view, p: Vector2, key: String, active: bool) -> void:
	var ink:=Color("59432f",.90 if active else .64)
	var edge:=Color("765f45",.57 if active else .38)
	# The lesson drawing sits directly on the notebook page, like the nearby studies.
	var o := p + Vector2(0, 44)
	match key:
		"jump":
			illustration(view,PLANK,Rect2(o+Vector2(9.,-4.),Vector2(55.,11.)),Color(1.,1.,1.,ink.a))
			stroke(view, o, [Vector2(-40, 23), Vector2(-30, -2), Vector2(-8, -22), Vector2(13, -27)], ink)
			arrow(view, o + Vector2(13, -27), o + Vector2(39, -14), ink)
		"crawl":
			stroke(view, o, [Vector2(-31, -28), Vector2(-31, -6), Vector2(32, -6), Vector2(32, -28)], ink, 2.)
			stroke(view, o, [Vector2(-52, 23), Vector2(52, 23)], ink, 2.)
			arrow(view, o + Vector2(-45, 10), o + Vector2(44, 10), ink)
		"dash":
			for y in [-13, 0, 13]:
				arrow(view, o + Vector2(-53 + absi(y), y), o + Vector2(53 - absi(y), y), ink)
		"aim", "high":
			var point := o + Vector2(39, -18 if key == "high" else 0)
			illustration(view,BULLSEYE,Rect2(point+Vector2(-16.,-22.),Vector2(32.,40.)),Color(1.,1.,1.,ink.a))
			arrow(view, o + Vector2(-52, 20 if key == "high" else 0), point - Vector2(20, 0), ink)
		"moving_fire":
			var target := o + Vector2(44, -12)
			view.draw_circle(target, 15., ink, false, 2.)
			view.draw_circle(target, 6., ink, false, 1.)
			arrow(view, o + Vector2(-53, -12), target - Vector2(18, 0), ink)
			for x in [-46., -27., -8., 11.]:
				stroke(view, o + Vector2(x, 18), [Vector2(-5, 3), Vector2(1, -2), Vector2(5, -2)], edge, 2.)
		"bomb":
			stroke(view, o, [Vector2(-53, 19), Vector2(-36, -9), Vector2(-13, -24), Vector2(10, -22), Vector2(32, -8)], ink)
			arrow(view, o + Vector2(32, -8), o + Vector2(46, 13), ink)
			stroke(view, o, [Vector2(20, 28), Vector2(62, 28)], ink, 2.)
		"rescue":
			for y in [-12, -6, 0, 6, 12]:
				stroke(view, o, [Vector2(-55, y), Vector2(-12, y), Vector2(3, y - 3)], ink, 1.)
			stroke(view, o, [Vector2(11, 6), Vector2(23, 30), Vector2(56, -21), Vector2(39, -15), Vector2(12, 13)], ink, 2.)
		"hero":
			var shape := PackedVector2Array([o + Vector2(0,-32), o + Vector2(9,-7), o + Vector2(35,0), o + Vector2(9,7), o + Vector2(0,32), o + Vector2(-9,7), o + Vector2(-35,0), o + Vector2(-9,-7), o + Vector2(0,-32)])
			view.draw_polyline(shape, ink, 2.)
			view.draw_circle(o, 16., edge, false, 1.)
		_:
			stroke(view, o, [Vector2(-54, 17), Vector2(-21, -9), Vector2(11, 10), Vector2(50, -19)], ink, 2.)
			for point in [Vector2(-54, 17), Vector2(-21, -9), Vector2(11, 10), Vector2(50, -19)]:
				view.draw_circle(o + point, 5., ink, false, 2.)

static func stroke(view, origin: Vector2, points: Array[Vector2], color: Color, width: float = 1.) -> void:
	var vertices := PackedVector2Array()
	for point in points: vertices.append(origin + point)
	view.draw_polyline(vertices, color, width)

static func arrow(view, start: Vector2, end: Vector2, ink: Color) -> void:
	var direction := (end - start).normalized()
	var head := end - direction * 9.
	var wing := direction.orthogonal() * 4.5
	view.draw_line(start, end, ink, 2.)
	view.draw_polyline(PackedVector2Array([head + wing, end, head - wing]), ink, 2.)
