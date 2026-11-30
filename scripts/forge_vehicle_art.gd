class_name ForgeVehicleArt
extends RefCounted

const DATA = preload("res://assets/FORGE-VEHICLES-PROVENANCE.json")
const TURRETS = preload("res://assets/M1-VEHICLE-TURRETS.json")
## Centres of the visible near lips in the original cels, in source pixels.
const PILOT_LIPS := {
	"shell": [Vector2(91,74),Vector2(95,74),Vector2(97,75),Vector2(97,75),Vector2(97,76),Vector2(97,76)],
	"wind": [Vector2(86,71),Vector2(90,71),Vector2(89,71),Vector2(90,71),Vector2(90,72),Vector2(89,73)],
	"drill": [Vector2(85,56),Vector2(88,57),Vector2(87,57),Vector2(90,57),Vector2(91,58),Vector2(88,57)],
	"skimmer": [Vector2(72,91),Vector2(71,85),Vector2(73,81),Vector2(74,77),Vector2(73,86),Vector2(74,91)],
}
const SHAKEN_LIPS := {
	"shell": [Vector2(91,70),Vector2(93,67),Vector2(94,58),Vector2(97,66),Vector2(94,68),Vector2(95,72)],
	"wind": [Vector2(88,70),Vector2(89,69),Vector2(95,64),Vector2(91,71),Vector2(93,75),Vector2(95,76)],
	"drill": [Vector2(85,58),Vector2(91,57),Vector2(92,56),Vector2(97,47),Vector2(94,60),Vector2(92,58)],
}
const BOARD_OVER_LIP := .64
const SKIMMER_WRECK_PATH := "res://assets/m1-skimmer-wreck.png"
const SKIMMER_WRECK_CELL := Vector2(144.,92.)
const SKIMMER_WRECK_FOOT := Vector2(74.,90.)
# 0.40.0: Process-wide shared cache avoids repeated pixel-by-pixel turret polygon cuts in WebAssembly.
static var images: Dictionary = {}
static var cache: Dictionary = {}
static var split_cache: Dictionary = {}
static var skimmer_wreck_frames: Dictionary = {}

static func mounted_phase(kind: String, phase: int) -> int:
	var count: int=DATA.data.types[kind].frames.size()
	# Firing is provided by the independent rotating source barrel. The old
	# baked horizontal flash/deployed barrel must not remain on the hull.
	if phase==1:return 0
	return phase if phase<count else 0

static func pilot_lip(kind: String,phase: int,frame: int,target_height: float) -> Vector2:
	phase=mounted_phase(kind,phase)
	var metrics:=anchors(kind,phase,frame,target_height)
	var cel: Dictionary=DATA.data.types[kind].frames[phase][metrics.frame]
	var lip: Vector2=(SHAKEN_LIPS if phase==2 else PILOT_LIPS)[kind][metrics.frame]
	return (lip-Vector2(float(cel.origin[0]),float(cel.origin[1])))*float(metrics.scale)

static func pilot_body_y(standing: Dictionary) -> float:
	# Make the base of the full-size portrait sit inside the rim, with legs
	# and lower torso behind the hull. The eye/tail scale does not change.
	return float(standing.height)*.32

static func embark_body(outside: Vector2,lip: Vector2,height: float,seated_y: float,progress: float) -> Vector2:
	var climb:=clampf(progress/BOARD_OVER_LIP,0.,1.)
	var over:=lip-Vector2(0.,height*.12)
	var body:=outside.lerp(over,smoothstep(0.,1.,climb))
	body.y-=sin(climb*PI)*height*.45
	return body.lerp(lip+Vector2(0.,seated_y),smoothstep(BOARD_OVER_LIP,1.,progress))

static func pilot_slice(pose: Dictionary,foot_to_lip: float) -> Rect2:
	var pixels:=Vector2(pose.texture.get_size())
	var offset_y: float=roundf(float(pose.offset.y))
	var height: float=(foot_to_lip-offset_y)*pixels.y/float(pose.size.y)
	return Rect2(Vector2.ZERO,Vector2(pixels.x,clampf(height,0.,pixels.y)))

