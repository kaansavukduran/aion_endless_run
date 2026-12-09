## 0.86 host fixes: a thumb held through a section change keeps steering,
## losing focus outside live play pauses on return, a failed save never
## resumes a dead hero, a stray Space does not skip the mission report, and
## Android back pauses instead of closing the app (0.87).
extends SceneTree

var checks:=0
var failures:=0
var g: AionCampaignGame
var frame:=0
var x0:=0.
var stage:=0

func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: "+label)

func _initialize() -> void:
	root.size=Vector2i(844,390)
	g=AionCampaignGame.new();g.launch_on_ready=true;root.add_child(g)

func touch(i: int,p: Vector2,down: bool) -> void:
	var e:=InputEventScreenTouch.new();e.index=i;e.position=root.get_final_transform()*p;e.pressed=down;root.push_input(e)

func drag(i: int,p: Vector2) -> void:
	var e:=InputEventScreenDrag.new();e.index=i;e.position=root.get_final_transform()*p;root.push_input(e)

func key(code: int,down: bool) -> void:
	var e:=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=down;root.push_input(e)

func stick_point(dx: float) -> Vector2:
	return g.screen_transform*(Rect2(g.stick.position,g.stick.size).get_center()+Vector2(dx,0.))

func _process(_delta: float) -> bool:
	frame+=1
	if frame==3:g.audio_enabled=false;g.touch_mode=true;g.start_banner_left=0.;g.build_ui()
	if frame==5:touch(0,stick_point(30.),true)
	if frame==8:g.world.player.x=g.world.length()-30.;g.world.begin_travel("quay")
	if frame>8 and frame<110:drag(0,stick_point(30.+float(frame%2)))
	if frame==60:x0=g.world.player.x
	if frame==110:
		check(g.world.section=="quay" and g.world.player.x-x0>40.,"a thumb held through a section change keeps steering")
		touch(0,stick_point(30.),false)
	if frame==112:
		g.audio_enabled=false
		CampaignLives.lethal(g.world,"test")
		g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT);g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
		var n:=0
		while g.menu_kind=="" and n<600:g._process(1./60.);n+=1
		check(g.menu_kind=="paused" and g.world.state=="paused","focus lost while dying opens Pause when play resumes")
		g.close_menu()
	if frame==113:
		check(not bool(ProjectSettings.get_setting("application/config/quit_on_go_back",true)),"Android back never closes the app on its own")
		g.world.state="playing";g.menu_kind=""
		g._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		check(g.menu_kind=="paused" and g.world.state=="paused","Android back pauses live play")
		g._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		check(g.menu_kind=="" and g.world.state=="playing","Android back on Pause resumes")
	if frame==114:
		DirAccess.make_dir_recursive_absolute("user://campaign.tmp")
		g.world.attempts_remaining=0;g.world.hp=0;g.world.state="dead";g.menu_kind="";g._process(1./60.)
	if frame==116:
		g.return_main()
		g.close_menu()
		check(g.world.state=="dead","a failed save on Game Over never resumes a dead hero")
		DirAccess.remove_absolute("user://campaign.tmp")
	if frame==118:
		g.menu_kind="";g.world.hp=1;g.world.completed=true;g.world.state="victory"
	if frame==121:key(KEY_SPACE,true)
	if frame==122:key(KEY_SPACE,false)
	if frame==124:
		check(g.menu_kind=="complete" and not g.leaving_scene,"one Space tap does not skip the mission report")
		print("RESULT: %d host fix checks, %d failures" % [checks,failures])
		quit(1 if failures>0 else 0)
	return false
