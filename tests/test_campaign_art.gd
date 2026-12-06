extends SceneTree
var checks:=0
var failures:=0
func check(ok: bool,message: String) -> void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: "+message)
func largest_body(image: Image) -> Rect2i:
	var width:=image.get_width();var height:=image.get_height()
	var visited:=PackedByteArray();visited.resize(width*height)
	var largest:=0;var bounds:=Rect2i()
	for y in height:
		for x in width:
			var index:=y*width+x
			if visited[index] or image.get_pixel(x,y).a<.75:continue
			var queue:=PackedInt32Array([index]);visited[index]=1;var cursor:=0;var low:=Vector2i(x,y);var high:=low
			while cursor<queue.size():
				var at:=queue[cursor];cursor+=1;var xx:=at%width;var yy:=int(at/width)
				low=Vector2i(mini(low.x,xx),mini(low.y,yy));high=Vector2i(maxi(high.x,xx),maxi(high.y,yy))
				for offset in [Vector2i(-1,0),Vector2i(1,0),Vector2i(0,-1),Vector2i(0,1),Vector2i(-1,-1),Vector2i(1,-1),Vector2i(-1,1),Vector2i(1,1)]:
					var nx: int=xx+offset.x;var ny: int=yy+offset.y
					if nx<0 or nx>=width or ny<0 or ny>=height:continue
					var next: int=ny*width+nx
					if not visited[next] and image.get_pixel(nx,ny).a>=.75:visited[next]=1;queue.append(next)
			if queue.size()>largest:largest=queue.size();bounds=Rect2i(low,high-low+Vector2i.ONE)
	return bounds
func _initialize() -> void:call_deferred("run")

func test_shore_turret() -> void:
	var cannon: Dictionary={"x":620.,"y":12.,"active":false,"hp":2,"clock":0.,"facing":1}
	var atlas:=RunnerSourcePixels.image(CampaignShoreTurretArt.ATLAS_PATH)
	var cell:=Vector2i(CampaignShoreTurretArt.CELL) * CampaignShoreTurretArt.ART_SCALE
	var foot:=Vector2i(CampaignShoreTurretArt.ORIGIN) * CampaignShoreTurretArt.ART_SCALE
	var muzzle:=Vector2i(CampaignContent.turret_muzzle(cannon)-Vector2(cannon.x,cannon.y))
	check(muzzle==Vector2i(39,-60),"Cannon round leaves the shared forward opening")
	cannon.facing=-1
	check(CampaignContent.turret_muzzle(cannon)==Vector2(cannon.x-muzzle.x,cannon.y+muzzle.y),"Facing reflects the muzzle around the grounded pivot")
	check(atlas.get_format()==Image.FORMAT_RGBA8 and atlas.get_size()==Vector2i(cell.x*7,cell.y*3),"Turret uses the complete RGBA8 atlas")
	var signatures: Dictionary={}
	for row in 3:
		for column in 7:
			var cel:=atlas.get_region(Rect2i(Vector2i(column,row)*cell,cell))
			var bounds:=cel.get_used_rect()
			var signature:=cel.get_data().hex_encode().sha256_text()
			check(bounds.has_area() and not signatures.has(signature),"Turret states use distinct painted cels")
			signatures[signature]=true
			if row==2 or column<6:
				check(bounds.end.y==foot.y and cel.get_pixelv(foot-Vector2i(0,1)).a==1.,"Recoil, collapse and carcass share an opaque ground contact")
			if row<2 and column<6:
				check(cel.get_pixelv(foot+muzzle*CampaignShoreTurretArt.ART_SCALE).a==1.,"Each live cel retains its authored muzzle")
	# A player can read the warning from either paint detail, even when the
	# dark muzzle faces the edge of the screen. The stone footing stays planted.
	for row in 2:
		var previous_light := -1.
		var fixed_foot := atlas.get_region(Rect2i(103,row*cell.y+151,113,40)).get_data()
		for phase in 4:
			var origin := Vector2i(phase,row)*cell
			var lens_light := atlas.get_pixelv(origin+Vector2i(134,83)).get_luminance()
			var bore_light := atlas.get_pixelv(origin+Vector2i(248,79)).get_luminance()
			check(lens_light+bore_light>previous_light,"Warning intensifies through all three stages")
			previous_light=lens_light+bore_light
			check(fixed_foot==atlas.get_region(Rect2i(origin+Vector2i(103,151),Vector2i(113,40))).get_data(),"Footing has zero drift in both armour states")
	cannon.clock=CampaignContent.TURRET_CYCLE-CampaignContent.TURRET_WARNING+.02
	check(CampaignShoreTurretArt.frame(cannon,true)==Vector2i(1,0),"Preparation lights the signal lens and the bore before release")
	cannon.hp=1
	cannon.recoil=CampaignContent.TURRET_RECOIL_TIME
	check(CampaignShoreTurretArt.frame(cannon,true)==Vector2i(4,1),"Damaged cannon still uses its own scarred muzzle flash cel")
	cannon.active=true
	cannon.changed=.1
	check(CampaignShoreTurretArt.frame(cannon,true)==Vector2i(1,2),"Fatal impact switches to the authored burst sequence")
	check(CampaignShoreTurretArt.frame(cannon,false)==Vector2i(6,2),"Reduced motion shows a static, inert wreck")
	cannon.changed=2.
	check(CampaignShoreTurretArt.frame(cannon,true)==Vector2i(6,2),"Loaded wreck uses the settled aftermath without replaying the burst")

