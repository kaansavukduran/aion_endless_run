## 0.75 section practice and boss rematch: reached sections only, the default
## rally kit, medals and strawberries counted, every mission record untouched,
## the mission checkpoint kept, and phone fits with focus order.
extends SceneTree

const MIN_TEXT_PX := 16.
const MIN_TARGET_PX := 44.
const KEYS := ["practice","practice_note","practice_none","practice_boss","practice_berry","practice_done","practice_retry","practice_other","practice_main","practice_kills","practice_medals","practice_no_medal","practice_new","practice_medal_clean","practice_medal_chain","practice_medal_keepers","rank_badge","new_best_short"]

var checks:=0
var failures:=0
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: "+label)
func _initialize() -> void:call_deferred("run")

func read_save() -> Dictionary:
	var parsed=JSON.parse_string(FileAccess.get_file_as_string("user://campaign.json"))
	return parsed if parsed is Dictionary else {}

func write_save(data: Dictionary) -> void:
	var file:=FileAccess.open("user://campaign.json",FileAccess.WRITE);file.store_string(JSON.stringify(data));file.close()

func all_sections() -> Dictionary:
	var out:={}
	for s in AionCampaignWorld.STAGES:out[s]=true
	return out

## A mission in progress at the start of the flooded channel, with records.
func mission_profile(reached: Dictionary) -> Dictionary:
	var w:=AionCampaignWorld.new();w.prewarm_art=false;w.begin("sheep");w.run_seed=4242
	w.route.assign(["water"]);w.load_section("water");w.score=1234;w.kills=17;w.time=321.5;w.losses=1;w.best_chain=3
	w.rescued.assign(["shore:keeper:0"]);w.run_medals={"shore:chain":true}
	var data:=w.snapshot()
	data.merge({"best_score":5000,"performance":{"hero:sheep":{"score":5000,"time":400.,"rescues":3,"losses":0}},
		"sections":reached,"medals":{"shore:chain":true},"berries":{},"daily_best":{"2026-12-04":900},
		"daily_streak":{"last":"2026-12-04","count":3},"cosmetic":"lantern","cosmetics_seen":[]},true)
	return data

func reference_kit(hero: String,section: String,seed: int) -> AionCampaignWorld:
	# A checkpoint at `section` saved without a rally: the default rally stock.
	var source:=AionCampaignWorld.new();source.prewarm_art=false;source.begin(hero)
	var snap:=source.snapshot(false);snap.schema=3;snap.checkpoint=section;snap.rally={};snap.run_seed=seed
	var ref:=AionCampaignWorld.new();ref.prewarm_art=false
	check(ref.restore(snap),"Reference checkpoint at %s restores"%section)
	return ref

func check_reached() -> void:
	check(CampaignPractice.reached({}).is_empty(),"An empty profile reaches nothing")
	check(CampaignPractice.reached({"sections":{"shore":true,"quay":true,"fork_one":true}})==["shore","quay"],"Forks are passages, not practice entries")
	var old:={"schema":3,"checkpoint":"water","discovered":{"map:section:shore":true,"map:section:quay":true,"map:section:fork_one":true,"map:section:water":true}}
	check(CampaignPractice.reached(old)==["shore","quay","water"],"A pre-0.68 save lists what its checkpoint reached: "+str(CampaignPractice.reached(old)))
	check(CampaignPractice.reached({"medals":{"relay:clean":true},"berries":{"canopy:berry":true}})==["canopy","relay"],"Medal and strawberry ids count as reached")
	check(CampaignPractice.reached({"checkpoint":"arena","completed":true}).has("arena"),"A finished mission reaches the boss arena")
	check(CampaignPractice.reached({"sections":"bad","medals":[1,2],"discovered":7,"checkpoint":5}).is_empty(),"Malformed profile fields reach nothing")
	check(CampaignPractice.reached({"sections":all_sections()})==CampaignPractice.SECTIONS,"A full profile lists every section in mission order")
	for key in KEYS:
		for language in GameText.LANGUAGES:
			var text:=AionCampaignText.word(language,key)
			check(text!=key and not text.is_empty(),"Text exists in %s: %s"%[language,key])
	check(AionCampaignText.word("tr","practice")=="Bölüm provası" and AionCampaignText.word("tr","practice_boss")=="Kök Motoru'yla yeniden dövüş","Turkish names match the brief")

