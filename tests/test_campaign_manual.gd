extends SceneTree

var checks:=0
var failures:=0

func check(ok: bool,message: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: "+message)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game:=AionCampaignGame.new()
	game.launch_on_ready=true
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.audio_enabled=false
	game.touch_mode=true
	game.begin_new()
	var w:=game.world
	w.enemies.clear()
	w.hazards.clear()
	game.stick_touch=2
	game.stick.axis=Vector2.RIGHT
	game._process(.016)
	check(w.boost_held and w.velocity.x>300.,"Stick edge sprints")
	game.cancel_web_touch([])
	game._process(.016)
	check(not w.boost_held and w.velocity.x==0.,"Canceled stick releases sprint")
	game.set_action("boost","keyboard",true)
	game.mouse_stick=true
	game.mouse_axis=Vector2.RIGHT
	game._process(.016)
	game.mouse_stick=false
	game._process(.016)
	check(w.boost_held,"Physical sprint survives releasing the virtual stick")
	game.set_action("boost","keyboard",false)
	game.release_all()
	game.queue_free()
	print("RESULT: %d manual gameplay checks, %d failures"%[checks,failures])
	quit(int(failures>0))
