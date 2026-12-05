class_name WorkshopArt
extends RefCounted

static var paper: Texture2D
static var elder: Texture2D
const SHEET_STEP := Vector2(384, 256)
const ELDER_CELL := 256
const ELDER_FLOOR := 250
const ELDER_ANCHOR := Vector2(231, 0)
const CHALK := Color("cfdfdf")
const FRAME := Color("7c9eb3")
const GRAPHITE := Color("6d8da9", .55)
const GOLD := Color("efc789")
const INK := Color("142337")
const PANELS := [
	[352., "jump"], [586., "crawl"], [826., "dash"], [1184., "aim"],
	[1451., "high"], [1746., "bomb"], [2197., "rescue"], [2670., "hero"],
	[3104., "moving_fire"], [3395., "bench"], [3880., "map"],
]
const QUICK_PANELS := [[352., "jump"], [632., "aim"], [855., "bomb"]]

static func background(view) -> void:
	if paper==null: paper=load("res://assets/workshop-paper.png")
	var width := float(view.scene_w)
	var height := float(view.scene_h)
	var moving: bool=view.host.motion_enabled and not view.host.options.reduced_motion
	var shift:=fposmod(float(view.camera_x)*CampaignEnvironmentView.PANORAMA_RATE,SHEET_STEP.x) if moving else 0.
	for y in range(0, ceili(height), int(SHEET_STEP.y)):
		for x in range(-roundi(shift), ceili(width), int(SHEET_STEP.x)):
			view.draw_texture(paper, Vector2(x, y))
	# A paired drafting ruler gives the paper a frame without becoming HUD.
	var ruler_y := 126.
	view.draw_line(Vector2(0, ruler_y), Vector2(width, ruler_y), Color("86a9bf", .2))
	for i in range(-roundi(shift) % 24, ceili(width), 24):
		var tick := 11. if posmod(i + roundi(shift), 96) == 0 else 5.
		view.draw_line(Vector2(i, ruler_y), Vector2(i, ruler_y + tick), Color("86a9bf", .24))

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
	var elder_exit:=Vector2(exit_x-88.,0.)
	if workshop.lesson == "exit" and visible_x(view, elder_exit.x, 80.): draw_elder(view, elder_exit, workshop, true)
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
	view.draw_rect(Rect2(origin-Vector2(8,5),Vector2(width+16.,height+10.)),INK)
	view.draw_string(view.font,origin+Vector2(0,view.font.get_ascent(font_size)),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,GOLD)

static func visible_x(view, x: float, margin: float) -> bool:
	return x >= float(view.camera_x) - margin and x < float(view.camera_x) + float(view.scene_w) + margin

static func draw_floor(view) -> void:
	var y: float = view.at(Vector2.ZERO).y
	var width := float(view.scene_w)
	view.draw_rect(Rect2(0, y, width, maxf(22., float(view.scene_h) - y)), Color("14283e"))
	view.draw_rect(Rect2(0, y, width, 26), Color("1b3449"))
	view.draw_line(Vector2(0, y), Vector2(width, y), CHALK, 2.)
	view.draw_line(Vector2(0, y + 6.), Vector2(width, y + 6.), FRAME)
	view.draw_line(Vector2(0, y + 25.), Vector2(width, y + 25.), Color("233e54"))
	var left := floori(float(view.camera_x) / 24.) * 24
	for x in range(left, left + ceili(width) + 24, 24):
		var p: Vector2 = view.at(Vector2(x, 0.))
		stroke(view, p, [Vector2(-8, 23), Vector2(4, 10)], Color("45657a"), 1.)
		if x % 96 == 0:
			view.draw_line(p + Vector2(0, 22), p + Vector2(0, 34), GRAPHITE)
			view.draw_rect(Rect2(p + Vector2(3, 29), Vector2(7, 2)), GRAPHITE)

