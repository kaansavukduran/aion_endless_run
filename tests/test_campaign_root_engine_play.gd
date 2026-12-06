## Start in an arena fixture, then drive the real CampaignGame input paths.
## Ordinary complete route coverage remains in tests/browser_campaign.py.
extends SceneTree

var game: AionCampaignGame
var held := {}
var pointer := Vector2.ZERO
var checks := 0
var failures := 0

func _initialize() -> void:call_deferred("run")

func check(ok: bool,message: String) -> void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: "+message)

func key(code: Key,down: bool) -> void:
	if bool(held.get(code,false))==down:return
	held[code]=down
	var event:=InputEventKey.new()
	event.keycode=code;event.physical_keycode=code;event.pressed=down
	game._input(event)
	game._unhandled_input(event)

func point_at(target: Vector2) -> void:
	var event:=InputEventMouseMotion.new()
	event.position=game.view.get_global_transform_with_canvas()*game.view.at(target-Vector2(0.,game.view.camera_y))
	event.relative=event.position-pointer
	pointer=event.position
	game._input(event)

func check_attack_timing() -> void:
	var world:=AionCampaignWorld.new()
	world.begin("aion");world.load_section("arena");world.boss.engaged=true
	var feet:=CampaignBossPressure.floor_pivot(world)
	var near_port:=CampaignBossPressure.port_point(world,0)
	var far_port:=CampaignBossPressure.port_point(world,1)
	var registration: Dictionary=CampaignBossPressure.ART_REGISTRATION.data
	var authored_near := Vector2(registration.ports[0][0],registration.ports[0][1])
	var authored_far := Vector2(registration.ports[1][0],registration.ports[1][1])
	var authored_core := Vector2(registration.core[0],registration.core[1])
	check(near_port-feet==authored_near and far_port-feet==authored_far
		and CampaignBossPressure.core_point(world)-feet==authored_core,
		"Combat ports and core are registered to the rigid chassis floor pivot")
	M1FinaleForgeArt.prewarm()
	var body_image: Image=M1FinaleForgeArt.body_atlas.get_image()
	var cell:=Vector2i(registration.source_cell[0],registration.source_cell[1])
	var source_scale:=float(cell.x)/float(registration.draw_cell[0])
	var floor_pixel:=roundi(float(registration.floor_pivot[1])*source_scale)
	var art_rows:=ceili(float(registration.distinct_frames)/4.)
	check(body_image.get_size()==Vector2i(cell.x*4,cell.y*art_rows),"All registered parts and poses fit inside the exported sprite sheet")
	for index in int(registration.distinct_frames):
		var origin:=Vector2i(index%4,floori(float(index)/4.))*cell
		var cel:=body_image.get_region(Rect2i(origin,cell))
		var ink:=cel.get_used_rect()
		check(ink.size.x>190 and ink.size.y>120 and absi(ink.end.y-floor_pixel)<=1,"Boss body art is present and planted in registered cel "+str(index))
	for index in 3:
		var authored: Array=registration.ports[index] if index<2 else registration.core
		var p:=Vector2i((Vector2(registration.floor_pivot[0]+authored[0],registration.floor_pivot[1]+authored[1])*source_scale).round())
		check(body_image.get_pixelv(p).a>.99,"Combat fitting "+str(index)+" sits on the occupied body rather than floating")
	# Resting foliage, hit tint and opening a port must never start a walking
	# cycle. Anchored shell pixels keep their coordinates even as the claws move.
	var original_wait: float=world.boss.wait
	world.boss.wait=.4
	for clock in [0.,.18,.36,.54,.9,1.12]:
		world.boss.clock=clock
		var idle:=M1FinaleForgeArt.registered_index(world,true)
		check(idle in [0,1],"A planted engine never changes to a stride pose at rest")
		world.boss.hurt_at=clock
		check(M1FinaleForgeArt.registered_index(world,true)==idle,"Fire feedback preserves the current heavy-body pose")
	world.boss.wait=original_wait
	world.boss.phase=3
	var stride: Array[int]=[]
	for step in 4:
		world.boss.dash=CampaignBossPressure.DASH_TIME-(step*48.+1.)/CampaignBossPressure.DASH_SPEED
		var index:=M1FinaleForgeArt.registered_index(world,true)
		check(index not in stride,"Actual dash travel advances an independently drawn hand contact")
		stride.append(index)
	world.boss.phase=1;world.boss.dash=0.;world.boss.clock=0.
	var ref_strip:=Rect2i(Vector2i(233,65),Vector2i(28,36))
	var base_strip:=body_image.get_region(ref_strip).get_data()
	for idx in [1,2,3,4,5,7,8,9,10,11,16,17,18,19,20]:
		var origin:=Vector2i(idx%4,idx/4)*cell
		check(body_image.get_region(Rect2i(ref_strip.position+origin,ref_strip.size)).get_data()==base_strip,"Rigid frame landmark stays registered during pose "+str(idx))
	var root_sheet:=M1FinaleForgeArt.root_atlas.get_image()
	check(root_sheet.get_size()==Vector2i(M1FinaleForgeArt.ROOT_CELL*M1FinaleForgeArt.ROOT_DENSITY)*Vector2i(8,6),"Eight action cels across four roots with grounded toe and threat-boundary rows")
	var last_heel:=root_sheet.get_region(Rect2i(Vector2i(7,4)*Vector2i(M1FinaleForgeArt.ROOT_CELL*M1FinaleForgeArt.ROOT_DENSITY),Vector2i(M1FinaleForgeArt.ROOT_CELL*M1FinaleForgeArt.ROOT_DENSITY)))
	check(last_heel.get_used_rect().size.y>=48 and last_heel.get_used_rect().end.y==int((M1FinaleForgeArt.ROOT_FLOOR.y+1)*M1FinaleForgeArt.ROOT_DENSITY),"The longest grip meets the steep arena grade at a real sole")
	var profile:=root_sheet.get_region(Rect2i(Vector2i(4,0)*Vector2i(M1FinaleForgeArt.ROOT_CELL*M1FinaleForgeArt.ROOT_DENSITY),Vector2i(M1FinaleForgeArt.ROOT_CELL*M1FinaleForgeArt.ROOT_DENSITY)))
	check(profile.get_used_rect().position.y<=(M1FinaleForgeArt.ROOT_FLOOR.y-CampaignBossPressure.ERUPTION_HEIGHT)*M1FinaleForgeArt.ROOT_DENSITY,"The new native root reaches the actual damage height on the first active frame")
	check(M1FinaleForgeArt.eruption_frame(.2,.8,0.,0.,true)==0 and M1FinaleForgeArt.eruption_frame(.95,.05,0.,0.,true)==3,"Early crack and late growth follow the complete warning")
	check(M1FinaleForgeArt.eruption_frame(1.,0.,.25,0.,true)==4 and M1FinaleForgeArt.eruption_frame(1.,0.,.02,0.,false)==4,"The full damaging silhouette remains visible in reduced motion")
	var startup:=M1FinaleForgeArt.registered_index(world,true)
	world.boss.windup=.4
	var warning:=M1FinaleForgeArt.registered_index(world,true)
	world.boss.phase=2
	var second:=M1FinaleForgeArt.registered_index(world,true)
	world.boss.phase=3
	var third:=M1FinaleForgeArt.registered_index(world,true)
	check(startup!=warning and warning!=second and second!=third,"Three attack phases use distinct registered body poses")
	world.boss.windup=0.
	check(third!=M1FinaleForgeArt.registered_index(world,true),"Third phase idle and windup have distinct silhouettes")
	world.boss.phase=2
	check(second!=M1FinaleForgeArt.registered_index(world,true),"Second phase idle and windup have distinct silhouettes")
	world.boss.phase=1;world.boss.windup=0.
	var hull_edge:=CampaignBossPressure.body_point(world)+Vector2(132.,0.)
	check(CampaignBossPressure.hull_contact(world,hull_edge,hull_edge+Vector2(8.,0.)),"A shot touching the enlarged visible hull has real contact past the old radius")
	var deck: Rect2=CampaignGround.ARENA_WALKWAYS[1]
	var cover_from:=Vector2(deck.get_center().x,deck.position.y-5.)
	var cover_to:=Vector2(cover_from.x,deck.end.y+5.)
	check(CampaignBossPressure.port_cover(world,{"owner":"enemy","kind":"seed","boss_shot":true},cover_from,cover_to) and not CampaignBossPressure.port_cover(world,{"owner":"enemy","kind":"wave","boss_shot":true},cover_from,cover_to),"Arena deck cover stops a port shot without eating the later floor wave")
	var deck_contact:=Vector2(cover_from.x,deck.position.y)
	check(CampaignBossPressure.port_preview_end(world,cover_from,Vector2.DOWN).is_equal_approx(deck_contact),"The fan preview stops at the same deck face that intercepts a shot")
	var post_y:=deck.position.y+36.
	var post_from:=Vector2(deck.position.x+6.,post_y)
	var post_contact:=Vector2(deck.position.x+14.,post_y)
	check(CampaignBossPressure.port_preview_end(world,post_from,Vector2.RIGHT).is_equal_approx(post_contact),"The same preview also stops at the physical post under a deck")
	var floor_x:=2300.
	var floor_y: float=world.floor_at(floor_x)
	check(CampaignBossPressure.port_preview_end(world,Vector2(floor_x,floor_y-60.),Vector2.DOWN).is_equal_approx(Vector2(floor_x,floor_y)),"The fan cannot project through the arena grade")
	world.bullets=[{"p":Vector2(deck.position.x+6.,post_y),"v":Vector2(265.,0.),"owner":"enemy","kind":"seed","damage":1,"pierce":0,"age":0.,"life":2.,"hit":[],"boss_shot":true}]
	world.step_bullets(.06)
	check(world.bullets.is_empty(),"A real Phase 1 projectile stops against the visible deck post")
	check(CampaignBossPressure.core_exposed(world) and CampaignBossPressure.hud_cue(world)=="boss_core","The first recovery shows and teaches the real open core")
	world.boss.wait=.4
	check(not CampaignBossPressure.core_exposed(world) and CampaignBossPressure.vulnerable(world),"A closed first-phase core has no bonus, while body shots still count")
	world.player=Vector2(2200.,world.floor_at(2200.))
	CampaignBossPressure.arm_warning(world)
	var locked_heading:=CampaignBossPressure.port_heading(world,near_port)
	world.player.x-=180.
	CampaignBossPressure.fire_port(world)
	check(world.bullets.size()==CampaignBossPressure.PORT_SPREAD.size() and Vector2(world.bullets[2].v).normalized().is_equal_approx(locked_heading),"The volley uses the fan's committed center even if the player moves before the shot")
	world.bullets.clear()
	world.damage_boss(92)
	check(world.boss.phase==2 and world.boss.ports==[0,0],"A burst cannot skip Phase 2 and the two attack sockets fail visibly")
	var plate_health:=float(world.boss.hp)
	world.damage_boss(8)
	check(float(world.boss.hp)==plate_health and world.boss.shield_side==-1. and "armour_hit" in world.pending_events,"A protected plate deflects the blast and flashes on the incoming side")
	world.boss.shift_pause=0.;world.boss.wait=0.
	world.player=Vector2(2240.,world.floor_at(2240.));world.invulnerable=0.;world.shield_charge=0.
	world.step_boss(.01)
	var marked_x:=float(world.boss.beam_x)
	check(M1FinaleForgeArt.registered_index(world,false)==8,"The drawn body keeps the root warning pose in reduced motion")
	CampaignBossPressure.step_eruption(world,CampaignBossPressure.ERUPTION_WARNING-.01)
	check(world.hp==1 and CampaignBossPressure.hud_cue(world)=="boss_beam_move","The marked ground cannot damage before the full warning")
	var saved:=AionCampaignWorld.new()
	check(saved.restore(world.snapshot()) and is_equal_approx(float(saved.boss.beam_x),marked_x) and float(saved.boss.beam_warning)>0.,"A persisted eruption warning keeps its locked target and remaining delay")
	var old_warning: Dictionary=world.boss.duplicate(true)
	old_warning.erase("strips_left");old_warning.erase("root_open")
	CampaignBossPressure.migrate_saved_state(old_warning)
	check(int(old_warning.strips_left)==1 and is_equal_approx(float(old_warning.beam_x),marked_x) and not is_zero_approx(float(old_warning.beam_warning)),"A legacy in-flight eruption retains its single marked location and old warning time")
	world.player.x=marked_x-CampaignBossPressure.ERUPTION_RADIUS-1.
	world.player.y=world.floor_at(world.player.x)
	CampaignBossPressure.step_eruption(world,.02)
	check(world.hp==1 and "boss_eruption" in world.pending_events,"Leaving the locked floor area avoids the eruption even on the ground")
	world.player=Vector2(marked_x,world.floor_at(marked_x))
	CampaignBossPressure.step_eruption(world,.02)
	check(world.hp==0 and world.state=="dying","Entering the visible live eruption damages once")
	world.state="playing";world.hp=1;world.invulnerable=0.;world.pending_events.clear()
	CampaignBossPressure.step_eruption(world,.02)
	check(world.hp==1,"The same active eruption cannot take another layer of protection")
	world.player=Vector2(marked_x-200.,world.floor_at(marked_x-200.))
	for i in 7:
		if float(world.boss.eruption)<=0.:break
		world.step_boss(.05)
	check(float(world.boss.strip_gap)>0. and float(world.boss.beam_warning)==0. and not CampaignBossPressure.core_exposed(world),"The first strip fully clears before the second warning and the core remains protected")
	for i in 8:
		if float(world.boss.strip_gap)<=0.:break
		world.step_boss(.05)
	var followup:=float(world.boss.beam_x)
	check(is_equal_approx(followup,world.player.x) and not is_equal_approx(followup,marked_x) and float(world.boss.beam_warning)>0. and float(world.boss.eruption)==0.,"The next strip has a separate locked target and full escape warning")
	world.player=Vector2(followup-160.,world.floor_at(followup-160.))
	for i in 27:
		if float(world.boss.beam_warning)<=0. and float(world.boss.eruption)<=0.:break
		world.step_boss(.05)
	check(float(world.boss.root_open)>2. and CampaignBossPressure.core_exposed(world),"Only the last root reveals a real counterattack window")
	world.damage_boss(91)
	world.boss.shift_pause=0.;world.boss.lane_direction=-1.
	CampaignBossPressure.fire_wave(world)
	CampaignBossPressure.step_echo(world,CampaignBossPressure.ECHO_DELAY-.01)
	check(world.bullets.size()==1 and world.bullets[0].get("echo")==false and "boss_wave" in world.pending_events and not "boss_wave_echo" in world.pending_events,"The first wave launches separately and the echo stays delayed")
	CampaignBossPressure.step_echo(world,.02)
	check(world.bullets.size()==2 and world.bullets[1].get("echo")==true and world.bullets[0].v.x==world.bullets[1].v.x and "boss_wave_echo" in world.pending_events,"The second travelling wave uses the committed lane and its own cue")
	world.boss.wait=0.;world.boss.windup=0.
	world.boss.echo_recovery_pending=true
	world.step_boss(.01)
	check(world.boss.windup==0. and float(world.boss.wait)>0. and not CampaignBossPressure.core_exposed(world),"A charge or core recovery cannot begin while a committed wave is still on the ground")
	world.bullets.clear()
	world.step_boss(.13)
	check(CampaignBossPressure.core_exposed(world) and not world.boss.echo_recovery_pending and world.boss.recover>=CampaignBossPressure.ECHO_RECOVERY,"The expired echo opens one distinct core window ahead of the charge")
	world.boss.recover=0.
	world.boss.x=CampaignBossPressure.DASH_MIN_X
	world.player.x=float(world.boss.x)-60.
	world.boss.attack=2
	CampaignBossPressure.arm_warning(world)
	var direction:=CampaignBossPressure.lane_direction(world)
	check(direction==1. and CampaignBossPressure.sprite_facing(world)==-1 and CampaignBossPressure.dash_warning(world),"The arena edge forces a full escape lane and the sprite turns at the warning")
	world.player.x=float(world.boss.x)+140.
	world.player.y=world.floor_at(world.player.x)-150.
	world.boss.windup=.01
	world.step_boss(.02)
	for i in 20:world.step_boss(.05)
	check(world.hp==1 and float(world.boss.recover)>.95 and CampaignBossPressure.core_exposed(world) and "boss_core_open" in world.pending_events,"A high jump escapes the real directional charge and leaves an exposed recovery window")
	world.damage_boss(100)
	check(world.state=="victory" and float(world.boss.get("eruption",0.))==0. and float(world.boss.echo_wait)==0.,"Victory clears all active arena attacks")
	var relights:=0
	var collapse_order: Array[String]=[]
	for i in 60:
		world.pending_events.clear()
		world.step(.05)
		if world.pending_events.has("boss_lantern"):relights+=1
		for event in world.pending_events:
			if event in ["armour_hit","boss_core_open","blast"]:collapse_order.append(event)
		if i==46:check(world.state=="victory","The three-second cosmetic collapse is still playing")
	check(collapse_order==["armour_hit","boss_core_open","blast"] and relights==3 and world.state=="complete","Armour, lens and hull fall separately, then the lanterns finish behind the report")
	var graded_x:=1930.
	var seat:=M1FinaleForgeArt.support_height(world,graded_x,23.)
	check(is_equal_approx(seat,world.floor_at(graded_x+23.)) and seat<world.floor_at(graded_x),"A wreck on the rising grade seats at its higher edge")

