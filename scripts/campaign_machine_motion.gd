class_name CampaignMachineMotion
extends RefCounted

# Source coordinates use each machine's registered display size, facing left.
# The spokes turn inside the brass rim. The hull and its waterline stay rigid.
const HUBS := [Vector2(164,78),Vector2(165,77),Vector2(179,77)]
const RADIUS := 21.
const SIDES := 32

# Cache the disc and per-cell texture coordinates, never the sheet itself.
# The pivot rotates as a draw transform, including mirrored movement.
static var rim:=PackedVector2Array()
static var wheel_uv: Dictionary={}

static func wheel(view, pose: Dictionary, enemy: Dictionary, phase: int, foot: Vector2, direction: int, tint: Color) -> void:
	if phase==3 or not view.host.motion_enabled or view.host.options.reduced_motion:return
	var turn:=float(enemy.get("drive_angle",0.))
	if is_zero_approx(turn):return
	var slot: AtlasTexture=pose.texture
	var center: Vector2=HUBS[phase]
	if rim.is_empty():
		for i in SIDES:rim.append(Vector2.from_angle(TAU*i/SIDES)*RADIUS)
	if not wheel_uv.has(slot.region):
		var coords:=PackedVector2Array()
		var density:=slot.region.size/Vector2(pose.size)
		for spoke in rim:
			coords.append((slot.region.position+(center+spoke)*density)/slot.atlas.get_size())
		wheel_uv[slot.region]=coords
	var facing:=Vector2(direction,1.)
	var pivot: Vector2=view.at(foot)+(Vector2(pose.offset).round()+center)*facing
	view.draw_set_transform(pivot,turn*direction,facing)
	view.draw_colored_polygon(rim,tint,wheel_uv[slot.region],slot.atlas)
	view.draw_set_transform(Vector2.ZERO)

# Horizontal cuts through the gaps between shoes in the resting drawing.
# Each foot takes load for half a cycle, then lifts and travels forward.
const LEGS := {
	"borer": [85, 111, 146, 184, 217, 252],
	"patrol": [86, 80, 115, 151, 183, 214],
	"current_guard": [114, 140, 184, 230, 270, 299],
	"drill_guard": [123, 121, 170, 215, 264, 314],
}
const HINGES := {"glider":Vector2(196,48), "terrace_guard":Vector2(217,78)}
const STRIDE := 24.

static func advance(e: Dictionary, delta_x: float) -> void:
	var travel: float=-int(e.facing)*delta_x
	if e.kind=="sweeper":
		e.drive_angle=fposmod(float(e.get("drive_angle",0.))+travel/24.,TAU)
	elif absf(travel)>.001:
		e.foot_cycle=fposmod(float(e.get("foot_cycle",0.))-travel/STRIDE,1.)
	e.stepping=absf(travel)>.001

static func strip_frame(e: Dictionary, phase: int, count: int) -> int:
	var progress:=0.
	match phase:
		0:
			# All other parts are articulated around an undistorted chassis.
			return 0
		1:
			var timing:=CampaignEnemies.timing_for(e)
			progress=1.-float(e.windup)/float(timing.windup)
		2:
			progress=1.-float(e.get("flash",0.))/.45
		3:
			progress=float(e.get("dead_age",0.))/.65
	return clampi(floori(progress*count),0,count-1)

static func draw(view, e: Dictionary, p: Vector2, direction: int, tint: Color, phase: int) -> void:
	var mini:=bool(e.mini)
	var kind:=str(e.get("mini_role","current_guard")) if mini else str(e.kind)
	var key:="mini-bosses" if mini else "heavy-machines"
	var index: int=["current_guard","terrace_guard","drill_guard"].find(kind) if mini else CampaignContent.HEAVIES.find(kind)
	var family: Dictionary=CampaignCatalog.COLOR_PASS.data.atlases[key].families[index]
	var frame:=strip_frame(e,phase,family.cells[phase].size())
	var pose: Dictionary=view.catalogue.pose(key,index*4+phase,frame)
	var moving: bool=view.host.motion_enabled and not view.host.options.reduced_motion
	var origin: Vector2=view.at(p)+Vector2(pose.offset)*Vector2(direction,1.)
	if phase==0 and moving and LEGS.has(kind) and bool(e.get("stepping",false)):
		walk(view,pose,origin,direction,tint,LEGS[kind],float(e.foot_cycle))
	elif phase==0 and moving and HINGES.has(kind):
		flap(view,pose,origin,direction,tint,HINGES[kind],float(e.age))
	else:
		view.draw_pose(pose,p,direction,1.,tint)
		if kind=="sweeper":wheel(view,pose,e,phase,p,direction,tint)

static func piece(view, pose: Dictionary, rect: Rect2, tint: Color) -> void:
	var slot: AtlasTexture=pose.texture
	var density:=slot.region.size/Vector2(pose.size)
	var source:=Rect2(slot.region.position+rect.position*density,rect.size*density)
	view.draw_texture_rect_region(slot.atlas,rect,source,tint)

static func walk(view, pose: Dictionary, origin: Vector2, direction: int, tint: Color, cuts: Array, cycle: float) -> void:
	var size: Vector2=pose.size
	var hip:=float(cuts[0])
	var flip:=Vector2(direction,1.)
	view.draw_set_transform(origin,0.,flip)
	piece(view,pose,Rect2(0,hip,cuts[1],size.y-hip),tint)
	piece(view,pose,Rect2(cuts[-1],hip,size.x-cuts[-1],size.y-hip),tint)
	for i in 4:
		var u:=fposmod(cycle+float(i%2)*.5,1.)
		var swing:=maxf(0.,u*2.-1.)
		var dx:=STRIDE*(u-.25-smoothstep(0.,1.,swing))
		var lift:=sin(PI*swing)*5.
		var offset:=Vector2(dx,-lift).round()
		var rect:=Rect2(cuts[i+1],hip-3.,cuts[i+2]-cuts[i+1],size.y-hip+3.)
		view.draw_set_transform(origin+offset*flip,0.,flip)
		piece(view,pose,rect,tint)
	view.draw_set_transform(origin,0.,flip)
	piece(view,pose,Rect2(0,0,size.x,hip),tint)
	view.draw_set_transform(Vector2.ZERO)

static func flap(view, pose: Dictionary, origin: Vector2, direction: int, tint: Color, hinge: Vector2, age: float) -> void:
	var size: Vector2=pose.size
	var flip:=Vector2(direction,1.)
	var bottom:=hinge.y+32.
	var angle:=sin(floorf(age*16.)*TAU/8.)*.15
	var rotation:=angle*direction
	var pin:=origin+hinge*flip
	view.draw_set_transform(pin-(hinge*flip).rotated(rotation),rotation,flip)
	piece(view,pose,Rect2(hinge.x-3.,0,size.x-hinge.x+3.,bottom),tint)
	view.draw_set_transform(origin,0.,flip)
	piece(view,pose,Rect2(0,0,hinge.x+2.,bottom),tint)
	piece(view,pose,Rect2(0,bottom,size.x,size.y-bottom),tint)
	view.draw_set_transform(Vector2.ZERO)
