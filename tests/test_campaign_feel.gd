## Game feel (CampaignFeel): hit-stop, screen shake, haptics and the fading
## touch sprint hint are presentation only. The world, score and rank never
## change, the interface never shakes and reduced motion turns motion off.
extends SceneTree

const FRAME := 1./60.

var checks:=0
var failures:=0
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: "+label)
func _initialize() -> void:call_deferred("run")

func fresh_game() -> AionCampaignGame:
	root.size=Vector2i(844,390)
	var game:=AionCampaignGame.new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.audio_enabled=false;game.touch_mode=true;game.motion_enabled=true;game.effects_enabled=true
	game.options.reduced_motion=false;game.pad.haptics=false
	game.resize()
	seed(41)
	game.selected_hero="aion"
	game.begin_new()
	# A fixed layout seed: both halves of the replay comparison meet the same enemies.
	game.world.run_seed=11;game.world.load_section(game.world.section)
	game.world.invulnerable=999.
	await process_frame
	return game

## Keeps the fixture away from enemies and timers that are not under test.
func quiet(game: AionCampaignGame) -> void:
	game.world.enemies.clear();game.world.bullets.clear();game.world.hazards.clear()
	game.world.invulnerable=999.;CampaignFeel.reset(game);game.release_all()

func check_freeze(game: AionCampaignGame) -> void:
	quiet(game)
	for i in 5:game._process(FRAME)
	var start: float=game.world.time
	CampaignFeel.stop(game,CampaignFeel.STOP_HEAVY)
	check(is_equal_approx(game.impact_hold,CampaignFeel.STOP_HEAVY),"A heavy request holds %.3f s"%game.impact_hold)
	var held_frames:=0
	var real:=0.
	while game.world.time==start and held_frames<30:
		game._process(FRAME);real+=FRAME
		if game.world.time==start:held_frames+=1
	check(held_frames*FRAME>=.04 and held_frames*FRAME<=.07,"A 60 ms stop holds world time for %.0f ms of real time"%(held_frames*FRAME*1000.))
	check(is_equal_approx(game.world.time-start,FRAME),"The first step after a stop takes the frame's whole delta")
	check(real>held_frames*FRAME-.0001,"Real time keeps running while the world is held")
	# Caps: one freeze never exceeds STOP_MAX and the gap blocks a quick follow-up.
	CampaignFeel.reset(game)
	CampaignFeel.stop(game,1.)
	check(game.impact_hold<=CampaignFeel.STOP_MAX+.00001,"A long request is capped at %.0f ms"%(CampaignFeel.STOP_MAX*1000.))
	CampaignFeel.reset(game)
	CampaignFeel.stop(game,CampaignFeel.STOP_KILL)
	for i in 3:CampaignFeel.stop(game,CampaignFeel.STOP_HURT);game._process(FRAME)
	check(game.impact_spent+game.impact_hold<=CampaignFeel.STOP_MAX+.0001,"Merged requests stay within one capped freeze (%.0f ms)"%((game.impact_spent+game.impact_hold)*1000.))
	while game.impact_hold>0.:game._process(FRAME)
	CampaignFeel.stop(game,CampaignFeel.STOP_KILL)
	check(game.impact_hold==0.,"A kill right after a freeze waits out the gap")
	CampaignFeel.stop(game,CampaignFeel.STOP_BOSS)
	check(game.impact_hold>0.,"A boss break is never swallowed by the gap")
	# Chained kills every frame for two seconds: bounded share of held frames.
	CampaignFeel.reset(game)
	var held:=0
	var most:=0.
	for i in 120:
		game.world.pending_events.append("enemy")
		var before: float=game.world.time
		game._process(FRAME)
		most=maxf(most,game.impact_hold)
		if game.world.time==before:held+=1
	check(most<=CampaignFeel.STOP_MAX+.00001,"Chained kills never pend more than %.0f ms (%.0f ms)"%[CampaignFeel.STOP_MAX*1000.,most*1000.])
	check(held<=30,"Chained kills hold at most a quarter of the frames (%d of 120)"%held)
	check(held>=10,"Chained kills still get their hit-stops (%d of 120)"%held)

