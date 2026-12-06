extends SceneTree

var checks := 0
var failures := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: " + message)

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var bank := ForgeVehicleArt.new()
	for kind in CampaignVehicles.TYPES:
		var sheet := RunnerSourcePixels.sheet("res://assets/m1-vehicle-%s.png" % kind)
		var spec: Dictionary = ForgeVehicleArt.DATA.data.types[kind]
		var pivot_pixel := Vector2i(int(spec.pivot[0]),int(spec.pivot[1]))
		var gun := bank.turret_pose(kind)
		var gun_source := RunnerSourcePixels.sheet(ForgeVehicleArt.BARREL_ATLAS)
		var gun_region := Rect2i((gun.texture as AtlasTexture).region)
		var gun_image := gun_source.get_region(gun_region)
		check(gun_image.get_used_rect().size.x>=96 and gun_image.get_pixelv(Vector2i(ForgeVehicleArt.BARREL_TIP)).a>.9, "New engraved barrel retains its physical muzzle texel: " + kind)
		for phase in [0,1,2]:
			for frame in 6:
				var hull := bank.pose(kind,phase,frame)
				var rect := Rect2i((hull.texture as AtlasTexture).region)
				var bearing := sheet.get_region(Rect2i(rect.position+pivot_pixel-Vector2i(5,5),Vector2i(11,11)))
				check(bearing.get_used_rect().size==Vector2i(11,11) and bearing.get_pixel(5,5).a==1., "Solid chassis bearing remains under the barrel at every angle: " + kind)
				var metrics := ForgeVehicleArt.aim_anchors(kind,phase,frame)
				var pixel_size := Vector2(gun.size)/Vector2(gun_image.get_size())
				var drawn_tip := Vector2(gun.offset)+ForgeVehicleArt.BARREL_TIP*pixel_size
				check(drawn_tip.is_equal_approx(Vector2.RIGHT*float(metrics.barrel_length)), "Source tip and physical gun length agree: " + kind)
				for facing in [-1,1]:
					var socket := (Vector2(pivot_pixel)-ForgeVehicleArt.FOOT)*ForgeVehicleArt.factor()*Vector2(facing,1.)
					for direction in 17:
						var aim := Vector2.from_angle(direction*TAU/17.)
						var tip := socket+drawn_tip.rotated(aim.angle())
						var expected := Vector2(metrics.pivot_local)*Vector2(facing,1.)+aim*float(metrics.barrel_length)
						check(tip.is_equal_approx(expected), "Source bearing/tool follows continuous aim and both body directions")
		check(not ForgeVehicleArt.aim_anchors(kind,3).can_fire,"A destroyed chassis has no functioning turret")
	check(ForgeVehicleArt.aim_anchors("skimmer").pivot_local.x<0.,"Skimmer turret is mounted on its complete rear structure")
	print("RESULT: %d vehicle bearing checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