func briefing(game: AionCampaignGame) -> void:
	game.world=AionCampaignWorld.new();game.world.prewarm_art=false;game.world.begin(game.selected_hero);game.view.world=game.world
	game.practice_section="";game.menu_kind="briefing";game.style_news=[];game.build_ui()
	await process_frame;await process_frame

func press(game: AionCampaignGame,name: String) -> bool:
	# The current page's actions only: retired pages linger until the next frame.
	var found: Array=game.buttons.filter(func(b):return is_instance_valid(b) and str(b.name)==name)
	if found.is_empty():return false
	var button: Button=found[0]
	if not button.is_visible_in_tree() or button.disabled:return false
	button.pressed.emit();return true

func check_chooser(game: AionCampaignGame) -> void:
	game.saved={};await briefing(game)
	check(game.find_child("CampaignPractice",true,false)==null,"No practice entry before any section is reached")
	game.saved=mission_profile({"shore":true,"quay":true,"fork_one":true,"water":true})
	await briefing(game)
	check(press(game,"CampaignPractice") and game.menu_kind=="practice","The briefing opens the section chooser")
	await process_frame
	var listed: Array=game.buttons.filter(func(b):return is_instance_valid(b) and str(b.name).begins_with("CampaignPractice_")).map(func(b):return str(b.name).trim_prefix("CampaignPractice_"))
	check(listed==["shore","quay","water"],"The chooser lists only reached sections: "+str(listed))
	check(game.find_child("CampaignPractice_arena",true,false)==null,"The boss is not offered before the arena is reached")
	var shore: Button=game.find_child("CampaignPractice_shore",true,false)
	check(shore!=null and shore.text.contains("1/3"),"An entry shows the section's medals: "+(shore.text if shore else "missing"))
	game.saved.sections=all_sections();game.build_ui();await process_frame
	var boss: Button=game.find_child("CampaignPractice_arena",true,false)
	check(boss!=null and boss.text.begins_with(game.t("practice_boss")),"The arena is its own rematch entry: "+(boss.text if boss else "missing"))
	check(game.menu_back() and game.menu_kind=="briefing" and game.practice_section=="","Back returns to the briefing")

func check_starts(game: AionCampaignGame) -> void:
	var profile:=mission_profile(all_sections())
	for hero in ["aion","frog"]:
		game.selected_hero=hero
		for section in CampaignPractice.SECTIONS:
			game.saved=profile.duplicate(true)
			CampaignPractice.start(game,section)
			var w:=game.world
			var ref:=reference_kit(hero,section,w.run_seed)
			check(game.practice_section==section and w.section==section and w.state=="playing" and game.menu_kind=="","Practice %s starts in that section with %s"%[section,hero])
			check(w.character==hero,"Practice %s uses the selected hero %s"%[section,hero])
			var kit:=[w.weapon,w.ammunition,w.pistol_reserve,w.grenades,w.flock,w.hp,w.attempts_remaining,w.continues_used,w.score,CampaignUpgrades.choice(w)]
			var expected:=[ref.weapon,ref.ammunition,ref.pistol_reserve,ref.grenades,ref.flock,ref.hp,ref.attempts_remaining,ref.continues_used,ref.score,CampaignUpgrades.choice(ref)]
			check(kit==expected,"Practice %s has the default rally kit: %s vs %s"%[section,str(kit),str(expected)])
			check(w.player.is_equal_approx(ref.player),"Practice %s starts at the entry checkpoint (%s vs %s)"%[section,str(w.player),str(ref.player)])
			check(str(w.rally.get("section",""))==section and is_equal_approx(float(w.rally.get("x",0.)),140.),"Practice %s records the entry rally"%section)
			check(w.enemies.map(func(e):return e.id)==ref.enemies.map(func(e):return e.id) and w.npcs.size()==ref.npcs.size(),"Practice %s has the section's normal enemies and keepers"%section)
			check(w.boss.active==(section=="arena") and int(w.boss.hp)==int(ref.boss.hp),"Practice %s has the normal boss state"%section)
	game.selected_hero="aion"

func kill(w: AionCampaignWorld) -> void:
	w.invulnerable=0.;w.shield_charge=0.;w.entry_guard=false
	w.damage_player("enemy")

func near_exit(w: AionCampaignWorld) -> void:
	var x: float=w.length()-120.
	w.player=Vector2(x,w.floor_at(x));w.velocity=Vector2.ZERO

func run_frames(game: AionCampaignGame,until: Callable,limit: int=240) -> int:
	for i in limit:
		if until.call():return i
		game._process(.05)
	return -1

