## Real-render regression for all four vehicles and six player identities.
## Set AION_VEHICLE_FRAMES to optionally retain the 32 scene captures.
extends SceneTree
var game: AionCampaignGame
var folder := OS.get_environment("AION_VEHICLE_FRAMES")
var failed := 0
var checked := 0
const HEROES := ["aion","sheep","rabbit","eren","armadillo","frog"]

func _initialize() -> void: call_deferred("run")

func verify(test: bool, label: String) -> void:
	checked+=1
	if not test:
		failed+=1
		printerr("FAIL: "+label)

func snap(name: String) -> Image:
	game.view.queue_redraw()
	game.update_hud()
	await process_frame
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	if not folder.is_empty() and not name.is_empty():
		verify(shot.save_png(folder.path_join(name+".png"))==OK,"Saved frame "+name)
	return shot

func run() -> void:
	if not folder.is_empty(): DirAccess.make_dir_recursive_absolute(folder)
	root.size = Vector2i(1152,648)
	game=AionCampaignGame.new();game.launch_on_ready=true;game.language="tr";root.add_child(game)
	await process_frame
	game.set_process(false);game.touch_mode=false
	game.resize();game.options.reduced_motion=false;game.motion_enabled=true
	var w:=game.world
	for kind in CampaignVehicles.TYPES:
		var section: String={"skimmer":"quay","shell":"water","wind":"terrace","drill":"roots"}[kind]
		w.load_section(section);game.menu_kind="";game.presentation_stage="";w.state="playing"
		w.enemies.clear();w.hazards.clear();w.bullets.clear();w.blasts.clear();w.npcs.clear()
		w.character="aion";w.flock=1;w.invulnerable=0.
		var x: float=w.mount.x;var floor_y: float=w.floor_at(x)
		w.mount={"available":true,"ridden":false,"hp":1,"x":x,"floor_y":floor_y,"type":kind,"facing":1}
		w.player=Vector2(x-90.,floor_y);w.facing=1;w.aim_direction=Vector2.RIGHT
		game.view.camera_x=clampf(x-game.view.scene_w*.48,0.,maxf(0.,w.length()-game.view.scene_w))
		game.view.camera_y=CampaignRoutes.camera_y(w,0.)
		game.build_ui()
		await snap(kind+"-01-park")
		verify(w.interact(),"Ordinary boarding: "+kind)
		for n in 13: w.step(1./60.)
		await snap(kind+"-02-open")
		for n in 23:w.step(1./60.)
		verify(w.mount.ridden and w.mount_transition.is_empty(),"Fully enclosed: "+kind)
		w.time=6.;w.invulnerable=0.;w.aim_direction=Vector2.RIGHT
		var mounted:=await snap(kind+"-03-mounted")
		var local_foot := game.view.at(game.view.vehicle_draw_position())-Vector2(0.,game.view.camera_y)
		var transform := game.view.get_global_transform_with_canvas()
		var vehicle_rect: Rect2 = transform*Rect2(local_foot-Vector2(128.,166.),Vector2(256.,180.))
		var area:=Rect2i(vehicle_rect)
		area=area.intersection(Rect2i(Vector2i.ZERO,mounted.get_size()))
		verify(area.size.x>100 and area.size.y>100,"Vehicle crop on screen: "+kind)
		var reference:=mounted.get_region(area)
		for hero in HEROES:
			w.character=hero;w.flock=2 if hero=="sheep" else 1
			var actual := await snap("")
			var current := actual.get_region(area)
			verify(current.get_data()==reference.get_data(),"Visible cabin is independent of pilot and flock: "+kind+"/"+hero)
		w.aim_direction=Vector2.UP
		var raised:=await snap(kind+"-04-up")
		verify(raised.get_region(area).get_data()!=reference.get_data(),"Crop captures the moving painted turret: "+kind)
		w.facing=-1;w.aim_direction=Vector2.LEFT.rotated(.5);await snap(kind+"-05-left")
		verify(w.interact(),"Exit interaction: "+kind)
		for n in 28:w.step(1./60.)
		verify(not w.mount.ridden and w.mount_transition.is_empty(),"Exit reveals hero: "+kind)
		await snap(kind+"-06-exit")
		w.player=Vector2(w.mount.x-60.,w.mount.floor_y);w.facing=1
		verify(w.interact(),"Board again: "+kind)
		for n in 29:w.step(1./60.)
		CampaignVehicles.damage(w)
		for n in 9:w.step(1./60.)
		verify(not w.mount.ridden and int(w.mount.hp)==0,"Destruction ejects current character: "+kind)
		await snap(kind+"-07-eject")
		for n in 23:w.step(1./60.)
		await snap(kind+"-08-wreck")
	print("RESULT: %d rendered cabin/board/exit/ejection checks, %d failures" % [checked,failed]);quit(1 if failed else 0)
