class_name CampaignMachineMotion
extends RefCounted

# Source coordinates use each machine's registered display size, facing left.
# The spokes turn inside the brass rim. The hull and its waterline stay rigid.
const HUBS := [Vector2(164,78),Vector2(165,77),Vector2(179,77)]
const RADIUS := 21.
const SIDES := 32

static func wheel(view, pose: Dictionary, enemy: Dictionary, phase: int, foot: Vector2, direction: int, tint: Color) -> void:
	if phase==3 or not view.host.motion_enabled or view.host.options.reduced_motion:return
	var turn:=float(enemy.get("drive_angle",0.))
	if is_zero_approx(turn):return
	var slot: AtlasTexture=pose.texture
	var center: Vector2=HUBS[phase]
	var vertices:=PackedVector2Array()
	var uv:=PackedVector2Array()
	for i in SIDES:
		var spoke:=Vector2.from_angle(TAU*i/SIDES)*RADIUS
		vertices.append(center+spoke)
		var pixel: Vector2=slot.region.position+(center+spoke.rotated(-turn))*slot.region.size/Vector2(pose.size)
		uv.append(pixel/slot.atlas.get_size())
	var facing:=Vector2(direction,1.)
	view.draw_set_transform(view.at(foot)+Vector2(pose.offset)*facing,0.,facing)
	view.draw_colored_polygon(vertices,tint,uv,slot.atlas)
	view.draw_set_transform(Vector2.ZERO)