static func draw_platform(view, rect: Rect2, beam: bool) -> void:
	view.draw_rect(rect, Color("233d51"))
	view.draw_rect(rect.grow(-3), Color("162d42"), false, 1.)
	view.draw_rect(rect, FRAME, false, 2.)
	var y := rect.end.y if beam else rect.position.y
	view.draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), CHALK, 2.)
	var origin := rect.position
	for x in range(10, floori(rect.size.x) - 10, 20):
		stroke(view, origin + Vector2(x, 4), [Vector2(-5, 8), Vector2(6, 0)], GRAPHITE)
	for x in [rect.position.x + 5, rect.end.x - 7]:
		view.draw_rect(Rect2(x, rect.position.y + 5, 3, 3), GOLD if beam else FRAME)
		if beam:
			view.draw_line(Vector2(x + 2, rect.position.y + 14), Vector2(x + 2, rect.end.y - 4), GRAPHITE)
	if beam:
		view.draw_line(rect.get_center() + Vector2(-24, 0), rect.get_center() + Vector2(24, 0), GRAPHITE)
		var bottom := Vector2(rect.get_center().x, rect.end.y - 8.)
		for x in [-28., 0., 28.]: arrow(view, bottom + Vector2(x, -12.), bottom + Vector2(x, 0.), CHALK)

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
	var size:=144.
	var body := Rect2(-size*.5,-size*ELDER_FLOOR/ELDER_CELL,size,size)
	view.draw_rect(Rect2(ground + Vector2(-45, -4), Vector2(86, 2)), Color("112538"))
	view.draw_rect(Rect2(ground + Vector2(-34, -6), Vector2(68, 2)), Color("112538"))
	view.draw_set_transform(ground)
	view.draw_texture_rect_region(elder_texture(), body, Rect2(cell * ELDER_CELL, 0, ELDER_CELL, ELDER_CELL),Color.WHITE,false,true)
	view.draw_set_transform(Vector2.ZERO)

static func draw_marker(view, p: Vector2, accent: bool) -> void:
	var ink := GOLD if accent else CHALK
	view.draw_circle(p + Vector2(0, -10), 2., ink)
	stroke(view, p, [Vector2(-7, -3), Vector2(0, 4), Vector2(7, -3)], ink, 2.)
	stroke(view, p, [Vector2(-5, 5), Vector2(0, 10), Vector2(5, 5)], FRAME, 1.)

static func draw_throw_strip(view, p: Vector2) -> void:
	view.draw_rect(Rect2(p + Vector2(-30, -9), Vector2(60, 8)), Color("ac8a5b", .25))
	stroke(view, p, [Vector2(-30, -12), Vector2(-30, -2), Vector2(30, -2), Vector2(30, -12)], GOLD, 2.)
	for x in [-17, -2, 13]:
		stroke(view, p, [Vector2(x, -4), Vector2(x + 7, -10)], FRAME)
	arrow(view, p + Vector2(-13, -21), p + Vector2(19, -21), GOLD)

static func target(view, enemy: Dictionary) -> void:
	var center: Vector2 = view.at(Vector2(float(enemy.x), float(enemy.y) - 30.))
	var style: String = str(enemy.get("practice_style", ""))
	var broken: bool = bool(enemy.defeated)
	var ink := Color("8199ac") if broken else CHALK
	if broken:
		stroke(view, center, [Vector2(-20, 28), Vector2(-6, 24), Vector2(3, 27), Vector2(13, 23), Vector2(20, 27)], ink, 2.)
		return
	if float(enemy.y) < -30.:
		stroke(view, center, [Vector2(0, -21), Vector2(0, -62)], GRAPHITE, 2.)
	else:
		stroke(view, center, [Vector2(-14, 29), Vector2(0, 11), Vector2(14, 29)], FRAME, 2.)
		view.draw_line(center + Vector2(-21, 29), center + Vector2(21, 29), GRAPHITE)
	if style in ["melee", "roll", "flame_dash"]:
		var pads := Rect2(center - Vector2(10, 12), Vector2(20, 27))
		view.draw_rect(pads, Color("5e594c"))
		view.draw_rect(pads, GOLD, false, 2.)
		view.draw_circle(center + Vector2(0, -19), 6., GOLD, true, 2.)
		for y in [-6., 3., 8.]:
			stroke(view, center, [Vector2(-7, y), Vector2(7, y - 3.)], CHALK)
	else:
		view.draw_circle(center, 19., Color("25485b"))
		view.draw_circle(center, 18., ink, false, 2.)
		view.draw_circle(center, 12., FRAME, false, 1.)
		view.draw_circle(center, 6., ink, false, 2.)
		view.draw_rect(Rect2(center - Vector2(2, 2), Vector2(4, 4)), GOLD)
	if style == "practice_grenade":
		var ground := center + Vector2(0, 30)
		for x in range(-72, 73, 12):
			stroke(view, ground, [Vector2(x, -4), Vector2(x + 5, -7)], GOLD)
		stroke(view, ground, [Vector2(-74, -15), Vector2(-74, -3), Vector2(-58, -3)], GOLD, 2.)
		stroke(view, ground, [Vector2(74, -15), Vector2(74, -3), Vector2(58, -3)], GOLD, 2.)