func check_cue_audio() -> void:
	game.audio_enabled=true
	var cues:=["boss_wave","boss_wave_echo","boss_eruption","boss_core_open","boss_lantern"]
	var clips: Array[AudioStreamWAV]=[]
	for cue in cues:
		game.sound(cue)
		var clip:=game.sound_cache.get(cue) as AudioStreamWAV
		if clip!=null and not clip.data.is_empty():clips.append(clip)
	check(clips.size()==cues.size() and clips[0].data!=clips[1].data,"World events load the five original clips and the echo has a distinct waveform")
	game.audio_enabled=false

func run_arena_input(hero: String, empty_final: bool) -> void:
	held.clear()
	pointer=Vector2.ZERO
	game=AionCampaignGame.new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	if not empty_final:check_cue_audio()
	game.selected_hero=hero;game.world.begin(hero)
	# Model an arena replay after its optional rescues were claimed. The boss,
	# hazards and starting pistol remain live, with no special gifts to equip.
	for i in int(CampaignRescue.COUNTS.arena):
		var id:="arena:keeper"+("" if i==0 else ":"+str(i))
		game.world.rescued.append(id)
		game.world.awarded[id+":gift"]=true
	game.world.load_section("arena")
	game.world.player=Vector2(2140.,game.world.floor_at(2140.))
	if empty_final:
		game.world.boss.hp=CampaignBossPressure.PHASE_THREE_HP-1
		CampaignBossPressure.on_phase_change(game.world,1,3)
		game.world.boss.phase=3
		game.world.ammunition=0
		game.world.pistol_reserve=0
		game.world.grenades=0
		check(not CampaignWeapons.has_rounds(game.world) and game.world.grenades==0,"The independent final-phase fixture starts with no rounds or grenades")
	game.world.move_axis=Vector2.ZERO
	game.menu_kind="";game.fade=-1.;game.boss_announced=false
	var phases:={}
	var last_jump:=0.
	var observed_shots:=false
	var observed_reveal:=false
	var observed_final_core:=false
	var observed_opening:=false
	var observed_eruption:=false
	var observed_echo:=false
	var resupplies:=0
	var seeking_ammo:=false
	var previous_supply:=0.
	for frame in 30000:
		var world:=game.world
		if game.presentation_stage=="boss_reveal":observed_reveal=true
		if world.state=="playing" and bool(world.boss.engaged):
			phases[int(world.boss.phase)]=true
			observed_opening=observed_opening or (int(world.boss.phase)==1 and CampaignBossPressure.core_exposed(world))
			observed_eruption=observed_eruption or float(world.boss.get("eruption",0.))>0.
			observed_echo=observed_echo or world.bullets.any(func(b):return b.get("echo",false))
			observed_final_core=observed_final_core or (int(world.boss.phase)==3 and CampaignBossPressure.core_exposed(world))
			var supply:=float(world.boss.get("supply_cooldown",0.))
			if supply>previous_supply:
				resupplies+=1
				seeking_ammo=false
			previous_supply=supply
			if CampaignWeapons.sidearm_stock(world)<=3:seeking_ammo=true
			var desired:=float(world.boss.x)-285.
			if seeking_ammo:desired=CampaignBossPressure.SUPPLY_X
			if int(world.boss.phase)==1 and (float(world.boss.windup)>0. or world.bullets.any(func(b):return b.owner=="enemy" and b.get("boss_shot",false))):
				# Give the warned fan its landing lane and use the low ground
				# under the standing platform until those shots have gone by.
				desired=minf(desired,2090.)
			if float(world.boss.get("beam_warning",0.))>0. or float(world.boss.get("eruption",0.))>0.:
				var mark:=float(world.boss.beam_x)
				if absf(world.player.x-mark)<CampaignBossPressure.ERUPTION_RADIUS+55.:
					desired=mark-CampaignBossPressure.ERUPTION_RADIUS-59.
			key(KEY_A,world.player.x>desired+25.)
			key(KEY_D,world.player.x<desired-25.)
			var target:=CampaignBossPressure.core_point(world)
			var close_drone:=false
			for enemy in world.enemies:
				if not bool(enemy.defeated) and absf(world.player.x-float(enemy.x))<325.:
					target=Vector2(float(enemy.x),float(enemy.y)-34.);close_drone=true;break
			point_at(target)
			key(KEY_F,not seeking_ammo and (world.boss_vulnerable() or close_drone))
			observed_shots=observed_shots or world.shots>0
			var wave:=false
			var lane:=false
			for bullet in world.bullets:
				if bullet.owner!="enemy" or absf(world.player.x-float(bullet.p.x))>140.:continue
				if bullet.kind=="wave":wave=true
				elif absf(world.player_hit_center().y-float(bullet.p.y))<25.:lane=true
			key(KEY_S,lane and not wave)
			var dash: bool=float(world.boss.get("dash",0.))>0. and absf(world.player.x-float(world.boss.x))<215.
			if (wave or dash) and world.grounded() and world.time-last_jump>.65:
				key(KEY_SPACE,true);last_jump=world.time
			else:key(KEY_SPACE,false)
		else:
			for code in held.keys():key(code,false)
		game._process(1./120.)
		if game.menu_kind=="continue_offer":
			var confirm:=InputEventJoypadButton.new()
			confirm.button_index=JOY_BUTTON_START
			confirm.pressed=true
			game._input(confirm)
			confirm.pressed=false
			game._input(confirm)
		if game.menu_kind in ["complete","dead"]:break
		if frame%12==0:await process_frame
	check(observed_reveal,"Actual arena scene starts its world reveal")
	if empty_final:
		check(observed_shots and phases=={3:true} and observed_echo,"An empty-stock entrant returns from the supply alcove and confronts the real echo")
	else:
		check(observed_shots and phases=={1:true,2:true,3:true},"Normal aiming and Fire cross all three phases with the starter pistol")
		check(observed_opening and observed_eruption and observed_echo,"The live fight presents its opening core, marked ground eruption and separate echo")
	check(observed_final_core,"Normal movement and firing reach the exposed final core")
	check(resupplies>0 and game.world.weapons_used==["pistol"],"Normal movement collects a bounded arena refill and the fixture uses the starting pistol")
	check(game.world.completed and game.world.awarded.has("mission:1"),"The starter gun wins the local arena fixture through actual input")
	check(game.menu_kind=="complete" and game.presentation_stage=="" and game.world.victory_time<CampaignBossPressure.COLLAPSE_BEATS.front(),"Actual input opens the report immediately on the winning hit")
	print("Arena input fixture: %s, phases %s, boss HP %s, losses %d, shots %d, resupplies %d"%[hero,phases,game.world.boss.hp,game.world.losses,game.world.shots,resupplies])
	var final_score:=game.world.score
	var cleared_time:=game.world.time
	var report_generation:=game.ui_generation
	for frame in 65:game._process(.05)
	check(game.world.state=="complete" and game.world.score==final_score and game.world.time==cleared_time and game.ui_generation==report_generation,"Collapse leaves the original clear time, payout and report intact")
	var replay:=game.ui.find_child("CampaignReplay",true,false) as Button
	check(game.menu_kind=="complete" and replay!=null and replay.is_visible_in_tree(),"The actual result offers a visible replay action")
	if replay!=null:
		replay.pressed.emit()
		await process_frame
		check(game.world.section=="shore" and game.world.character==hero and game.world.attempts_remaining==3 and game.world.score==0,"Playing again starts a fresh Mission 1 with the selected hero and all lives")
		check(int(game.saved.get("best_score",-1))>=final_score,"Replay preserves the finished run record")
	game.queue_free();await process_frame

func run() -> void:
	check_attack_timing()
	root.size=Vector2i(1152,648)
	var hero:=OS.get_environment("AION_ARENA_HERO")
	if hero.is_empty():hero="aion"
	if hero not in AionCampaignWorld.HEROES:
		printerr("Unknown arena fixture hero: "+hero);quit(1);return
	await run_arena_input(hero,false)
	await run_arena_input(hero,true)
	print("RESULT: %d arena input checks, %d failures"%[checks,failures]);quit(1 if failures else 0)