static func skimmer_wreck_pose(frame: int,target_height: float) -> Dictionary:
	frame=clampi(frame,0,5)
	if not skimmer_wreck_frames.has(frame):
		var atlas:=AtlasTexture.new()
		atlas.atlas=load(SKIMMER_WRECK_PATH)
		atlas.region=Rect2(Vector2(float(frame)*SKIMMER_WRECK_CELL.x,0.),SKIMMER_WRECK_CELL)
		atlas.filter_clip=true
		skimmer_wreck_frames[frame]=atlas
	var factor: float=float(anchors("skimmer",0,0,target_height).scale)
	return {"texture":skimmer_wreck_frames[frame],"offset":-SKIMMER_WRECK_FOOT*factor,
		"size":SKIMMER_WRECK_CELL*factor,"vehicle_growth":1.,"source_key":"forge-vehicle-skimmer-wreck",
		"source_phase":3,"source_frame":frame}

static func aim_anchors(kind: String, phase: int=0, frame: int=0, target_height: float=0.) -> Dictionary:
	phase=mounted_phase(kind,phase)
	var metrics:=anchors(kind,phase,frame,target_height)
	frame=int(metrics.frame)
	var f: Dictionary=DATA.data.types[kind].frames[phase][frame]
	var gun: Dictionary=TURRETS.data.types[kind].frames[phase][frame]
	if not bool(gun.can_fire):metrics.can_fire=false;return metrics
	var pivot:=Vector2(float(gun.pivot[0]),float(gun.pivot[1]))
	var tip:=Vector2(float(gun.muzzle[0]),float(gun.muzzle[1]))
	var origin:=Vector2(float(f.origin[0]),float(f.origin[1]))
	metrics.pivot_local=(pivot-origin)*float(metrics.scale)
	metrics.barrel_length=pivot.distance_to(tip)*float(metrics.scale)
	# Turret art is canonical right-facing; its world angle is applied by view.
	metrics.muzzle_local=metrics.pivot_local+Vector2.RIGHT*float(metrics.barrel_length)
	metrics.source_facing=int(gun.source_facing)
	return metrics

func split_pose(kind: String, phase: int, frame: int, target_height: float=0.) -> Dictionary:
	phase=mounted_phase(kind,phase)
	var metrics:=aim_anchors(kind,phase,frame,target_height)
	frame=int(metrics.frame)
	var key:=kind+":"+str(phase)+":"+str(frame)+":"+str(target_height)
	if split_cache.has(key):return split_cache[key]
	var original:=pose(kind,phase,frame,target_height)
	if not bool(metrics.can_fire):return {"hull":original,"turret":{},"anchors":metrics}
	var f: Dictionary=DATA.data.types[kind].frames[phase][frame]
	var gun: Dictionary=TURRETS.data.types[kind].frames[phase][frame]
	var cut: Array=gun.cut
	var source_rect:=Rect2i(int(cut[0]),int(cut[1]),int(cut[2]-cut[0]),int(cut[3]-cut[1]))
	var polygon:=PackedVector2Array()
	for point in gun.polygon:polygon.append(Vector2(float(point[0]),float(point[1])))
	var pixels: Image=original.texture.get_image()
	var hull: Image=pixels.duplicate()
	var turret:=Image.create_empty(source_rect.size.x+4,source_rect.size.y+4,false,Image.FORMAT_RGBA8)
	var source_offset:=Vector2i(int(f.bounds[0])-2,int(f.bounds[1])-2)
	for y in source_rect.size.y:
		for x in source_rect.size.x:
			var source_pixel:=source_rect.position+Vector2i(x,y)
			if not Geometry2D.is_point_in_polygon(Vector2(source_pixel)+Vector2(.5,.5),polygon):continue
			var at:=source_pixel-source_offset
			if at.x<0 or at.y<0 or at.x>=pixels.get_width() or at.y>=pixels.get_height():continue
			turret.set_pixel(x+2,y+2,pixels.get_pixelv(at));hull.set_pixelv(at,Color.TRANSPARENT)
	var pivot:=Vector2(float(gun.pivot[0]),float(gun.pivot[1]))
	var offset: Vector2=Vector2(source_rect.position)-Vector2(2,2)-pivot
	if int(gun.source_facing)<0:
		turret.flip_x();offset.x=-offset.x-turret.get_width()
	var body: Dictionary=original.duplicate();body.texture=ImageTexture.create_from_image(hull);body.source_key="m1-vehicle-hull-"+kind
	var cannon: Dictionary={"texture":ImageTexture.create_from_image(turret),"offset":offset*float(metrics.scale),"size":turret.get_size()*float(metrics.scale),"muzzle_local":Vector2.RIGHT*float(metrics.barrel_length),"rotation":-float(gun.get("axis_radians",0.)),"source_key":"m1-vehicle-turret-"+kind,"source_phase":phase,"source_frame":frame}
	split_cache[key]={"hull":body,"turret":cannon,"anchors":metrics,"source_cut":source_rect,"source_polygon":polygon,"source_facing":int(gun.source_facing)}
	return split_cache[key]

