class_name CampaignShoreTurretArt
extends RefCounted

## Six live poses per shell condition, two contact sparks, seven destruction poses.
const ATLAS_PATH := "res://assets/m1-shore-turret.png"
const CELL := Vector2(168., 114.)
const ART_SCALE := 2
const ORIGIN := Vector2(84., 99.)
const IMPACT_WINDOW := Rect2(-16., -14., 34., 25.)
const DESTROYED_ROW := 2
const WRECK_FRAME := 6
const DESTRUCTION_CEL_SECONDS := .075

static func frame(turret: Dictionary, animated: bool) -> Vector2i:
	if bool(turret.active):
		var cell := WRECK_FRAME
		if animated:
			cell = clampi(floori(float(turret.get("changed", 9.)) / DESTRUCTION_CEL_SECONDS), 0, WRECK_FRAME)
		return Vector2i(cell, DESTROYED_ROW)
	var row := 0 if int(turret.get("hp", 2)) > 1 else 1
	var recoil := float(turret.get("recoil", 0.))
	if recoil > 0.:
		return Vector2i(4 if recoil > .15 or not animated else 5, row)
	if CampaignContent.turret_warning(turret):
		if not animated:
			return Vector2i(3, row)
		var warning_start := CampaignContent.TURRET_CYCLE - CampaignContent.TURRET_WARNING
		var clock := fposmod(float(turret.get("clock", 0.)), CampaignContent.TURRET_CYCLE)
		var progress := (clock - warning_start) / CampaignContent.TURRET_WARNING
		return Vector2i(1 + clampi(floori(progress * 3.), 0, 2), row)
	return Vector2i(0, row)

static func draw(v, turret: Dictionary, animated: bool) -> void:
	var foot := Vector2(float(turret.x), float(turret.y))
	var source := Rect2(Vector2(frame(turret, animated)) * CELL, CELL)
	var facing := -1. if int(turret.get("facing", 1)) < 0 else 1.
	v.draw_set_transform(v.at(foot), 0., Vector2(facing, 1.))
	v.draw_texture_rect(RunnerSourcePixels.render_cell(ATLAS_PATH, Rect2i(source.position * ART_SCALE, source.size * ART_SCALE)), Rect2(-ORIGIN, CELL), false)
	v.draw_set_transform(Vector2.ZERO)
	if CampaignContent.turret_warning(turret):
		var muzzle: Vector2=v.at(CampaignContent.turret_muzzle(turret)).round()
		var remaining:=CampaignContent.TURRET_CYCLE-fposmod(float(turret.clock),CampaignContent.TURRET_CYCLE)
		var span:=3.+floorf(4.*(1.-remaining/CampaignContent.TURRET_WARNING)) if animated else 5.
		v.draw_circle(muzzle,span+2.,Color("6b3027"))
		v.draw_circle(muzzle,span,Color("ed8840"))
		v.draw_rect(Rect2(muzzle-Vector2(2,2),Vector2(4,4)),Color("fff6bf"))
	var hurt := float(turret.get("hurt", 0.))
	if bool(turret.active) or hurt <= 0.:
		return
	var impact: Variant = turret.get("impact", Vector2.INF)
	if not impact is Vector2 or not impact.is_finite():
		impact = foot + Vector2(0., -56.)
	var direction := -1. if impact.x < foot.x else 1.
	var spark_cell := Vector2(6., 0. if hurt > .10 or not animated else 1.)
	var spark_source := Rect2(spark_cell * CELL + ORIGIN + IMPACT_WINDOW.position, IMPACT_WINDOW.size)
	v.draw_set_transform(v.at(impact), 0., Vector2(direction, 1.))
	v.draw_texture_rect(RunnerSourcePixels.render_cell(ATLAS_PATH, Rect2i(spark_source.position * ART_SCALE, spark_source.size * ART_SCALE)), IMPACT_WINDOW, false)
	v.draw_set_transform(Vector2.ZERO)