func run() -> void:
	var art:=AionCampaignArt.new();var bank:=RunnerFrameBank.new()
	# Retain original six-identity source validation as archive compatibility.
	# Current four-player M1 bodies/weapon attachments are tested separately.
	for hero in ["aion","wolf","sheep","owl","rabbit","eren"]:
		var neutral: Dictionary=bank.pose("runner-"+hero,0,0)
		# The sheep's detached halo is not part of its anatomical body height.
		var approved_body:=largest_body(RunnerSourcePixels.logical_image(neutral.texture))
		var approved_height: float=approved_body.size.y*float(neutral.scale)
		var first_height:=0.
		for frame in 6:
			var pose:=art.melee(hero,frame);var image: Image=RunnerSourcePixels.logical_image(pose.texture);var bounds:=largest_body(image)
			var scale: float=art.MELEE.data.heroes[hero].scale
			var actual_bottom: float=float(pose.offset.y)+bounds.end.y*scale
			check(absf(actual_bottom)<=.001,"Actual connected body feet meet the floor, not a detached neighboring-row fragment: "+hero+"/"+str(frame))
			check(bounds.size.y>60 and bounds.size.x>50,"Attack retains a complete readable body")
			var height: float=bounds.size.y*scale
			if frame==0:first_height=height
			check(height>first_height*.68 and height<first_height*1.16,"Constant source scale preserves normal attack proportions")
			var clean:=true
			for x in image.get_width():clean=clean and image.get_pixel(x,0).a==0. and image.get_pixel(x,image.get_height()-1).a==0.
			for y in image.get_height():clean=clean and image.get_pixel(0,y).a==0. and image.get_pixel(image.get_width()-1,y).a==0.
			check(clean,"Independent attack texture has transparent sampling gutters")
		check(first_height>approved_height*.9 and first_height<approved_height*1.1,"First attack body size agrees with actual connected approved neutral: "+hero)
		check(bank.pose("gun-run",bank.hero_row(hero),0).source_key==("forge-mouth-carry" if hero=="wolf" else "pixel-"+hero),"Archived ground/fire artwork retains its original identity")
	for row in 8:
		for frame in 6:
			var pose:=art.pose(row,frame)
			check(pose.texture.get_width()>40 and pose.texture.get_height()>40,"All 48 machine source drawings produce usable textures")
	test_shore_turret()
	print("RESULT: %d campaign art checks, %d failures" % [checks,failures]);quit(1 if failures else 0)