func check_clear(game: AionCampaignGame) -> void:
	var profile:=mission_profile(all_sections())
	game.saved=profile.duplicate(true);write_save(game.saved)
	var before_disk:=read_save()
	CampaignPractice.start(game,"shore")
	var w:=game.world
	var berry: Array=w.pickups.filter(func(p):return str(p.kind)=="berry")
	check(berry.size()==1,"The shore hides its strawberry in practice")
	if not berry.is_empty():w.collect(berry[0])
	w.section_best_chain=CampaignProgress.CHAIN_MEDAL;w.kills=9;w.best_chain=5;w.time=83.
	near_exit(w);w.begin_travel("quay")
	var frames:=run_frames(game,func():return game.menu_kind=="practice_result")
	check(frames>=0,"Leaving the section ends practice with a result (frames %d)"%frames)
	check(w.section=="shore" and game.world==w and w.state!="travel","Practice stops at the section exit instead of loading the next one")
	var result: Dictionary=game.practice_result
	check(result.get("medals",[])==["clean","chain"] and result.get("new",[])==["clean"],"The result names the medals and the new one: "+str(result))
	check(bool(result.get("berry",false)) and bool(result.get("berry_new",false)),"The result reports the strawberry")
	var disk:=read_save()
	check(Dictionary(disk.get("medals",{})).has("shore:clean") and Dictionary(disk.get("medals",{})).has("shore:chain"),"Practice medals are written to the profile")
	check(Dictionary(disk.get("berries",{})).has("shore:berry"),"The practice strawberry is written to the profile")
	check(Dictionary(game.saved.get("medals",{})).has("shore:clean"),"The live profile has the medal too")
	for key in ["best_score","performance","daily_best","daily_streak","checkpoint","score","kills","time","character","run_seed","rally","run_medals","completed","route","rescued","losses"]:
		check(JSON.stringify(disk.get(key))==JSON.stringify(before_disk.get(key)),"Practice leaves the save's %s unchanged"%key)
	check(not disk.has("rank_s"),"Practice does not unlock the S rank")
	var stats: Label=game.find_child("CampaignPracticeStats",true,false)
	check(stats!=null and stats.text.contains("01:23") and stats.text.contains(game.t("practice_kills")%9) and stats.text.contains("5"),"The practice result shows time, kills and chain: "+(stats.text if stats else "missing"))
	var medals: Label=game.find_child("CampaignPracticeMedals",true,false)
	check(medals!=null and medals.text.contains(game.t("practice_medal_clean")) and medals.text.contains(game.t("practice_new")%1),"The practice result names the medals")
	# Retry starts the same section again; the earned medal now shows as known.
	check(press(game,"CampaignPracticeRetry") and game.world!=w and game.world.section=="shore" and game.world.state=="playing" and game.practice_result.is_empty(),"Retry restarts the practice section")
	near_exit(game.world);game.world.begin_travel("quay")
	run_frames(game,func():return game.menu_kind=="practice_result")
	check(game.practice_result.get("new",["x"])==[] and game.practice_result.get("medals",[])==["clean"],"Medals already earned are not new again: "+str(game.practice_result))
	var pressed:=press(game,"CampaignPracticeOther")
	check(pressed and game.menu_kind=="practice" and game.practice_section=="","Other section returns to the chooser: %s %s %s"%[pressed,game.menu_kind,game.practice_section])

