## Trailer capture driver: plays the listed shots with a simple bot. Not shipped (the folder is ignored by Godot).
extends SceneTree
var game: AionCampaignGame
var shots: Array = []
var shot := -1
var left := 0
var frame := 0
var held := {}
var last_jump := -99
var grenade_at := -1
func _initialize() -> void:call_deferred("run")
func key(code: int,down: bool) -> void:
	if bool(held.get(code,false))==down:return
	held[code]=down
	var e:=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=down
	Input.parse_input_event(e)
func release() -> void:
	for code in held.keys():key(code,false)
func start(hero: String,section: String,x: float) -> void:
	release()
	game.selected_hero=hero
	var w:=AionCampaignWorld.new()
	w.begin(hero)
	w.load_section(section)
	w.state="playing"
	w.invulnerable=9999.
	if x>0.:
		w.player.x=x if x>1. else w.length()*x
		w.player.y=w.floor_at(w.player.x)-60. if CampaignGround.has_floor(w.floor_at(w.player.x)) else -200.
	game.world=w;game.view.world=w
	game.menu_kind="";game.presentation_stage="";game.presentation_time=0.;game.fade=-1.
	game.help_step=0;game.boss_announced=false;game.practice_section="";game.start_banner_left=0.
	game.view.camera_x=0.;game.view.camera_y=0.;game.camera_pan_x=0.
	game.update_campaign_camera(0.,true)
	game.build_ui()
	last_jump=-99;grenade_at=frame+int(shots[shot].get("grenade",9999))
func bot() -> void:
	var w: AionCampaignWorld=game.world
	w.invulnerable=maxf(w.invulnerable,9000.)
	if w.hp<1:w.hp=1
	var x: float=w.player.x
	var y: float=w.player.y
	var near: Dictionary={}
	var best:=1e9
	for e in w.enemies:
		if bool(e.get("defeated",false)):continue
		var d:=absf(float(e.x)-x)
		if float(e.x)>x-40. and d<430. and d<best:best=d;near=e
	var up:=false
	var stop:=false
	if not near.is_empty():
		up=float(near.y)<y-55. and best<260.
		stop=best<170. and float(near.y)>y-70.
	if bool(w.boss.get("active",false)):
		stop=absf(float(w.boss.x)-x)<330.
	key(KEY_D,not stop)
	key(KEY_W,up)
	key(KEY_F,true)
	var gap:=false
	for pit in w.pits:
		if pit.x-x>0. and pit.x-x<130.:gap=true
	if w.grounded() and frame-last_jump>50 and (gap or (not near.is_empty() and best<120.) or (frame%150==80)):
		key(KEY_SPACE,true);last_jump=frame
	elif frame-last_jump>16:key(KEY_SPACE,false)
	if frame==grenade_at:key(KEY_G,true)
	if frame==grenade_at+38:key(KEY_G,false)
func on_frame() -> void:
	frame+=1
	if left<=0:
		shot+=1
		if shot>=shots.size():
			release();quit(0);return
		var s: Dictionary=shots[shot]
		left=int(s.frames)
		start(str(s.hero),str(s.section),float(s.get("x",0.)))
		print("SHOT %d frame %d %s %s"%[shot,frame,s.hero,s.section])
	left-=1
	if game.world.state!="playing" or game.menu_kind!="":
		game.menu_kind="" if game.world.state=="playing" else game.menu_kind
	bot()
func run() -> void:
	shots=JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("TRAILER_SHOTS")))
	game=AionCampaignGame.new()
	root.add_child(game)
	await process_frame
	game.touch_mode=false
	game.language="tr"
	game.resize()
	process_frame.connect(on_frame)
