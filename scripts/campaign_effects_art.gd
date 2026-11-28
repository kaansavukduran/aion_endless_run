class_name CampaignEffectsArt
extends RefCounted
const DATA=preload('res://assets/CAMPAIGN-EFFECTS.json')
const ROW_SHEETS=preload('res://scripts/campaign_row_sheets.gd')
const LEGACY=['crow','gnome','moth','slime','beetle','wisp','drone','seed','warden']
const METAL_KINDS := ["drone", "seed", "warden", "lantern_scout", "mirror", "siphon", "conductor", "sweeper", "glider", "borer", "patrol"]
const FEATHER_KINDS := ["crow", "moth", "wisp", "kite"]
# 0.41.0: Process-wide shared effects & legacy death cache.
static var cache: Dictionary={}
func pose(key: String,row: int,frame: int) -> Dictionary:
	var id:=key+str(row)+str(frame)
	if cache.has(id):return cache[id]
	var bank: Dictionary=DATA.data.banks[key];var f: Dictionary=bank.frames[row][frame];var b: Array=f.bounds
	var source_row: Dictionary=ROW_SHEETS.entry('legacy-deaths',row) if key=='legacy-deaths' else {}
	var source_origin:=Vector2i(int(source_row.source_crop[0]),int(source_row.source_crop[1])) if key=='legacy-deaths' else Vector2i.ZERO
	var sheet_image: Image=RunnerSourcePixels.sheet('res://'+str(source_row.path if key=='legacy-deaths' else bank.path))
	var result:=Image.create_empty(int(b[2])-int(b[0])+4,int(b[3])-int(b[1])+4,false,Image.FORMAT_RGBA8)
	for run in RunnerSourcePixels.runs(f):result.blit_rect(sheet_image,Rect2i(int(f.rect[0])+int(run[1])-source_origin.x,int(f.rect[1])+int(run[0])-source_origin.y,int(run[2]),1),Vector2i(int(run[1])-int(b[0])+2,int(run[0])-int(b[1])+2))
	var scale: float=bank.scales[row]
	cache[id]={'texture':ImageTexture.create_from_image(result),'offset':Vector2(float(b[0])-float(f.origin[0])-2.,float(b[1])-float(f.origin[1])-2.)*scale,'size':result.get_size()*scale,'source_key':key,'source_row':row,'source_frame':frame}
	return cache[id]
func flag(frame: int) -> Dictionary:return pose('checkpoint-flags',0,posmod(frame,4))
func death(kind: String,frame: int) -> Dictionary:return pose('legacy-deaths',LEGACY.find(kind),clampi(frame,0,5))

static func begin_defeat(w, enemy: Dictionary) -> void:
	var kind: String = enemy.kind
	var flying := CampaignContent.flying(kind)
	var point := Vector2(float(enemy.x), float(enemy.y))
	var material := "metal" if kind in METAL_KINDS else ("feather" if kind in FEATHER_KINDS else "dust")
	if flying:
		enemy.defeat_falling = true
		point.y -= 28.
	elif material == "metal":
		point.y -= 24.
	w.blasts.append({"kind":"defeat_burst", "material":material, "p":point, "age":0., "life":.36, "facing":int(enemy.facing)})

static func flight_fall_y(enemy: Dictionary, age: float) -> float:
	var foot := float(DATA.data.references.get(enemy.kind, {}).get("foot", 0.))
	return float(enemy.y) + foot + age * age * 700.

static func step_defeat(w, enemy: Dictionary, dt: float) -> void:
	var previous: float = enemy.get("dead_age", 0.)
	enemy.dead_age = previous + dt
	if not bool(enemy.get("defeat_falling", false)):
		return
	var x: float = enemy.x
	var from_y := flight_fall_y(enemy, previous)
	var to_y := flight_fall_y(enemy, enemy.dead_age)
	var support: float = w.crossing_floor(x, from_y, to_y, 1., false)
	if not CampaignGround.has_floor(support) or to_y < support:
		return
	enemy.defeat_landing_y = support
	enemy.erase("defeat_falling")
	w.blasts.append({"kind":"defeat_burst", "material":"dust", "p":Vector2(x, support), "age":0., "life":.35, "facing":int(enemy.facing)})
	w.pending_events.append("defeat_landing")

static func defeat_position(w, enemy: Dictionary, point: Vector2) -> Vector2:
	var kind: String = enemy.kind
	var age: float = enemy.get("dead_age", 0.)
	if enemy.has("defeat_landing_y"):
		point.y = float(enemy.defeat_landing_y)
	elif bool(enemy.get("defeat_falling", false)):
		point.y = flight_fall_y(enemy, age)
	elif kind in LEGACY:
		# Old in-progress defeat cels have no landing state in their save.
		var floor: float = w.floor_at(point.x)
		if CampaignContent.flying(kind) and CampaignGround.has_floor(floor):
			point.y = minf(floor, flight_fall_y(enemy, age))
		elif not CampaignContent.flying(kind):
			point.y += minf(0., float(DATA.data.references[kind].foot) + age * age * 700.)
	return point

static func draw_defeat_burst(view, effect: Dictionary) -> void:
	var point: Vector2 = view.at(effect.p)
	var in_motion: bool = view.host.motion_enabled and not view.host.options.reduced_motion
	var progress := clampf(float(effect.age) / float(effect.life), 0., 1.) if in_motion else .28
	var material: String = effect.material
	var shade := Color("372c3f")
	var ink := Color("efbd81") if material == "metal" else (Color("c7b3dd") if material == "feather" else Color("ad9b81"))
	var core := Color("fff0b3") if material == "metal" else ink.lightened(.22)
	shade.a = 1. - progress
	ink.a = shade.a
	core.a = shade.a
	for i in (5 if in_motion else 2):
		var side := -1. if i % 2 == 0 else 1.
		var spread := (8. + float(i) * 6.) * (.55 + progress)
		var lift := float(12 + 5 * (i % 3))
		if material == "metal": lift *= 1.65
		var y := -sin(progress * PI) * lift
		var p := (point + Vector2(side * spread * float(effect.facing), y)).round()
		var size := Vector2(5., 3.)
		if material == "feather":
			p.y -= float(i % 3) * 5.
			size = Vector2(7., 3.) if i % 2 == 0 else Vector2(3., 7.)
		elif material == "dust":
			size = Vector2(7. + float(i % 3) * 2., 4.)
		view.draw_rect(Rect2(p - Vector2(1., 1.), size + Vector2(2., 2.)), shade)
		view.draw_rect(Rect2(p, size), ink)
		view.draw_rect(Rect2(p, Vector2(minf(3., size.x), 1.)), core)