func check_boss(game: AionCampaignGame) -> void:
	var profile:=mission_profile(all_sections())
	game.saved=profile.duplicate(true);write_save(game.saved)
	var before:=read_save()
	CampaignPractice.start(game,"arena")
	var w:=game.world
	# Everything an S clear needs, to prove practice cannot record it.
	w.rescued.assign(["a","b","c","d","e","f"]);w.rescue_life_start=0;w.best_chain=6;w.discovered["shore:hidden_room"]=true;w.discovered["water:hidden_room"]=true
	w.boss.active=true;w.boss.engaged=true;w.boss.hp=1;w.boss.phase=3;w.boss.wait=1.8;game.boss_announced=true
	w.damage_boss(1)
	check(w.completed and CampaignRank.grade(w)=="S","The rematch win would be an S clear in a mission")
	var frames:=run_frames(game,func():return game.menu_kind=="practice_result")
	check(frames>=0 and game.presentation_stage=="","The rematch ends with the practice result")
	check(game.result_badge.grade=="S" and game.result_score.text.ends_with(str(w.score)) and game.buttons.size()==1,"Rematch shows the final grade and points immediately")
	run_frames(game,func():return w.state=="complete",120)
	game._process(.05)
	check(game.menu_kind=="practice_result","The finished arena stays on the practice result")
	var disk:=read_save()
	check(not disk.has("rank_s") and not bool(game.saved.get("rank_s",false)),"A practice S clear does not unlock the S rank")
	check(int(disk.get("best_score",0))==5000 and JSON.stringify(disk.get("performance"))==JSON.stringify(before.get("performance")),"Best score and fastest clear are untouched")
	check(JSON.stringify(disk.get("daily_best"))==JSON.stringify(before.get("daily_best")) and JSON.stringify(disk.get("daily_streak"))==JSON.stringify(before.get("daily_streak")),"Daily result and streak are untouched")
	check(not bool(disk.get("completed",false)) and str(disk.get("checkpoint",""))=="water" and int(disk.get("score",0))==1234,"The mission checkpoint is still the run in progress")
	check(Dictionary(disk.get("medals",{})).has("arena:clean") and Dictionary(disk.get("medals",{})).has("arena:keepers")==false,"Arena medals from the rematch count: "+str(disk.get("medals")))
	check(not game.new_best,"Practice never claims a new best")
	# Leaving through the main menu keeps the mission save as it was.
	game.practice_section="";game.world=AionCampaignWorld.new();game.world.prewarm_art=false;game.world.begin("aion");game.view.world=game.world

func check_resume(game: AionCampaignGame) -> void:
	var profile:=mission_profile(all_sections())
	write_save(profile)
	var fresh:=AionCampaignGame.new();fresh.load_checkpoint()
	var reference:=AionCampaignWorld.new();reference.prewarm_art=false
	check(reference.restore(fresh.saved),"The mission save restores before practice")
	var before:=JSON.stringify(reference.snapshot())
	fresh.free()
	# Baseline: the same save resumed through the briefing without practice.
	game.saved={};game.load_checkpoint();game.checkpoint_invalid=false
	await briefing(game)
	press(game,"CampaignContinue")
	var resumed:=JSON.stringify(game.world.snapshot())
	write_save(profile)
	game.saved={};game.load_checkpoint();game.checkpoint_invalid=false
	await briefing(game)
	check(game.find_child("CampaignContinue",true,false)!=null,"The briefing offers the mission checkpoint")
	press(game,"CampaignPractice");await process_frame
	press(game,"CampaignPractice_relay");await process_frame
	check(game.practice_section=="relay" and game.world.section=="relay","Practice starts from the briefing")
	var w:=game.world
	# Save triggers during practice: pause, a rescue event, a death and a continue.
	game.toggle_pause();check(game.menu_kind=="paused" and game.find_child("CampaignPracticeRetry",true,false)!=null,"Practice pause offers the practice actions")
	game.close_menu()
	w.pending_events.append("checkpoint");game._process(.05)
	kill(w)
	check(w.losses==1 and w.state=="dying","The practice hero falls")
	run_frames(game,func():return w.state=="playing" and w.hp>0,200)
	check(w.section=="relay" and w.state=="playing" and w.attempts_remaining==CampaignLives.ATTEMPTS-1,"A practice death respawns in the practice section")
	game.save_checkpoint()
	w.run_berries["relay:berry"]=true
	# Leaving for the main menu: the scene change itself is not run in this test.
	game.leaving_scene=true
	CampaignPractice.leave(game)
	check(game.practice_section=="" and game.world!=w,"Leaving practice ends it")
	var after:=AionCampaignWorld.new();after.prewarm_art=false
	var disk:=read_save()
	check(after.restore(disk),"The mission save restores after practice")
	check(JSON.stringify(after.snapshot())==before,"The mission resumes identically after practice")
	check(Dictionary(disk.get("berries",{})).has("relay:berry"),"A strawberry taken before leaving practice still counts")
	# The briefing's Continue resumes the run, not the practice.
	game.leaving_scene=false;game.saved=disk;await briefing(game)
	check(press(game,"CampaignContinue") and game.world.section=="water" and game.world.score==1234 and game.practice_section=="","Continue resumes the mission run after practice")
	check(JSON.stringify(game.world.snapshot())==resumed,"Continue after practice resumes exactly as it did before practice")