func check_inputs(game: AionCampaignGame) -> void:
	quiet(game)
	for i in 30:game._process(FRAME)
	var w:=game.world
	check(w.grounded(),"The hero stands before the input test")
	var x: float=w.player.x
	CampaignFeel.stop(game,CampaignFeel.STOP_HURT)
	game._process(FRAME)
	check(game.impact_hold>0.,"The world is held while inputs arrive")
	game.right_down=true
	game.set_action("jump","test",true)
	game.set_action("attack","test",true)
	var time_at_press: float=w.time
	game._process(FRAME)
	check(w.time==time_at_press and w.player.x==x,"Nothing moves while the world is held")
	for i in 20:game._process(FRAME)
	check(w.player.x>x+20.,"A direction held during the stop moves the hero afterwards (%.1f)"%(w.player.x-x))
	check(not w.grounded() or w.jumps>0,"A jump pressed during the stop is not lost")
	check(w.fire_held and (w.fire_time>0. or not w.bullets.is_empty()),"An attack pressed during the stop still fires")
	game.set_action("jump","test",false);game.set_action("attack","test",false);game.right_down=false
	game.release_all()

func rects(game: AionCampaignGame) -> Array:
	var out:=[game.view.transform,game.screen_transform,game.layer.transform,game.view.camera_x,game.view.camera_y,game.view.ground]
	for key in game.actions:out.append(game.actions[key].get_global_rect())
	out.append(game.stick.get_global_rect());out.append(game.pause_button.get_global_rect())
	out.append(game.hud_panel.get_global_rect());out.append(game.ui.get_global_rect())
	out.append(game.view.at(Vector2(700.,-20.)))
	return out

func qa(game: AionCampaignGame) -> Array:
	return [game.view.camera_x,[game.screen_transform.x.x,game.screen_transform.origin.x,game.screen_transform.origin.y],game.view.transform.x.x/maxf(.01,game.screen_transform.x.x)]

func check_shake(game: AionCampaignGame) -> void:
	quiet(game)
	for i in 5:game._process(FRAME)
	game.world.state="paused"  # hold the camera still so only shake could move things
	game.menu_kind="paused"
	game.update_campaign_camera(0.,true)
	game.mouse_point=Vector2(600.,150.)
	var before_rects:=rects(game)
	var before_qa:=qa(game)
	var before_aim:=game.pointer_aim()
	CampaignFeel.shake(game,"grenade")
	check(CampaignFeel.offset(game).length()>0.,"A grenade blast shakes the view")
	check(CampaignFeel.current_amplitude(game)<=CampaignFeel.SHAKE_MAX,"Shake stays within %.0f scene units"%CampaignFeel.SHAKE_MAX)
	var biggest:=0.
	var drawn_during:=false
	for i in 4:
		game._process(FRAME)
		biggest=maxf(biggest,CampaignFeel.offset(game).length())
		game.view.queue_redraw();await process_frame
		drawn_during=drawn_during or game.shake_time>0.
		check(rects(game)==before_rects,"View transform, HUD, touch controls and at() stay put while shaking (frame %d)"%i)
		check(qa(game)==before_qa,"QA camera, transform and world_zoom stay put while shaking (frame %d)"%i)
		check(game.pointer_aim()==before_aim,"Pointer aim ignores the shake (frame %d)"%i)
	check(drawn_during and biggest>0. and biggest<=float(CampaignFeel.SHAKE.grenade[0])*1.5,"The drawn offset is small (%.2f units)"%biggest)
	var guard:=0
	while game.shake_time>0. and guard<120:game._process(FRAME);guard+=1
	check(CampaignFeel.offset(game)==Vector2.ZERO and game.shake_amp==0.,"Shake decays to exactly zero")
	check(rects(game)==before_rects and qa(game)==before_qa,"Nothing is left offset after the shake")
	# Stronger shakes win, weaker ones do not cut a big one short.
	CampaignFeel.shake(game,"boss_break");var big:=CampaignFeel.current_amplitude(game)
	CampaignFeel.shake(game,"boss_echo")
	check(is_equal_approx(CampaignFeel.current_amplitude(game),big),"A weaker shake does not replace a stronger one")
	game.effects_enabled=false
	check(CampaignFeel.offset(game)==Vector2.ZERO,"Turning off camera effects stops the shake at once")
	game.effects_enabled=true;CampaignFeel.reset(game)
	game.menu_kind="";game.world.state="playing"

