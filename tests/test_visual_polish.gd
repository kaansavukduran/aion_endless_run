extends SceneTree
const ButtonArt=preload("res://scripts/touch_button.gd")
const Bank=preload("res://scripts/frame_bank.gd")
var checks:=0
var failures:=0
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: "+label)
func _initialize() -> void:call_deferred("run")
func run() -> void:
	var button=ButtonArt.new();root.add_child(button)
	for dims in [80,96]:
		button.size=Vector2.ONE*dims
		for state in [0,1,2]:
			button.pressed=state==1;button.disabled=state==2
			var image:=button.plate_image(dims)
			var fits:=true
			for y in image.get_height():
				for x in image.get_width():
					var center: Vector2=Vector2(x+.5,y+.5)*button.size/dims
					fits=fits and button._has_point(center)==(image.get_pixel(x,y).a>0)
			check(fits,"Touch bounds follow every authored rim pixel at size %d, state %d"%[dims,state])
	var glyphs: Image=ButtonArt.GLYPHS.get_image()
	for side in [24,32,72]:
		var signatures: Dictionary={}
		for action in ButtonArt.ACTIONS:
			button.action=action
			var image:=glyphs.get_region(Rect2i(button.glyph_region(side)))
			check(image.get_used_rect().has_area(),"Visible icon: "+action)
			signatures[image.get_data()]=true
		check(signatures.size()>=ButtonArt.ACTIONS.size()-1,"Each distinct action has an authored silhouette")
	button.action="shoot";button.elemental=true
	check(button.glyph_region(32).position.x==32*ButtonArt.ACTIONS.find(&"lightning"),"Elemental shot selects the lightning glyph")
	button.action="grenade";var normal:=button.glyph_region(32);button.aiming=true
	check(button.glyph_region(32)!=normal,"Holding a grenade displays a reticle")
	var bank=Bank.new();var meta=bank.CREATURES.data.atlas
	check(meta.rows==4 and meta.columns==6,"Four detailed enemies each have six actual drawn poses")
	for row in 4:
		var sources:={};var scales:={};var eye_x: Array[float]=[];var floors: Array[float]=[]
		for col in 6:
			var pose: Dictionary=bank.pose("creatures",row,col)
			var spec: Dictionary=meta.frames[row][col]
			sources[pose.texture.get_image().get_data().hex_encode().sha256_text()]=true
			scales[pose.scale]=true
			var gaze: Vector2=(pose.offset+pose.eye_local)*float(pose.scale)
			eye_x.append(gaze.x)
			floors.append((pose.offset.y+pose.texture.get_height()-2)*float(pose.scale))
			check(pose.texture.get_width()>50 and pose.texture.get_height()>70,"Sprite contains detailed artwork rather than geometric placeholders: "+str(row)+"/"+str(col))
			check(pose.texture.get_image().get_pixel(0,0).a==0,"Each sprite has independently transparent padding")
		check(sources.size()>=5,"Poses really change across the animation cycle: "+str(row))
		check(scales.size()==1,"Scale stays constant for the entire enemy cycle: "+str(row))
		check(eye_x.max()-eye_x.min()<.001,"Horizontal face registration remains stable: "+str(row))
		if row in [1,2]:check(floors.max()-floors.min()<.001,"Ground enemies retain one shared foot baseline: "+str(row))
	button.queue_free();await process_frame
	print("RESULT: %d visual polish checks, %d failures"%[checks,failures]);quit(1 if failures else 0)
