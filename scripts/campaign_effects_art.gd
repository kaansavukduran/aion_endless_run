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
	cache[id]={'texture':RunnerSourcePixels.render_texture(result),'offset':Vector2(float(b[0])-float(f.origin[0])-2.,float(b[1])-float(f.origin[1])-2.)*scale,'size':result.get_size()*scale,'source_key':key,'source_row':row,'source_frame':frame}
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

# Impact debris shares the registered fall anchor while keeping each material
# readable at native scale. Two mirrored silhouettes per material are enough.
const DEBRIS_PIXELS := {
	"metal": [
		["   00", "  0330", " 032320", "03222110", " 012110", "  0100", "   0"],
		[" 0000", "032230", "033210", "01210", " 010"],
	],
	"feather": [
		["      00", "    0030", "  003320", "00333220", "0332210", " 01200", "  00"],
		["  00", " 0320", "033220", " 03220", " 012210", "  0110", "   00"],
	],
	"dust": [
		["   000", " 0032200", "033223220", "032222210", " 0111110", "   000"],
		["  000", " 03320", "03222200", "032222210", " 0111110"],
	],
}
const DEBRIS_INK := {
	"metal":{"0":Color("423341"), "1":Color("875857"), "2":Color("c98563"), "3":Color("f4d38b")},
	"feather":{"0":Color("493b56"), "1":Color("6c6584"), "2":Color("a691bd"), "3":Color("d8c6e0")},
	"dust":{"0":Color("534450"), "1":Color("796b6e"), "2":Color("a9947f"), "3":Color("d3bf9d")},
}
static var debris_cels: Dictionary = {}

static func debris_pose(material: String, index: int) -> Texture2D:
	var variant := posmod(index, 2)
	var key := "%s:%d" % [material, variant]
	if not debris_cels.has(key):
		debris_cels[key] = CampaignProjectileArt.texture(DEBRIS_PIXELS[material][variant], DEBRIS_INK[material])
	return debris_cels[key]

static func draw_defeat_burst(view, effect: Dictionary) -> void:
	var point: Vector2 = view.at(effect.p)
	var in_motion: bool = view.host.motion_enabled and not view.host.options.reduced_motion
	var age := clampf(float(effect.age) / float(effect.life), 0., 1.)
	var progress := age if in_motion else .28
	var fade := 1. - smoothstep(.30, 1., age)
	var material: String = effect.material
	for i in range(5 if in_motion else 2):
		var side := -1. if i % 2 == 0 else 1.
		var spread := (5. + float(i) * 5.) * (.55 + progress)
		var peak := float(9 + 6 * (i % 3))
		if material == "metal":
			peak *= 1.55
		var y := -sin(progress * PI) * peak
		if material == "feather":
			y -= float(i % 3) * 4.
		var cent := (point + Vector2(side * spread * float(effect.facing), y)).round()
		var cel := debris_pose(material, i)
		var size := cel.get_size() * (1.35 if material == "dust" else 1.2)
		view.draw_texture_rect(cel, Rect2((cent - size * .5).round(), size.round()), false, Color(1., 1., 1., fade))
		if material == "metal" and in_motion and age < .65:
			var tip := cent + Vector2(side * float(effect.facing) * 7., -3.)
			view.draw_line(cent, tip, Color(Color("f8cb86"), fade), 1.)

const ENERGY_SOURCE := "res://assets/campaign-energy-impacts.png"
const ENERGY_CELL := Vector2i(160, 128)
const ENERGY_FRAME_COUNT := 6
const IMPACT_ROWS := {"vehicle_wreck": 0, "rock": 0, "frog_spit": 1}
const ENERGY_ORIGIN := Vector2(80,66)

static func energy_cel(frame: int, material: String = "") -> Texture2D:
	var column := clampi(frame, 0, ENERGY_FRAME_COUNT - 1)
	var row: int = IMPACT_ROWS.get(material, 2)
	return RunnerSourcePixels.render_cell(ENERGY_SOURCE, Rect2i(Vector2i(column,row)*ENERGY_CELL,ENERGY_CELL))

static func draw_energy_impact(view, blast: Dictionary) -> void:
	var motion: bool = view.host.motion_enabled and not view.host.options.reduced_motion
	var age := clampf(float(blast.age) / maxf(.01, float(blast.get("life", .5))), 0., 1.)
	# Expansion and drift are drawn into the frames at one scale and origin.
	var frame := mini(ENERGY_FRAME_COUNT-1,floori(age*ENERGY_FRAME_COUNT)) if motion else 2
	var material: String = blast.get("kind","")
	var cel := energy_cel(frame,material)
	var scale := float(blast.radius)/72.
	var centre: Vector2 = view.at(blast.p)
	var tint := Color.WHITE if IMPACT_ROWS.has(material) else Color(str(blast.color)).lightened(.38)
	tint.a = 1. - smoothstep(.58,1.,age)
	var origin := (centre-ENERGY_ORIGIN*scale).round()
	var extent := (Vector2(ENERGY_CELL)*scale).round()
	if material=="frog_spit" and int(blast.get("facing",1))<0:
		extent.x=-extent.x
	view.draw_texture_rect(cel,Rect2(origin,extent),false,tint)