func check_reduced(game: AionCampaignGame) -> void:
	quiet(game)
	for setting in ["reduced","motion"]:
		if setting=="reduced":game.options.reduced_motion=true
		else:game.motion_enabled=false
		CampaignFeel.stop(game,CampaignFeel.STOP_BOSS)
		CampaignFeel.shake(game,"boss_death")
		game.world.pending_events.append_array(["enemy","enemy","hurt","grenade_blast"])
		game._process(FRAME)
		check(game.impact_hold==0.,"No hit-stop with %s motion off"%setting)
		check(CampaignFeel.offset(game)==Vector2.ZERO and game.shake_time==0.,"No shake with %s motion off"%setting)
		var t0: float=game.world.time
		game._process(FRAME)
		check(game.world.time>t0,"The world keeps stepping every frame with %s motion off"%setting)
		game.options.reduced_motion=false;game.motion_enabled=true
	# Switching reduced motion on mid-freeze releases the world on the next frame.
	CampaignFeel.reset(game)
	CampaignFeel.stop(game,CampaignFeel.STOP_MAX);game.options.reduced_motion=true
	var t1: float=game.world.time
	game._process(FRAME)
	check(game.world.time>t1 and game.impact_hold==0.,"Reduced motion ends a freeze already running")
	game.options.reduced_motion=false

func check_events(game: AionCampaignGame) -> void:
	quiet(game)
	var cases:=[[["enemy"],CampaignFeel.STOP_KILL],[["enemy","enemy"],CampaignFeel.STOP_HEAVY],[["grenade_blast","enemy"],CampaignFeel.STOP_HEAVY],[["hurt"],CampaignFeel.STOP_HURT],[["pickup"],0.]]
	for row in cases:
		CampaignFeel.reset(game)
		CampaignFeel.react(game,row[0],0,FRAME)
		check(is_equal_approx(game.impact_hold,float(row[1])),"%s holds %.0f ms (got %.0f)"%[str(row[0]),float(row[1])*1000.,game.impact_hold*1000.])
	CampaignFeel.reset(game)
	game.world.enemies=[{"id":"h","kind":"brute","x":0.,"y":0.,"defeated":true,"dead_age":0.,"heavy":true}]
	CampaignFeel.react(game,["enemy"],0,FRAME)
	check(is_equal_approx(game.impact_hold,CampaignFeel.STOP_HEAVY) and game.shake_time>0.,"A heavy kill holds 60 ms and shakes")
	game.world.enemies.clear()
	CampaignFeel.reset(game)
	CampaignFeel.react(game,["hurt"],0,FRAME)
	check(is_equal_approx(game.shake_amp,float(CampaignFeel.SHAKE.hurt[0])),"Taking damage shakes the view")
	# Boss phase break and boss death, read from the world after its step.
	var w:=game.world
	var section:=w.section
	w.section="arena"
	CampaignFeel.reset(game);w.boss.phase=2
	CampaignFeel.react(game,["mechanism"],1,FRAME)
	check(is_equal_approx(game.impact_hold,CampaignFeel.STOP_BOSS) and is_equal_approx(game.shake_amp,float(CampaignFeel.SHAKE.boss_break[0])),"A boss phase break holds 110 ms and shakes")
	CampaignFeel.reset(game);w.state="victory"
	CampaignFeel.react(game,["complete"],2,FRAME)
	check(is_equal_approx(game.impact_hold,CampaignFeel.STOP_BOSS) and is_equal_approx(game.shake_amp,float(CampaignFeel.SHAKE.boss_death[0])),"Boss defeat holds 110 ms and shakes hardest")
	CampaignFeel.reset(game)
	CampaignFeel.react(game,["boss_wave"],2,FRAME)
	check(game.impact_hold==0. and game.shake_time>0.,"A boss stomp wave shakes without a hit-stop")
	w.section=section;w.state="playing";w.boss.phase=1;CampaignFeel.reset(game)
	# Haptics follow the existing Vibration setting and are rate limited.
	game.pad.haptics=false
	CampaignFeel.react(game,["hurt","grenade_blast"],0,FRAME)
	check(game.haptic_pulses==0,"Vibration off sends no pulses")
	game.pad.haptics=true
	CampaignFeel.react(game,["hurt"],0,FRAME)
	CampaignFeel.react(game,["grenade_blast"],0,FRAME)
	check(game.haptic_pulses==1,"Vibration on pulses once per burst (%d)"%game.haptic_pulses)
	for i in 8:game._process(FRAME)
	CampaignFeel.react(game,["grenade_blast"],0,FRAME)
	check(game.haptic_pulses==2,"A later blast pulses again")
	check(game.handheld_vibration==0,"Desktop and headless runs never call the phone vibrator")
	game.pad.haptics=false;CampaignFeel.reset(game)