static func draw_bench(view) -> void:
	var p: Vector2 = view.at(Vector2(CampaignWorkshop.WORKBENCH, 0))
	view.draw_rect(Rect2(p + Vector2(-54, -56), Vector2(108, 12)), Color("344c5b"))
	view.draw_rect(Rect2(p + Vector2(-54, -56), Vector2(108, 12)), FRAME, false, 2.)
	stroke(view, p, [Vector2(-50, 0), Vector2(-43, -44), Vector2(43, -44), Vector2(50, 0)], FRAME, 3.)
	stroke(view, p, [Vector2(-47, -18), Vector2(47, -18)], GRAPHITE, 2.)
	stroke(view, p, [Vector2(19, -56), Vector2(17, -86), Vector2(33, -91), Vector2(38, -78)], CHALK, 2.)
	view.draw_rect(Rect2(p + Vector2(30, -78), Vector2(17, 4)), GOLD)
	view.draw_polygon(PackedVector2Array([p + Vector2(32,-74), p + Vector2(44,-74), p + Vector2(50,-56), p + Vector2(17,-56)]), PackedColorArray([Color("efd097", .12)]))
	view.draw_rect(Rect2(p + Vector2(-28, -62), Vector2(38, 6)), GRAPHITE)
	view.draw_line(p + Vector2(-28, -62), p + Vector2(10, -62), CHALK)

static func draw_beacon(view, exit_x: float, active: bool) -> void:
	var p: Vector2 = view.at(Vector2(exit_x, 0))
	var ink := GOLD if active else FRAME
	view.draw_rect(Rect2(p + Vector2(-44, -110), Vector2(88, 110)), Color("1a3045"))
	stroke(view, p, [Vector2(-45, 0), Vector2(-45, -102), Vector2(-31, -116), Vector2(31, -116), Vector2(45, -102), Vector2(45, 0)], ink, 3.)
	stroke(view, p, [Vector2(-38, 0), Vector2(-38, -98), Vector2(-27, -109), Vector2(27, -109), Vector2(38, -98), Vector2(38, 0)], GRAPHITE)
	stroke(view, p, [Vector2(-53, 0), Vector2(53, 0)], ink, 3.)
	var lantern := p + Vector2(0, -77)
	var body := Rect2(lantern - Vector2(11, 12), Vector2(22, 26))
	view.draw_rect(body, Color("6e614c") if active else Color("2b4658"))
	view.draw_rect(body, ink, false, 2.)
	view.draw_rect(Rect2(lantern - Vector2(2, 8), Vector2(4, 16)), ink)
	stroke(view, lantern, [Vector2(-14, 16), Vector2(14, 16)], ink, 2.)
	stroke(view, lantern, [Vector2(-10, -13), Vector2(-5, -19), Vector2(5, -19), Vector2(10, -13)], ink, 2.)
	arrow(view, p + Vector2(-13, -31), p + Vector2(15, -31), ink)

static func panel_art(view, p: Vector2, key: String, active: bool) -> void:
	var ink := Color("d9e7e7", .64) if active else Color("9bb2bf", .39)
	var edge := Color("8fb6cc", .44) if active else Color("7d9eb1", .2)
	var bounds := Rect2(p - Vector2(89, 12), Vector2(178, 112))
	view.draw_rect(bounds, Color("14263b", .42))
	view.draw_rect(bounds, edge, false, 1.)
	for x in [-89., 89.]:
		for y in [-12., 100.]:
			stroke(view, p + Vector2(x, y), [Vector2(-4, 0), Vector2(4, 0)], edge)
			stroke(view, p + Vector2(x, y), [Vector2(0, -4), Vector2(0, 4)], edge)
	var o := p + Vector2(0, 44)
	match key:
		"jump":
			stroke(view, o, [Vector2(-61, 25), Vector2(-22, 25), Vector2(-22, 10), Vector2(15, 10), Vector2(15, -7), Vector2(62, -7)], ink, 2.)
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
			view.draw_circle(point, 16., ink, false, 2.)
			view.draw_circle(point, 7., ink, false, 1.)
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
