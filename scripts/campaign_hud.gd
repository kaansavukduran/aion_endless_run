class_name CampaignHUD
extends Control

## A measured copper-and-lantern strip. Every value comes from the active world.
## 0.33.0: Primary/secondary visual hierarchy + dirty-state caching to avoid
## redundant per-frame font measurements and redraws.
var host
var rows: Array[Array] = []
var strip_height := 46.0
var summary := ""
var font: Font
var point_size := 18
var last_health := -1
var damage_flash := 0.0
var last_clock := 0.0
var last_signature: Array = []
var shield_fill := 0
var band_plate: StyleBoxFlat
var band_dark := false
var items: ForgeItemBank
## Layout unit: 1 at the 18-point design size, larger when text grows.
var unit := 1.
var smallest_size := 18
var avatar_side := 36.

func avatar_pose() -> Dictionary:
	return host.view.m1_heroes.pose(host.world.character,"idle_fire",0)

func refresh() -> void:
	if band_plate==null or band_dark!=host.options.dark:
		band_plate=host.options.menu_panel(0)
		band_plate.set_corner_radius_all(0)
		band_plate.set_border_width_all(0)
		band_plate.border_width_bottom=2
		band_dark=host.options.dark
		last_signature.clear()
	items=host.hud_items
	font=host.view.font
	point_size=host.hud_font_size()
	var w: AionCampaignWorld=host.world
	point_size=maxi(1,point_size)
	unit=point_size/18.
	var life_rescued:=w.life_rescues()
	if last_health>=0 and w.hp<last_health:damage_flash=.45
	var dt: float=maxf(0.,w.time-last_clock)
	var prev_flash:=damage_flash
	damage_flash=maxf(0.,damage_flash-dt);last_clock=w.time;last_health=w.hp
	shield_fill=4 if w.shield_ready() else mini(3,floori(w.shield_charge*4./CampaignLives.SHIELD_CHARGE_SECONDS))
	var ridden: bool=bool(w.mount.ridden)
	var vehicle: String=CampaignVehicles.kind(w) if ridden else ""
	var sig: Array=[w.character,w.score,w.attempts_remaining,w.hp,w.grenades,w.weapon,w.ammunition,
		life_rescued,vehicle,int(w.mount.hp),host.view_w,point_size,host.language,shield_fill,font]
	if sig==last_signature and damage_flash<=0. and prev_flash<=0. and not rows.is_empty():
		return
	last_signature=sig
	var active_weapon:=CampaignFieldUI.equipped_weapon(host)
	var life:=CampaignFieldUI.text(host,"life")+" %d/%d"%[w.hp,w.max_hp]
	var reserves:=maxi(0,w.attempts_remaining-1)
	var spare:=CampaignFieldUI.text(host,"reserve")+" %d"%reserves
	var grenades: String=host.t("grenade")+" %d"%w.grenades
	var score: String=host.old("score")+" %05d"%w.score
	var rescue: String=host.t("keepers")+" %d"%life_rescued
	var fields: Array=[
		["life",life],["weapon",active_weapon],["grenade",grenades]]
	var hull := ""
	if ridden:
		hull = "%s %d/%d"%[host.t("vehicle_hull"),int(w.mount.hp),CampaignVehicles.MAX_HP]
		fields.append(["vehicle",hull])
	fields.append_array([["reserve",spare],["score",score],["rescues",rescue]])
	var weapon_icon: Dictionary=host.view.vehicle_pose(vehicle,0,0) if ridden else (items.pose(w.weapon) if w.ammunition>0 else {})
	rows.clear();rows.append([])
	var available: float=host.view_w-maxf(80.,host.touch_target()+16.)
	# The portrait fits a one-row strip, so a taller face never grows the bar.
	avatar_side=minf(36.*unit,maxf(36.,font.get_height(point_size)+7.))
	var used:=avatar_side+12.
	smallest_size=point_size
	for field in fields:
		var secondary: bool=field[0] in ["reserve","score","rescues"]
		var icon: Dictionary=weapon_icon if field[0]=="weapon" else {}
		var value: String=field[1]
		# Secondary values step down only while they stay above the readability floor.
		var size_px:=maxi(maxi(1,point_size-2),host.min_face_size()) if secondary else point_size
		size_px=mini(size_px,point_size)
		smallest_size=mini(smallest_size,size_px)
		var rounds: String=""
		if field[0]=="weapon" and w.ammunition>0 and not ridden:
			rounds=str(w.ammunition)
			value=value.trim_suffix(" · "+rounds)
		var width:=font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x+15.*unit
		var counter_width:=0.
		if not rounds.is_empty():
			counter_width=font.get_string_size(rounds,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x+10.*unit
			width+=counter_width+4.*unit
		if not icon.is_empty():width+=20.*unit
		if (used+width>available or (host.portrait and field[0]=="reserve")) and not rows[-1].is_empty():
			rows.append([]);used=12.
		rows[-1].append({"kind":field[0],"rounds":rounds,"counter_width":counter_width,"text":value,"advance":width,"icon":icon,"font_size":size_px});used+=width
	strip_height=12.+rows.size()*(font.get_height(point_size)+5.)
	size=Vector2(host.view_w,strip_height)
	summary=" · ".join([life,host.t("reserve_lives")+" %d"%reserves,host.t("weapon")+" · "+active_weapon,
		grenades,score,host.t("life_rescues")+" %d"%life_rescued])
	if ridden:summary+=" · "+hull
	if w.hp>0:summary+=" · "+host.t("shield_ready" if shield_fill==4 else "shield_charging")
	queue_redraw()

func _draw() -> void:
	if host==null or font==null:return
	var colors: Dictionary=host.options.colors
	var w: AionCampaignWorld=host.world
	draw_style_box(band_plate,Rect2(Vector2.ZERO,size))
	if damage_flash>0. and not host.options.reduced_motion:draw_rect(Rect2(Vector2.ONE,size-Vector2(2,2)),Color(colors.danger),false,2.)
	var primary_color:=Color(colors.text)
	var muted_color:=Color(colors.muted)
	var y:=7.+font.get_ascent(point_size)
	var icon_side:=19.*unit
	for row_index in rows.size():
		if row_index==1 and host.portrait:
			var divider_y:=y-font.get_ascent(point_size)-3.
			draw_line(Vector2(8.,divider_y),Vector2(size.x-8.,divider_y),Color(colors.raised),1.)
		var x:=avatar_side+12. if row_index==0 else 12.
		for field in rows[row_index]:
			var tint: Color=primary_color
			if (field.kind=="life" and w.hp<=0) or (field.kind=="reserve" and w.attempts_remaining<=1):
				tint=Color(colors.danger)
			elif field.kind=="weapon" and not bool(w.mount.ridden) and w.ammunition>0 and w.ammunition<=5:
				tint=Color(colors.danger)
			elif field.kind=="grenade" and w.grenades<=0:
				tint=muted_color
			elif field.kind in ["reserve","score","rescues"]:
				tint=muted_color
			var icon: Dictionary=field.icon
			var text_x:=x
			if not icon.is_empty():
				var raw: Vector2=icon.texture.get_size()
				var icon_size:=raw*icon_side/maxf(raw.x,raw.y)
				draw_texture_rect(icon.texture,Rect2(Vector2(x-1,y-16.*unit)+(Vector2.ONE*icon_side-icon_size)*.5,icon_size),false)
				text_x+=20.*unit
			draw_string(font,Vector2(text_x,y),field.text,HORIZONTAL_ALIGNMENT_LEFT,-1,int(field.font_size),tint)
			if not str(field.rounds).is_empty():
				var counter_x:=x+float(field.advance)-15.*unit-float(field.counter_width)
				var plate:=Rect2(counter_x,y-font.get_ascent(point_size),float(field.counter_width),font.get_height(point_size))
				draw_rect(plate,Color(colors.raised))
				var ammo_ink:=Color(colors.danger if w.ammunition<=5 else colors.accent)
				draw_line(plate.position,Vector2(counter_x,plate.end.y),ammo_ink,2.)
				draw_string(font,Vector2(counter_x+5.*unit,y),field.rounds,HORIZONTAL_ALIGNMENT_LEFT,-1,int(field.font_size),ammo_ink)
			x+=float(field.advance)
		y+=font.get_height(point_size)+5.
	var pose: Dictionary=avatar_pose()
	var dimensions: Vector2=pose.get("size",pose.texture.get_size()*float(pose.get("scale",1.)))
	var avatar:=avatar_side
	var factor:=minf(avatar/dimensions.x,avatar/dimensions.y)
	draw_texture_rect(pose.texture,Rect2(Vector2(5,5)+(Vector2.ONE*avatar-dimensions*factor)*.5,dimensions*factor),false)
	if w.hp>0:draw_shield(colors)

func shield_rows() -> int:
	return roundi(10.*shield_fill/4.)

func draw_shield(colors: Dictionary) -> void:
	# Ten interior rows leave room above the third quarter until ready.
	var px:=maxf(1.,roundf(avatar_side/36.))
	var origin:=(Vector2(5.,5.)+Vector2.ONE*(avatar_side-10.*px)).round()
	var surface:=Color(colors.surface)
	var rim:=Color(colors.muted)
	var fill:=Color(colors.success if shield_fill==4 else colors.accent)
	draw_rect(Rect2(origin-Vector2.ONE*px,Vector2(14.,15.)*px),surface)
	var rows_full:=shield_rows()
	for row in 13:
		var inset:=clampi(row-7,0,5)
		var start:=origin+Vector2(inset,row)*px
		var width:=(12-2*inset)*px
		draw_rect(Rect2(start,Vector2(width,px)),rim)
		if row>=1 and row<=10:
			draw_rect(Rect2(start+Vector2(px,0),Vector2(width-2.*px,px)),fill if row>10-rows_full else surface)
	if shield_fill==4:
		for point in [Vector2(3,5),Vector2(4,6),Vector2(5,7),Vector2(6,6),Vector2(7,5),Vector2(8,4)]:
			draw_rect(Rect2(origin+point*px,Vector2.ONE*px),surface)
