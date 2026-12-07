class_name ForgeVehicleArt
extends RefCounted

const DATA = preload("res://assets/M1-VEHICLE-CABINS.json")
const FLUTES := preload("res://assets/m1-drill-flutes.png")
const CELL := Vector2(480,330)
const FOOT := Vector2(240,312)
const SOURCE_HEIGHT := 292.
const BARREL_CELL := Vector2(128,128)
const BARREL_PIVOT := Vector2(18,64)
const BARREL_TIP := Vector2(106,64)
const BARREL_ATLAS := "res://assets/m1-vehicle-barrels.png"
const BOARD_OVER_LIP := .57
const PILOT_INSIDE := .89
static var _hull_path := ""
static var _hull_sheet: Texture2D
static var _hull_cels: Dictionary = {}
static var _barrel_sheet: Texture2D
static var _barrel_cels: Dictionary = {}


static func factor(target_height: float = 0.) -> float:
	return (target_height if target_height > 0. else float(DATA.data.target_height)) / SOURCE_HEIGHT


static func _pixel(point: Array) -> Vector2:
	return Vector2(float(point[0]),float(point[1]))


static func _region(path: String, column: int, row: int, size: Vector2) -> AtlasTexture:
	# A route has one vehicle. Release the previous large chassis and all its
	# cell references together when the player carries or discovers another.
	var is_barrel := path == BARREL_ATLAS
	if is_barrel:
		if _barrel_sheet == null: _barrel_sheet = load(BARREL_ATLAS)
	elif _hull_path != path:
		_hull_cels.clear()
		_hull_sheet = load(path)
		_hull_path = path
	var cells := _barrel_cels if is_barrel else _hull_cels
	var key := column + row*4
	if not cells.has(key):
		var region := AtlasTexture.new()
		region.atlas = _barrel_sheet if is_barrel else _hull_sheet
		region.region = Rect2(Vector2(column,row)*size,size)
		region.filter_clip = true
		cells[key] = region
	return cells[key]


static func hatch_lip(kind: String, target_height: float) -> Vector2:
	return (_pixel(DATA.data.types[kind].hatch_lip) - FOOT) * factor(target_height)


static func hatch_cel(progress: float) -> int:
	var opened := minf(smoothstep(0.,.27,progress), 1. - smoothstep(.70,1.,progress))
	var step := roundi(4. * opened)
	return 0 if step == 0 else 11 + step


static func embark_body(outside: Vector2, lip: Vector2, height: float, progress: float) -> Vector2:
	var climb := clampf(progress / BOARD_OVER_LIP, 0., 1.)
	var over := lip - Vector2(0.,height*.12)
	var body := outside.lerp(over, smoothstep(0.,1.,climb))
	body.y -= sin(climb*PI)*height*.45
	return body.lerp(lip+Vector2(0.,height*1.12),smoothstep(BOARD_OVER_LIP,PILOT_INSIDE,progress))


static func aim_anchors(kind: String, phase: int = 0, _frame: int = 0, target_height: float = 0.) -> Dictionary:
	var spec: Dictionary = DATA.data.types[kind]
	var scale_value := factor(target_height)
	var pivot := (_pixel(spec.pivot) - FOOT) * scale_value
	var length := float(spec.mouth_distance) * scale_value
	return {"pivot_local":pivot, "barrel_length":length, "can_fire":phase < 3}


static func _chassis(kind: String, cel: int, target_height: float) -> Dictionary:
	var scale_value := factor(target_height)
	var path := "res://assets/m1-vehicle-%s.png" % kind
	return {
		"texture":_region(path,cel % 4,floori(cel/4.),CELL),
		"size":CELL*scale_value, "offset":-FOOT*scale_value, "vehicle_growth":1.,
		"source_key":"m1-vehicle-"+kind, "source_frame":cel
	}


func pose(kind: String, phase: int, frame: int, target_height: float = 0.) -> Dictionary:
	var cel := clampi(frame,0,5)
	if phase == 3: cel += 6
	elif phase == 2: cel = 6
	return _chassis(kind,cel,target_height)


## Hull cycles keep their phase when the turret fires. The ground stride is
## measured in source pixels so a planted pad cancels world travel at any size.
func driving_pose(kind: String, distance: float, clock: float, moving: bool, reduced: bool, target_height: float) -> Dictionary:
	var source_distance := distance / factor(target_height)
	var frame := 0
	match kind:
		"drill":
			if moving:
				frame = posmod(floori(source_distance / 12.), 12)
				if reduced: frame -= frame % 3
				frame += 16
		"shell":
			frame = posmod(floori(source_distance / (TAU * 39. / 6.)), 6)
		"wind", "skimmer":
			if not reduced:
				frame = posmod(floori(clock * 8.), 6)
	return _chassis(kind,frame,target_height)


func boarding_pose(kind: String, progress: float, target_height: float) -> Dictionary:
	return _chassis(kind,hatch_cel(progress),target_height)


func turret_pose(kind: String, target_height: float = 0.) -> Dictionary:
	var spec: Dictionary = DATA.data.types[kind]
	var scale_value := factor(target_height)
	var gun_scale := Vector2(float(spec.mouth_distance)/(BARREL_TIP.x-BARREL_PIVOT.x),1.) * scale_value
	return {
		"texture":_region(BARREL_ATLAS,int(spec.row),0,BARREL_CELL),
		"offset":-BARREL_PIVOT*gun_scale, "size":BARREL_CELL*gun_scale,
		"muzzle_pixel":BARREL_TIP
	}
