extends SceneTree

var checks := 0
var failures := 0

func check(ok: bool,message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: " + message)

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var bank := ForgeVehicleArt.new()
	var view := AionCampaignView.new()
	var height := view.hero_reference_height()*2.
	check(is_equal_approx(height,float(ForgeVehicleArt.DATA.data.target_height)),"Mission vehicles keep the existing twice-Aion world height")
	for kind in CampaignVehicles.TYPES:
		var path := "res://assets/m1-vehicle-%s.png" % kind
		var source := RunnerSourcePixels.sheet(path)
		var neutral := bank.pose(kind,0,0,height)
		var reference := source.get_region(Rect2i((neutral.texture as AtlasTexture).region))
		var bounds := reference.get_used_rect()
		var scale_value := Vector2(neutral.size).y/float(reference.get_height())
		check(bounds.size.y==292 and is_equal_approx(bounds.size.y*scale_value,height),"True painted contour is 292 px tall at the registered size: "+kind)
		check(bounds.end.y==int(ForgeVehicleArt.FOOT.y) and reference.get_pixel(0,0).a==0.,"Transparent cel padding and grounded neutral footprint: "+kind)
		for corner in [Vector2i(5,5),Vector2i(474,324),Vector2i(474,5),Vector2i(5,324)]:
			check(reference.get_pixelv(corner).a==0.,"Actual import keeps transparent exterior, including palette entry 255")
		var detail := reference.duplicate()
		detail.resize(detail.get_width()/2,detail.get_height()/2,Image.INTERPOLATE_NEAREST)
		detail.resize(reference.get_width(),reference.get_height(),Image.INTERPOLATE_NEAREST)
		check(reference.get_data()!=detail.get_data(),"True independently painted native cells for " + kind)
		var motion: Dictionary={}
		var wreck: Dictionary={}
		for frame in 6:
			for phase in [0,1,2,3]:
				var pose := bank.pose(kind,phase,frame,height)
				var art := source.get_region(Rect2i((pose.texture as AtlasTexture).region))
				var ink := art.get_used_rect()
				check(pose.offset==neutral.offset and pose.size==neutral.size and ink.end.y<=int(ForgeVehicleArt.FOOT.y),"Stable registration through drive, impact and breakup: "+kind)
				if phase==0: motion[hash(art.get_data())]=true
				if phase==3: wreck[hash(art.get_data())]=true
		check(motion.size()>=5 and wreck.size()==6,"Mechanical motion and six distinct grounded breakup cels: "+kind)
		check(bank.boarding_pose(kind,0.,height).texture==neutral.texture and bank.boarding_pose(kind,1.,height).texture==neutral.texture,"Parked and occupied shell share the exact same full closed body: "+kind)
		for progress in [.12,.22,.46,.72,.84]:
			var hatch := bank.boarding_pose(kind,progress,height)
			check(hatch.offset==neutral.offset and hatch.texture!=neutral.texture,"Opening only changes the cockpit pose: "+kind)
		var taller := bank.pose(kind,0,0,200.)
		check(is_equal_approx(float(taller.size.y)/float(neutral.size.y),200./height),"Explicit presentation scaling shares a single foot origin")
	# Measure the first opaque pixel on each loaded near pad. During stance
	# its 12-source-pixel step must exactly cancel world travel at this scale.
	var drill_source:=RunnerSourcePixels.sheet("res://assets/m1-vehicle-drill.png")
	var scale_value:=ForgeVehicleArt.factor(height)
	var previous_sole:=0
	for step in 12:
		var travel:=(step+.01)*12.*scale_value
		var gait:=bank.driving_pose("drill",travel,0.,true,false,height)
		check(gait.source_frame==16+step,"Distance selects the registered drill stride")
		check(bank.driving_pose("drill",travel,10.,true,true,height).source_frame==16+step-step%3,"Reduced motion keeps four distinct loaded stances")
		var cel:=drill_source.get_region(Rect2i(gait.texture.region))
		var start:=0 if step<6 else 236
		var end:=220 if step<6 else 480
		var sole:=-1
		for x in range(start,end):
			if cel.get_pixel(x,310).a>.5:
				sole=x
				break
		check(sole>=0 and (step%6==0 or sole+12==previous_sole),"Authored pad is planted in world space on stride %d"%step)
		previous_sole=sole
	check(bank.driving_pose("drill",78.,4.,false,false,height).source_frame==0,"Parked drill stands on four feet")
	check(bank.driving_pose("shell",20.,0.,true,false,height)==bank.driving_pose("shell",20.,10.,true,false,height),"Wheels at rest keep the same angle over time")
	var body_a := bank.pose("shell",0,1)
	var witness: WeakRef = weakref((body_a.texture as AtlasTexture).atlas)
	var tool_a := bank.turret_pose("shell")
	var tool_sheet := (tool_a.texture as AtlasTexture).atlas
	check(bank.pose("shell",0,1).texture==body_a.texture,"Rider, HUD and renderer reuse each vehicle cel")
	body_a.clear()
	var body_b := bank.pose("wind",0,0)
	check(witness.get_ref()==null and ForgeVehicleArt._hull_cels.size()==1,"Changing machines releases the former body sheet and cell cache")
	check(bank.turret_pose("wind").texture.atlas==tool_sheet and body_b.texture.atlas!=tool_sheet,"Four tools share one small independent sheet")
	var outside := Vector2(494.,10.)
	var lip := Vector2(620.,-91.)
	var before := ForgeVehicleArt.embark_body(outside,lip,74.,ForgeVehicleArt.BOARD_OVER_LIP-.0001)
	var after := ForgeVehicleArt.embark_body(outside,lip,74.,ForgeVehicleArt.BOARD_OVER_LIP+.0001)
	check(ForgeVehicleArt.embark_body(outside,lip,74.,0.)==outside and before.distance_to(after)<.1,"Visible climb and descent share a continuous arc")
	check(ForgeVehicleArt.embark_body(outside,lip,74.,1.).y>lip.y+74.,"Entire rider can pass below the hatch and be concealed")
	view.free()
	print("RESULT: %d enclosed vehicle art checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
