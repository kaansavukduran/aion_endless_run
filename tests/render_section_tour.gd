## First-visit tour of every Mission 1 section with real drawing, in route
## order and with a fixed seed. Fails when play has to decode a source sheet
## mid-section (a 35-60 ms hitch for a full sheet), which happens when
## assets/SECTION-SHEETS.json is stale (regenerate it with
## tests/gen_section_sheets.gd) or the prewarm misses a first-use frame.
## Run under a renderer:
## xvfb-run godot --audio-driver Dummy --script tests/render_section_tour.gd
extends SceneTree
const ROUTE := ["shore","quay","canopy","fork_one","fork_two","causeway","water","terrace","roots","relay","arena"]
## Full-size sheets only: a few-kilobyte strip decodes in well under a frame.
const HITCH_BYTES := 2*1024*1024
var checks:=0
var failures:=0
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: "+label)
func _initialize() -> void:call_deferred("run")
func run() -> void:
	root.size=Vector2i(1280,720)
	var game:=AionCampaignGame.new();game.language="en";root.add_child(game);await process_frame
	game.touch_mode=false;game.resize();game.world.state="playing";game.menu_kind="";game.build_ui()
	check(ROUTE.size()==AionCampaignWorld.STAGES.size(),"The tour covers every Mission 1 section")
	for id in ROUTE:
		game.world.run_seed=4242;game.world.load_section(id)
		var hitches:=[]
		var steps:=mini(int(game.world.length()/40.),400)
		for f in steps:
			if game.world.section!=id:break
			game.world.player.x=minf(140.+f*40.,game.world.length()-140.);game.world.player.y=game.world.floor_at(game.world.player.x)
			game.world.invulnerable=999.;game.world.fire_held=f%3!=0;game.world.move_axis=Vector2.RIGHT
			if f%40==20:game.world.melee_time=.28
			var before:=RunnerSourcePixels.recent.duplicate()
			await process_frame
			if game.world.section!=id:break
			for path in RunnerSourcePixels.recent:
				if not path in before and RunnerSourcePixels.sheet_bytes(path)>=HITCH_BYTES:hitches.append(path.get_file())
		print("SECTION ",id," full-sheet decodes in play: ",hitches)
		check(hitches.is_empty(),"Section %s draws without decoding a full sheet mid-play: %s"%[id,str(hitches)])
	check(RunnerSourcePixels.resident_bytes()<=RunnerSourcePixels.SHEET_BUDGET,"Decoded sheets stay within the byte budget")
	print("RESULT: %d section tour checks, %d failures"%[checks,failures]);quit(1 if failures else 0)