func hull_pose(kind: String, phase: int, frame: int, target_height: float=0.) -> Dictionary:
	return split_pose(kind,phase,frame,target_height).hull

func turret_pose(kind: String, phase: int, frame: int, target_height: float=0.) -> Dictionary:
	return split_pose(kind,phase,frame,target_height).turret

static func anchors(kind: String, phase: int = 0, frame: int = 0, target_height: float = 0.) -> Dictionary:
	var data: Dictionary = DATA.data.types[kind]
	phase = phase if phase < data.frames.size() else 0
	frame = clampi(frame, 0, data.frames[phase].size() - 1)
	var f: Dictionary = data.frames[phase][frame]
	var factor: float = float(data.scale) * (target_height / float(data.target_height) if target_height > 0. else 1.)
	var origin := Vector2(float(f.origin[0]), float(f.origin[1]))
	var pivot := Vector2(float(f.barrel_pivot[0]), float(f.barrel_pivot[1]))
	var muzzle := Vector2(float(f.muzzle[0]), float(f.muzzle[1]))
	return {"pivot_local": (pivot - origin) * factor, "muzzle_local": (muzzle - origin) * factor, "barrel_length": pivot.distance_to(muzzle) * factor, "scale": factor, "phase": phase, "frame": frame, "can_fire": phase < 3}

func pose(kind: String, phase: int, frame: int, target_height: float = 0.) -> Dictionary:
	var data: Dictionary = DATA.data.types[kind]
	var metrics := anchors(kind, phase, frame, target_height)
	phase = int(metrics.phase); frame = int(metrics.frame)
	var key := kind + ":" + str(phase) + ":" + str(frame) + ":" + str(target_height)
	if cache.has(key): return cache[key]
	var sheet_image: Image=RunnerSourcePixels.sheet("res://" + str(data.path))
	var f: Dictionary = data.frames[phase][frame]
	var b: Array = f.bounds
	var result := Image.create_empty(int(b[2]) - int(b[0]) + 4, int(b[3]) - int(b[1]) + 4, false, Image.FORMAT_RGBA8)
	for run in RunnerSourcePixels.runs(f):
		result.blit_rect(sheet_image, Rect2i(int(f.rect[0]) + int(run[1]), int(f.rect[1]) + int(run[0]), int(run[2]), 1), Vector2i(int(run[1]) - int(b[0]) + 2, int(run[0]) - int(b[1]) + 2))
	var factor: float = metrics.scale
	cache[key] = {"texture": ImageTexture.create_from_image(result), "offset": Vector2(float(b[0]) - float(f.origin[0]) - 2., float(b[1]) - float(f.origin[1]) - 2.) * factor, "size": result.get_size() * factor, "muzzle_local": metrics.muzzle_local, "pivot_local": metrics.pivot_local, "barrel_length": metrics.barrel_length, "vehicle_growth": 1., "source_key": "forge-vehicle-" + kind, "source_phase": phase, "source_frame": frame}
	return cache[key]
