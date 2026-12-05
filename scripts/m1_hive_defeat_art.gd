class_name MissionHiveDefeatArt
extends RefCounted

## Visual-only mechanical failure. Source cels are never bitmap-rotated,
## rescaled per frame, or recentered to their shrinking debris bounds.
const DATA = preload("res://assets/m1-hive-defeat-PROVENANCE.json")
const ATLAS_PATH := "res://assets/m1-hive-defeat.png"
const PARTICLES=preload("res://assets/m1-hive-particles.png")
const PARTICLE_CELL := Vector2(96,80)
enum Particle { SMOKE, HONEY, DUST }
static var _atlas: Texture2D
static var _poses: Dictionary = {}

static func draw_particle(view,kind: int,progress: float,at: Vector2,size: Vector2,opacity: float) -> void:
	var frame:=clampi(floori(progress*4.),0,3)
	var source:=Rect2(Vector2(frame,kind)*PARTICLE_CELL,PARTICLE_CELL)
	var anchor:=Vector2(.5,.95 if kind==Particle.DUST else .5)
	view.draw_texture_rect_region(PARTICLES,Rect2((at-size*anchor).round(),size),source,
		Color(1.,1.,1.,opacity),false,true)

static func support(frame: int) -> float:
	return float(DATA.data.frames[clampi(frame, 0, 11)].support_local) * float(DATA.data.scale)

static func pose(frame: int) -> Dictionary:
	frame = clampi(frame, 0, 11)
	if _poses.has(frame): return _poses[frame]
	if _atlas == null: _atlas = load(ATLAS_PATH) as Texture2D
	var source: Dictionary = DATA.data.frames[frame]
	var r: Array = source.rect
	var pivot := Vector2(float(source.pivot[0]), float(source.pivot[1]))
	var scale: float = DATA.data.scale
	var region := Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))
	var texture := AtlasTexture.new()
	texture.atlas = _atlas
	texture.region = region
	texture.filter_clip = true
	_poses[frame] = {"texture": texture, "offset": -pivot * scale, "size": region.size * scale,
		"source_key": "m1-hive-defeat", "source_frame": frame, "source_row": frame / 4,
		"ground_contact": bool(source.ground_contact), "duration": float(source.duration),
		"phase": str(source.phase), "pivot": pivot, "support_local": support(frame)}
	return _poses[frame]