func check_game_over(game: AionCampaignGame) -> void:
	var profile:=mission_profile(all_sections())
	game.saved=profile.duplicate(true);write_save(game.saved)
	var before:=read_save()
	CampaignPractice.start(game,"quay")
	var w:=game.world
	w.attempts_remaining=1
	kill(w)
	var frames:=run_frames(game,func():return game.menu_kind=="continue_offer",300)
	check(frames>=0 and game.find_child("ArcadeConfirmHero",true,false)!=null,"The last practice life opens the normal continue offer (%s)"%game.menu_kind)
	game.confirm_continue()
	run_frames(game,func():return w.state=="playing",200)
	check(game.world==w and w.section=="quay" and game.practice_section=="quay" and w.state=="playing" and w.continues_used==1,"Continue in practice returns to the practice section")
	# Let the next offer run out: the normal game over follows.
	w.attempts_remaining=1
	kill(w)
	frames=run_frames(game,func():return game.menu_kind=="dead",600)
	check(frames>=0,"An expired continue offer in practice reaches game over (%s)"%game.menu_kind)
	await process_frame
	check(game.buttons.any(func(b):return is_instance_valid(b) and b.name=="CampaignPracticeRetry") and not game.buttons.any(func(b):return is_instance_valid(b) and b.name=="CampaignRestart") and game.find_child("CampaignRestart",true,false)==null,"Game over in practice offers retry, not a new mission")
	press(game,"CampaignPracticeRetry")
	check(game.world.section=="quay" and game.world.state=="playing" and game.world.attempts_remaining==CampaignLives.ATTEMPTS,"Retry after game over restarts the practice section")
	var disk:=read_save()
	check(str(disk.get("checkpoint",""))=="water" and int(disk.get("score",0))==1234 and str(disk.get("phase","playing"))!="dead","A practice game over leaves the mission checkpoint alone")
	CampaignPractice.stop(game)

func check_old_save(game: AionCampaignGame) -> void:
	# A 0.67-era save: schema 3, no profile maps at all.
	var w:=AionCampaignWorld.new();w.prewarm_art=false;w.begin("rabbit");w.load_section("shore");w.load_section("quay")
	var data:=w.snapshot(false);data.schema=3;data.best_score=2000
	for key in ["run_medals","run_berries","section_losses_start","section_best_chain","daily"]:data.erase(key)
	write_save(data)
	game.saved={};game.checkpoint_invalid=false;game.load_checkpoint()
	check(not game.saved.is_empty() and not game.checkpoint_invalid,"An old save still loads")
	check(CampaignPractice.reached(game.saved)==["shore","quay"],"An old save reaches its sections: "+str(CampaignPractice.reached(game.saved)))
	CampaignPractice.start(game,"quay")
	check(game.practice_section=="quay","Practice starts from an old save")
	near_exit(game.world);game.world.begin_travel("fork_one")
	run_frames(game,func():return game.menu_kind=="practice_result")
	var disk:=read_save()
	check(Dictionary(disk.get("medals",{})).has("quay:clean") and int(disk.get("best_score",0))==2000 and int(disk.get("schema",0))==3,"An old save gains the medal and keeps its fields: "+str(disk.get("medals")))
	var probe:=AionCampaignWorld.new();probe.prewarm_art=false
	check(probe.restore(disk) and probe.section=="quay" and probe.character=="rabbit","The old save still restores its run")
	CampaignPractice.stop(game)

func css_unit(game: AionCampaignGame) -> float:
	return root.get_final_transform().x.x*game.screen_transform.x.x