## One scripted fight, played by real frames until the same world time.
func scripted_fight(feel: bool,reduced: bool=false) -> Dictionary:
	var game: AionCampaignGame=await fresh_game()
	game.feel_enabled=feel;game.options.reduced_motion=reduced
	var w:=game.world
	w.invulnerable=999.
	game.right_down=true
	game.set_action("attack","script",true)
	var frames:=0
	var held:=0
	while w.time<14. and frames<2000:
		var before: float=w.time
		game._process(FRAME);frames+=1
		if w.time==before:held+=1
		if w.state!="playing":break
	var kills:=w.enemies.filter(func(e):return bool(e.defeated)).size()
	var result:={"score":w.score,"kills":kills,"time":w.time,"x":w.player.x,"chain":w.best_chain,"frames":frames,"held":held,"state":w.state,"section":w.section}
	game.queue_free();await process_frame
	return result

func check_identical() -> void:
	var off: Dictionary=await scripted_fight(false)
	var on: Dictionary=await scripted_fight(true)
	check(int(off.kills)>=2,"The scripted fight defeats enemies (%d)"%int(off.kills))
	check(int(on.held)>0 and int(off.held)==0,"Feel held %d frames; without feel none were held"%int(on.held))
	for key in ["score","kills","time","x","chain","state","section"]:
		check(on[key]==off[key],"Feel on and off reach the same %s: %s vs %s"%[key,str(on[key]),str(off[key])])
	check(int(on.frames)==int(off.frames)+int(on.held),"Feel adds only held frames (%d = %d + %d)"%[int(on.frames),int(off.frames),int(on.held)])
	print("Replay: %d kills, score %d, world time %.4f s; feel held %d of %d frames"%[int(on.kills),int(on.score),float(on.time),int(on.held),int(on.frames)])
	# The player-facing switch: reduced motion plays the same fight with no hold.
	var reduced: Dictionary=await scripted_fight(true,true)
	check(int(reduced.held)==0,"Reduced motion holds no frames in the replay")
	for key in ["score","kills","time","chain"]:
		check(reduced[key]==on[key],"Reduced motion reaches the same %s: %s vs %s"%[key,str(reduced[key]),str(on[key])])

func check_hint() -> void:
	var game: AionCampaignGame=await fresh_game()
	var hint: Label=game.stick.get_child(0)
	check(hint==game.boost_hint and hint.visible and hint.text==game.t("boost"),"The sprint hint shows at the start of a run")
	quiet(game)
	for i in 60:game._process(FRAME)
	check(hint.visible and not game.hint_done,"The hint is still up after one second")
	# Menus do not count as play.
	game.world.state="paused";game.menu_kind="paused"
	for i in 600:game._process(FRAME)
	check(not game.hint_done and game.hint_play<1.1,"Paused time does not retire the hint (%.1f s)"%game.hint_play)
	game.menu_kind="";game.world.state="playing"
	var guard:=0
	while not game.hint_done and guard<1000:game._process(FRAME);guard+=1
	check(game.hint_play>=CampaignFeel.HINT_SECONDS-.001 and game.hint_play<CampaignFeel.HINT_SECONDS+.1,"The hint retires after %.0f s of play (%.2f)"%[CampaignFeel.HINT_SECONDS,game.hint_play])
	check(hint.visible and hint.modulate.a<1.,"The hint fades rather than vanishing")
	for i in 60:game._process(FRAME)
	check(not hint.visible and hint.modulate.a==0.,"The faded hint is hidden, so it leaves the accessibility tree")
	game.build_ui();await process_frame
	var rebuilt: Label=game.stick.get_child(0)
	check(rebuilt==game.boost_hint and not rebuilt.visible,"A rebuilt interface keeps the hint gone for this run")
	game.begin_new();await process_frame
	check(game.boost_hint.visible and game.boost_hint.modulate.a==1. and not game.hint_done,"A new run shows the hint again")
	# A real sprint retires it at once.
	quiet(game)
	game.right_down=true;game.set_action("boost","test",true)
	game._process(FRAME)
	check(game.hint_done,"The first sprint retires the hint")
	game.options.reduced_motion=true;game._process(FRAME)
	check(not game.boost_hint.visible,"With reduced motion the hint goes without a fade")
	game.options.reduced_motion=false;game.release_all()
	game.queue_free();await process_frame

func run() -> void:
	var game: AionCampaignGame=await fresh_game()
	check(game.world.state=="playing" and game.menu_kind=="","The fixture is in play")
	check_freeze(game)
	check_inputs(game)
	await check_shake(game)
	check_reduced(game)
	check_events(game)
	game.queue_free();await process_frame
	await check_identical()
	await check_hint()
	print("RESULT: %d game feel checks, %d failures"%[checks,failures])
	quit(1 if failures else 0)
