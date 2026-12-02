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
	var all: Dictionary = ForgeVehicleArt.DATA.data
	var references := RunnerFrameBank.new()
	var aion := references.pose("gun-run", references.hero_row("aion"), 0)
	check(absf(float(all.aion_reference_height) - float(aion.height)) < .001, "Vehicle scale references actual standing gun-run Aion anatomy")
	var count := 0
	for kind in all.types:
		var data: Dictionary = all.types[kind]
		check(FileAccess.get_sha256("res://" + str(data.path)) == str(data.sha256), "Original vehicle PNG retained: " + kind)
		check(absf(float(data.source_reference_height) * float(data.scale) - 2. * float(aion.height)) < .001, "Neutral complete body is 2 × Aion, not a per-frame bbox renormalization: " + kind)
		var first: Dictionary = data.frames[0][0]
		var expected_core_x: float = (float(first.body_landmark[0]) - float(first.origin[0])) * float(data.scale)
		for phase in data.frames.size():
			for frame in data.frames[phase].size():
				var f: Dictionary = data.frames[phase][frame]
				var pose := bank.pose(kind, phase, frame)
				var metrics := ForgeVehicleArt.anchors(kind, phase, frame)
				count += 1
				check(is_equal_approx(float(metrics.scale), float(data.scale)), "One fixed body scale across all phases: %s/%d/%d" % [kind, phase, frame])
				check(absf(float(f.body_bounds[3]) - float(f.origin[1])) < .001, "Connected anatomical support meets ground; flash is not the reference: %s/%d/%d" % [kind, phase, frame])
				if phase < 3:
					var core_x: float = (float(f.body_landmark[0]) - float(f.origin[0])) * float(data.scale)
					check(absf(core_x - expected_core_x) < .001, "Wheel/gem/hull core is horizontally registered independently of barrel/flash bbox: %s/%d/%d" % [kind, phase, frame])
				else:
					var expected: float = float(first.origin[0]) + float(first.rect[0]) + frame * (887. / 6.)
					check(absf(float(f.origin[0]) + float(f.rect[0]) - expected) < .001, "Collapsed wreck retains authored cell root rather than centring every debris silhouette")
				check(pose.texture.get_width() > 8 and pose.texture.get_height() > 8, "Actual isolated source texture is present")
				check(metrics.muzzle_local.is_finite() and metrics.pivot_local.is_finite() and float(metrics.barrel_length) > 1., "Measured neutral collar/tip are finite and outside barrel pivot")
				check(absf(metrics.muzzle_local.y - metrics.pivot_local.y) < .001, "Straight neutral barrel axis passes through actual measured muzzle")
				for direction in 8:
					var aim := Vector2.RIGHT.rotated(-direction * PI / 4.)
					var tip: Vector2 = metrics.pivot_local + aim * float(metrics.barrel_length)
					check(absf(tip.distance_to(metrics.pivot_local) - float(metrics.barrel_length)) < .001, "All eight normalized aim vectors retain measured barrel length")
	check(count == 84, "Three 24-frame vehicles and one existing 12-frame skimmer; no invented death drawings")
	check(int(ForgeVehicleArt.anchors("skimmer", 3, 0).phase) == 0, "Legacy shell still exposes its original phase metadata")
	var shell := ForgeVehicleArt.anchors("shell")
	check(shell.muzzle_local.y > -60. and shell.muzzle_local.y < -40., "Regresses previous -136 mounted muzzle: shell gun is approximately 51 world pixels above floor")
	check(absf(float(bank.pose("shell", 0, 0, 200.).size.y) / float(bank.pose("shell", 0, 0).size.y) - 200. / float(all.target_height)) < .001, "An explicit alternate target height scales visuals and anchors together")
	for kind in CampaignVehicles.TYPES:
		for phase in [0,1,2]:
			for frame in 6:
				var lip:=ForgeVehicleArt.pilot_lip(kind,phase,frame,float(all.target_height))
				var body:=bank.pose(kind,ForgeVehicleArt.mounted_phase(kind,phase),frame)
				var texture: Texture2D=body.texture
				var art:=RunnerSourcePixels.logical_image(texture)
				var scale: float=Vector2(body.size).y/float(art.get_height())
				var at:=Vector2i(((lip-Vector2(body.offset))/scale).round())
				var opaque:=false
				for y in range(at.y-2,at.y+3):
					for x in range(at.x-2,at.x+3):
						if art.get_pixel(x,y).a>.85:opaque=true
				check(lip.y < -45. and absf(lip.x)<40. and opaque,"Pilot registers to the pixel art seat, above the wheel/foot plane: %s/%d/%d"%[kind,phase,frame])
		check(ForgeVehicleArt.pilot_lip(kind,1,0,200.).is_equal_approx(ForgeVehicleArt.pilot_lip(kind,0,0,200.)),"Firing phase uses the same hatch as the actual mounted hull: "+kind)
	var heroes:=M1HeroArt.new()
	for hero in ["aion","sheep","rabbit","eren","armadillo","frog"]:
		var pilot:=heroes.pose(hero,"idle_fire",0)
		var tuck:=ForgeVehicleArt.pilot_body_y(pilot)
		var portrait:=ForgeVehicleArt.pilot_slice(pilot,-tuck)
		var source_scale: float=Vector2(pilot.size).y/float(pilot.texture.get_height())
		var last_y: float=portrait.end.y*source_scale+roundf(Vector2(pilot.offset).y)
		check(is_equal_approx(last_y,-tuck) and portrait.size.y<pilot.texture.get_height(),"Seated art hides the legs using the fixed hull rim with no rescale: "+hero)
		check(Vector2(pilot.face_local).y<last_y and Vector2(pilot.face_local).y>Vector2(pilot.offset).y,"The approved face remains visible above the near rim: "+hero)
	var outside:=Vector2(494.,10.)
	var lip:=Vector2(620.,-91.)
	var upright:=ForgeVehicleArt.embark_body(outside,lip,74.,24.,0.)
	var settled:=ForgeVehicleArt.embark_body(outside,lip,74.,24.,1.)
	var before:=ForgeVehicleArt.embark_body(outside,lip,74.,24.,ForgeVehicleArt.BOARD_OVER_LIP-.0001)
	var after:=ForgeVehicleArt.embark_body(outside,lip,74.,24.,ForgeVehicleArt.BOARD_OVER_LIP+.0001)
	check(upright==outside and settled==lip+Vector2(0.,24.) and before.distance_to(after)<.1,"Boarding and exit join the actual outside and seated anchors continuously")
	var wreck_cels: Dictionary={}
	var wreck_atlas: Image=RunnerSourcePixels.sheet(ForgeVehicleArt.SKIMMER_WRECK_PATH)
	for frame in 6:
		var wreck:=ForgeVehicleArt.skimmer_wreck_pose(frame,float(all.target_height))
		var region:=Rect2i(frame*144,0,144,92)
		var art:=RunnerSourcePixels.logical_image(wreck.texture)
		check(art.get_data()==wreck_atlas.get_region(region).get_data(),"Wreck texture preserves the registered cel and ground anchor")
		var used:=art.get_used_rect()
		wreck_cels[art.get_data().hex_encode().sha256_text()]=true
		check(wreck.source_frame==frame and wreck.source_phase==3 and used.end.y==int(ForgeVehicleArt.SKIMMER_WRECK_FOOT.y),"Authored skimmer breakup retains its ground anchor: %d"%frame)
	check(wreck_cels.size()==6,"Skimmer collapse advances six distinct wreck poses instead of returning to a pristine hover")
	print("RESULT: %d forge vehicle art checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