func check_layout(game: AionCampaignGame,tag: String,allow_scroll: bool=false) -> void:
	await process_frame;await process_frame;await process_frame
	var unit:=css_unit(game)
	var panel: PanelContainer=game.menu
	var area:=Rect2(0,0,game.view_w,game.view_h)
	check(panel!=null and area.encloses(panel.get_rect().grow(-.5)),"%s panel fits the screen (%s)"%[tag,str(panel.get_rect() if panel else "missing")])
	if panel==null:return
	if not allow_scroll:check(panel.find_children("*","ScrollContainer",true,false).is_empty(),"%s needs no scrollbar"%tag)
	for item in panel.find_children("*","Label",true,false)+panel.find_children("*","Button",true,false):
		if not item.is_visible_in_tree():continue
		var px: float=item.get_theme_font_size("font_size")*unit
		check(px>=MIN_TEXT_PX,"%s text '%s' renders at %.1f px"%[tag,str(item.text).left(24),px])
	var visible: Array=game.buttons.filter(func(b):return is_instance_valid(b) and b.is_visible_in_tree())
	for button in visible:
		check(button.size.y*unit>=MIN_TARGET_PX and button.size.x*unit>=MIN_TARGET_PX,"%s button '%s' is %.0fx%.0f px"%[tag,button.text.left(24),button.size.x*unit,button.size.y*unit])
		var scroll: Node=button.get_parent()
		while scroll!=null and not scroll is ScrollContainer:scroll=scroll.get_parent()
		if scroll==null:check(area.encloses(button.get_global_rect().grow(-.5)),"%s button '%s' is on screen"%[tag,button.text.left(24)])
		for other in visible:
			if other!=button:check(not button.get_global_rect().grow(-1.).intersects(other.get_global_rect().grow(-1.)),"%s buttons '%s' and '%s' do not overlap"%[tag,button.text.left(16),other.text.left(16)])
	# Focus order follows reading order: rows top to bottom, left to right.
	for i in range(1,visible.size()):
		var a: Rect2=visible[i-1].get_global_rect();var b: Rect2=visible[i].get_global_rect()
		var same_row:=absf(a.position.y-b.position.y)<4.
		check((same_row and b.position.x>a.position.x) or (not same_row and b.position.y>a.position.y),"%s focus moves from '%s' to '%s' in reading order"%[tag,visible[i-1].text.left(16),visible[i].text.left(16)])
	if not visible.is_empty():
		check(game.get_viewport().gui_get_focus_owner()==visible[0],"%s focuses its first action"%tag)
		CampaignInput.menu_focus(game,1)
		if visible.size()>1:check(game.get_viewport().gui_get_focus_owner()==visible[1],"%s moves focus to the next action"%tag)
		CampaignInput.menu_focus(game,-1)

func check_phone(game: AionCampaignGame) -> void:
	for shape in [Vector2i(844,390),Vector2i(667,375)]:
		root.size=shape;await process_frame
		game.touch_mode=true;game.resize();await process_frame
		for scale in [1.,2.]:
			game.options.text_scale=scale
			for language in ["tr","en"]:
				game.language=language
				var tag:="%s %d%% %s"%[str(shape),roundi(scale*100.),language]
				var profile:=mission_profile(all_sections())
				profile.completed=false
				game.saved=profile.duplicate(true);write_save(game.saved);game.cosmetic="lantern"
				await briefing(game)
				check(game.find_child("CampaignPractice",true,false)!=null,"Briefing offers practice in %s"%tag)
				await check_layout(game,"Briefing "+tag)
				press(game,"CampaignPractice")
				await check_layout(game,"Chooser "+tag)
				press(game,"CampaignPractice_water")
				var w:=game.world
				for item in w.pickups.filter(func(p):return str(p.kind)=="berry"):w.collect(item)
				w.section_best_chain=4
				near_exit(w);w.begin_travel("relay")
				run_frames(game,func():return game.menu_kind=="practice_result")
				await check_layout(game,"Practice result "+tag)
				check(game.find_child("CampaignPracticeMedals",true,false)!=null,"Practice result names medals in %s"%tag)
				CampaignPractice.stop(game)
				# Mission result with the badge and a new best.
				var r:=AionCampaignWorld.new();r.prewarm_art=false;r.begin("eren");r.load_section("arena")
				r.completed=true;r.state="complete";r.score=23456;r.awarded["mission:1"]=true;r.rescued.assign(["a","b","c","d","e","f"])
				game.world=r;game.view.world=r;game.new_best=true;game.menu_kind="complete";game.build_ui()
				await check_layout(game,"Mission result "+tag)
				var badge: Control=game.find_child("CampaignRankBadge",true,false)
				check(badge!=null and badge.get_global_rect().size.x*css_unit(game)>=48.,"The rank badge is large in %s (%s)"%[tag,str(badge.get_global_rect().size if badge else "missing")])
				if badge:check(game.menu.get_global_rect().encloses(badge.get_global_rect()),"The rank badge sits inside the result in %s"%tag)
				check(game.find_child("CampaignNewBest",true,false)==null,"No extra callout on a record clear in %s"%tag)
				game.new_best=false
	game.options.text_scale=1.;game.touch_mode=false

func run() -> void:
	check_reached()
	root.size=Vector2i(1152,648)
	var game:=AionCampaignGame.new();game.language="tr";root.add_child(game);await process_frame
	game.set_process(false);game.audio_enabled=false
	await check_chooser(game)
	check_starts(game)
	check_clear(game)
	check_boss(game)
	await check_resume(game)
	await check_game_over(game)
	check_old_save(game)
	await check_phone(game)
	game.queue_free();await process_frame
	print("RESULT: %d practice checks, %d failures"%[checks,failures]);quit(1 if failures else 0)
