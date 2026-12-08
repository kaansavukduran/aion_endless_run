## Trailer capture driver: plays the listed shots with a simple bot. Not shipped (the folder is ignored by Godot).
extends SceneTree
var game: AionCampaignGame
var shots: Array = []
var shot := -1
var left := 0
var frame := 0
var held := {}
var last_jump := -99
var grenades: Array = []
var stats := {"frames":0,"walking":0,"air":0}
var poses := {}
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
		w.player.y=w.floor_at(w.player.x) if CampaignGround.has_floor(w.floor_at(w.player.x)) else -200.
	game.world=w;game.view.world=w
	game.menu_kind="";game.presentation_stage="";game.presentation_time=0.;game.fade=-1.
	game.help_step=0;game.boss_announced=false;game.practice_section="";game.start_banner_left=0.
	game.view.camera_x=0.;game.view.camera_y=0.;game.camera_pan_x=0.
	game.update_campaign_camera(0.,true)
	game.build_ui()
	last_jump=-99;grenades=[]
	for at in shots[shot].get("grenades",[]):grenades.append(frame+int(at))
func bot() -> void:
	var w: AionCampaignWorld=game.world
	w.invulnerable=maxf(w.invulnerable,9000.)
	if w.hp<1:w.hp=1
	var x: float=w.player.x
	var y: float=w.player.y
	# Nearest live enemy ahead; ground enemies block the lane, fliers are aimed at.
	var ground_gap:=1e9
	var flier_gap:=1e9
	for e in w.enemies:
		if bool(e.get("defeated",false)) or bool(e.get("practice",false)):continue
		var d:=float(e.x)-x
		if d<-30. or d>420.:continue
		if float(e.y)<y-55.:flier_gap=minf(flier_gap,d)
		else:ground_gap=minf(ground_gap,d)
	var boss: bool=bool(w.boss.get("active",false))
	var stop: bool=ground_gap<135. or (boss and absf(float(w.boss.x)-x)<360.)
	key(KEY_D,not stop)
	key(KEY_W,flier_gap<230. and ground_gap>200.)
	key(KEY_F,true)
	key(KEY_SHIFT,bool(shots[shot].get("sprint",false)) and not stop and ground_gap>300.)
	var gap:=false
	for pit in w.pits:
		if pit.x-x>0. and pit.x-x<120.:gap=true
	var dodge: bool=boss and float(w.boss.get("windup",0.))>0. and float(w.boss.get("windup",0.))<.25
	if w.grounded() and frame-last_jump>70 and (gap or dodge):
		key(KEY_SPACE,true);last_jump=frame
	elif frame-last_jump>14:key(KEY_SPACE,false)
	if bool(w.mount.get("available",false)) and not bool(w.mount.ridden) and absf(x-float(w.mount.x))<90. and w.mount_transition=="":w.interact()
	for at in grenades:
		if frame==at:key(KEY_G,true)
		if frame==at+38:key(KEY_G,false)
	stats.frames+=1
	if w.grounded() and absf(w.velocity.x)>1.:stats.walking+=1
	if not w.grounded():stats.air+=1
	poses[int(M1CombatArt.body_spec(w).get("frame",0))]=true
func on_frame() -> void:
	frame+=1
	if left<=0:
		if shot>=0:print("STATS shot %d body frames seen %d walking %d%% air %d%% of %d"%[shot,poses.size(),stats.walking*100/maxi(1,stats.frames),stats.air*100/maxi(1,stats.frames),stats.frames])
		stats={"frames":0,"walking":0,"air":0};poses={}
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
	# Saved test settings can leave reduced motion on, which freezes every
	# animation on its first frame. A trailer always records full motion.
	game.options.reduced_motion=false
	game.motion_enabled=true
	game.effects_enabled=true
	game.language="tr"
	game.resize()
	process_frame.connect(on_frame)
